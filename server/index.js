'use strict';
require('dotenv').config({ path: require('path').join(__dirname, '.env') });

const express    = require('express');
const cors       = require('cors');
const admin      = require('firebase-admin');
const { parse }  = require('csv-parse/sync');
const { v4: uuidv4 } = require('uuid');
const crypto     = require('crypto');

const { computeAllMetrics, aggregateFairnessScore, computeWeightedMetrics } = require('./services/metrics');
const { analyzeWithGemini, compareExplainability, realtimeBiasCheck, chatWithAssistant } = require('./services/gemini');
const { calculateCreditScore, classifyCreditScore, rollingAverageCreditScore } = require('./services/creditScore');
const { buildBenchmarkComparison } = require('./services/benchmarking');
const { computeReweights, generateReweightedCsv } = require('./services/remediation');
const { updateGlobalStats } = require('./services/globalStats');
const { startCleanupJob } = require('./services/cleanup');
const { apiKeyAuth } = require('./middleware/apiKeyAuth');
const { enterpriseLimiter, generalLimiter } = require('./middleware/rateLimiter');

// ─── Firebase Admin Init ──────────────────────────────────────────────────────
if (!admin.apps.length) {
  const credPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
  if (credPath) {
    const fs = require('fs');
    const path = require('path');
    const resolvedPath = path.resolve(__dirname, credPath);
    if (!fs.existsSync(resolvedPath)) {
      console.error('\n❌  SERVICE ACCOUNT KEY NOT FOUND');
      console.error('─'.repeat(60));
      console.error(`   Expected at: ${resolvedPath}`);
      console.error('\n   To fix this:');
      console.error('   1. Go to Firebase Console → Project Settings → Service Accounts');
      console.error('   2. Click "Generate New Private Key"');
      console.error('   3. Save the JSON file as:');
      console.error(`      ${resolvedPath}`);
      console.error('   4. Restart: node index.js\n');
      process.exit(1);
    }
    admin.initializeApp({
      credential: admin.credential.cert(require(resolvedPath)),
    });
  } else {
    // Cloud Run: Application Default Credentials (set automatically)
    admin.initializeApp({
      credential: admin.credential.applicationDefault(),
    });
  }
}

const db     = admin.firestore();

// ─── Express Setup ────────────────────────────────────────────────────────────
const app = express();
app.use(cors({ origin: '*' }));
app.use(express.json({ limit: '50mb' })); // Large enough for base64 CSV (50MB raw = ~67MB base64)
app.use(generalLimiter);

// ─── Helper: Parse CSV ────────────────────────────────────────────────────────
function parseCsv(content) {
  return parse(content, {
    columns:          true,
    skip_empty_lines: true,
    trim:             true,
  });
}

// ─── POST /api/analyze ────────────────────────────────────────────────────────
app.post('/api/analyze', async (req, res) => {
  const { auditId, userId, csvBase64, targetColumn, sensitiveColumns, datasetName, industryTemplate } = req.body;

  if (!auditId || !userId || !csvBase64 || !targetColumn || !sensitiveColumns) {
    return res.status(400).json({ error: 'Missing required fields.' });
  }

  try {
    // 1. Decode base64 CSV (no Storage needed — Spark plan compatible)
    const csvContent = Buffer.from(csvBase64, 'base64').toString('utf-8');

    // 2. Parse CSV
    const data = parseCsv(csvContent);
    if (!data.length) throw new Error('CSV is empty or invalid.');

    // 3. Compute all 5 fairness metrics
    const metricsResults = computeAllMetrics(data, targetColumn, sensitiveColumns);

    // 4. Aggregate score
    const localScore = aggregateFairnessScore(metricsResults);

    // 5. Get global stats for benchmarking
    const globalDoc = await db.collection('globalStats').doc('summary').get();
    const globalStats = globalDoc.exists ? globalDoc.data() : null;

    // 6. Gemini analysis
    const geminiResult = await analyzeWithGemini({
      datasetName,
      industryTemplate,
      targetColumn,
      sensitiveColumns,
      metricsResults,
    });

    const fairnessScore   = geminiResult?.score ?? localScore;
    const grade           = geminiResult?.grade ?? (fairnessScore >= 90 ? 'A' : fairnessScore >= 80 ? 'B' : fairnessScore >= 70 ? 'C' : fairnessScore >= 60 ? 'D' : 'F');
    const riskLevel       = geminiResult?.riskLevel ?? (fairnessScore >= 80 ? 'LOW' : fairnessScore >= 60 ? 'MEDIUM' : 'HIGH');
    const geminiExplanation   = geminiResult?.explanation ?? 'Analysis complete.';
    const creditScoreRationale = geminiResult?.creditScoreRationale ?? '';
    const biasFlags        = geminiResult?.bias_flags ?? [];
    const strategies       = geminiResult?.strategies ?? [];
    const featureImportance = geminiResult?.featureImportance ?? {};
    const smartRecs        = geminiResult?.smartRecommendations ?? [];

    // 7. Credit Score
    const fairnessCreditScore  = calculateCreditScore(fairnessScore);
    const creditClassification = classifyCreditScore(fairnessCreditScore);

    // 8. Benchmarking
    const benchmark = buildBenchmarkComparison(fairnessScore, globalStats);

    // Build metrics results for Firestore (flatten)
    const firestoreMetrics = {};
    for (const [attr, attrData] of Object.entries(metricsResults)) {
      if (attrData.metrics) {
        for (const [metricKey, metricVal] of Object.entries(attrData.metrics)) {
          firestoreMetrics[`${attr}_${metricKey}`] = metricVal;
        }
      }
    }

    // 9. Update Firestore audit document (store raw CSV in Firestore for apply-fix use)
    // Note: Only store small-medium datasets (< 1MB) inline. Large files: instruct user to re-upload.
    const auditUpdate = {
      status:               'complete',
      csvBase64:            csvBase64.length < 1_000_000 ? csvBase64 : null, // store for apply-fix
      fairnessScore,
      grade,
      riskLevel,
      fairnessCreditScore,
      creditClassification,
      percentileRank:       benchmark.percentileRank,
      metricsResults:       firestoreMetrics,
      biasFlags:            biasFlags.map(f => ({
        attribute:      f.attribute,
        severity:       f.severity,
        affectedGroup:  f.affectedGroup,
        disparity:      f.disparity,
        description:    f.description,
        recommendation: f.recommendation,
      })),
      smartRecommendations: smartRecs,
      remediationStrategies: strategies.map(s => ({
        title:               s.title,
        description:         s.description,
        expectedImprovement: s.expectedImprovement,
      })),
      featureImportance,
      geminiExplanation,
      creditScoreRationale,
      benchmarkComparison:  benchmark,
      completedAt:          admin.firestore.FieldValue.serverTimestamp(),
    };

    await db.collection('audits').doc(auditId).update(auditUpdate);

    // 10. Update fairnessCredits
    const credRef = db.collection('fairnessCredits').doc(userId);
    const credDoc = await credRef.get();
    const prevHistory = credDoc.exists ? (credDoc.data().creditHistory || []) : [];
    const newHistory  = [...prevHistory, { auditId, score: fairnessCreditScore, date: admin.firestore.Timestamp.now() }];
    const rollingScore = rollingAverageCreditScore(prevHistory, fairnessCreditScore);

    await credRef.set({
      userId,
      currentCreditScore: rollingScore,
      creditHistory:      newHistory.slice(-20), // keep last 20
      percentileRank:     benchmark.percentileRank,
      lastUpdated:        admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    // 11. Update globalStats
    await updateGlobalStats({ fairnessScore, creditScore: fairnessCreditScore, industryTemplate });

    // 12. Increment user audit count
    await db.collection('users').doc(userId).update({
      auditCount: admin.firestore.FieldValue.increment(1),
    });

    return res.json({ success: true, auditId });
  } catch (e) {
    console.error('/api/analyze error:', e.message);
    await db.collection('audits').doc(auditId).update({ status: 'failed' }).catch(() => {});
    return res.status(500).json({ error: e.message });
  }
});

// ─── POST /api/apply-fix ─────────────────────────────────────────────────────
app.post('/api/apply-fix', async (req, res) => {
  const { auditId, userId } = req.body;
  if (!auditId || !userId) return res.status(400).json({ error: 'auditId and userId required.' });

  try {
    const auditDoc = await db.collection('audits').doc(auditId).get();
    if (!auditDoc.exists) return res.status(404).json({ error: 'Audit not found.' });
    const audit = auditDoc.data();

    const beforeFeatureImportance = audit.featureImportance || {};

    // Decode stored CSV (no Storage needed)
    if (!audit.csvBase64) {
      return res.status(400).json({ error: 'Original CSV not available for remediation. Please re-run the audit.' });
    }
    const csvContent = Buffer.from(audit.csvBase64, 'base64').toString('utf-8');
    const data = parseCsv(csvContent);

    const sensitiveColumns = audit.sensitiveColumns || [];
    const targetColumn     = audit.targetColumn;

    // Apply reweighting
    const weights = computeReweights(data, sensitiveColumns);

    // Recalculate metrics with weighted samples
    const improvedMetrics = computeWeightedMetrics(data, targetColumn, sensitiveColumns, weights);
    const improvedScore   = aggregateFairnessScore(improvedMetrics);
    const improvedGrade   = improvedScore >= 90 ? 'A' : improvedScore >= 80 ? 'B' : improvedScore >= 70 ? 'C' : improvedScore >= 60 ? 'D' : 'F';
    const improvedCreditScore = calculateCreditScore(improvedScore);

    // Gemini for improved feature importance
    const improvedGemini = await analyzeWithGemini({
      datasetName:      audit.datasetName,
      industryTemplate: audit.industryTemplate,
      targetColumn,
      sensitiveColumns,
      metricsResults:   improvedMetrics,
    });
    const afterFeatureImportance = improvedGemini?.featureImportance || beforeFeatureImportance;

    // Explainability comparison
    const explComp = await compareExplainability({
      beforeImportance: beforeFeatureImportance,
      afterImportance:  afterFeatureImportance,
    });

    // Generate fixed CSV and return as base64 (no Storage needed)
    const fixedCsv    = generateReweightedCsv(data, weights);
    const fixedBase64 = Buffer.from(fixedCsv).toString('base64');

    // Update Firestore
    await db.collection('audits').doc(auditId).update({
      improvedScore,
      improvedGrade,
      improvedCreditScore,
      beforeFeatureImportance,
      afterFeatureImportance,
      explainabilityComparison: explComp,
    });

    return res.json({
      success:                  true,
      improvedScore,
      improvedGrade,
      improvedCreditScore,
      improvement:              improvedScore - (audit.fairnessScore || 0),
      creditImprovement:        improvedCreditScore - (audit.fairnessCreditScore || 0),
      explainabilityComparison: explComp,
      fixedCsvBase64:           fixedBase64,  // client downloads from this
    });
  } catch (e) {
    console.error('/api/apply-fix error:', e.message);
    return res.status(500).json({ error: e.message });
  }
});

// ─── POST /api/realtime-check ─────────────────────────────────────────────────
app.post('/api/realtime-check', async (req, res) => {
  const { prediction, sensitiveAttributes, userId } = req.body;
  if (!prediction || !sensitiveAttributes) {
    return res.status(400).json({ error: 'prediction and sensitiveAttributes required.' });
  }
  try {
    const result = await realtimeBiasCheck({ prediction, sensitiveAttributes });

    // Save to Firestore
    await db.collection('realtimeChecks').add({
      userId:            userId || 'anonymous',
      inputSummary:      prediction,
      biasRisk:          result.biasRisk,
      affectedGroup:     result.affectedGroup,
      confidence:        result.confidence,
      explanation:       result.explanation,
      createdAt:         admin.firestore.FieldValue.serverTimestamp(),
    });

    return res.json(result);
  } catch (e) {
    console.error('/api/realtime-check error:', e.message);
    return res.status(500).json({ error: e.message });
  }
});

// ─── POST /api/enterprise/check ──────────────────────────────────────────────
app.post('/api/enterprise/check', apiKeyAuth, enterpriseLimiter, async (req, res) => {
  const { prediction, sensitiveAttributes, modelId } = req.body;
  if (!prediction || !sensitiveAttributes) {
    return res.status(400).json({ error: 'prediction and sensitiveAttributes required.' });
  }
  try {
    const result = await realtimeBiasCheck({ prediction, sensitiveAttributes });
    const creditScore = calculateCreditScore(result.biasRisk === 'LOW' ? 85 : result.biasRisk === 'MEDIUM' ? 65 : 40);

    return res.json({
      biasRisk:            result.biasRisk,
      affectedGroup:       result.affectedGroup,
      confidence:          result.confidence,
      explanation:         result.explanation,
      fairnessCreditScore: creditScore,
      recommendation:      `Review decision threshold for ${result.affectedGroup} group to reduce ${result.biasRisk.toLowerCase()} bias risk.`,
      timestamp:           new Date().toISOString(),
      modelId:             modelId || 'unknown',
    });
  } catch (e) {
    console.error('/api/enterprise/check error:', e.message);
    return res.status(500).json({ error: e.message });
  }
});

// ─── POST /api/enterprise/generate-key ───────────────────────────────────────
app.post('/api/enterprise/generate-key', async (req, res) => {
  const { userId } = req.body;
  if (!userId) return res.status(400).json({ error: 'userId required.' });
  try {
    const apiKey = 'fl_' + crypto.randomBytes(24).toString('hex');
    await db.collection('enterpriseKeys').add({
      userId,
      key:          apiKey,
      active:       true,
      requestCount: 0,
      createdAt:    admin.firestore.FieldValue.serverTimestamp(),
    });
    return res.json({ apiKey });
  } catch (e) {
    console.error('/api/enterprise/generate-key error:', e.message);
    return res.status(500).json({ error: e.message });
  }
});

// ─── POST /api/chat ───────────────────────────────────────────────────────────
app.post('/api/chat', async (req, res) => {
  const { message, conversationHistory, auditContext } = req.body;
  if (!message) return res.status(400).json({ error: 'message required.' });
  try {
    const response = await chatWithAssistant({ message, conversationHistory, auditContext });
    return res.json({ response });
  } catch (e) {
    console.error('/api/chat error:', e.message);
    return res.status(500).json({ error: e.message });
  }
});

// ─── GET /api/health ──────────────────────────────────────────────────────────
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString(), version: '1.0.0' });
});

// ─── Start Server ─────────────────────────────────────────────────────────────
const PORT = process.env.PORT || 8080;
app.listen(PORT, () => {
  console.log(`FairLens AI Backend running on port ${PORT}`);
  startCleanupJob();
});

module.exports = app;
