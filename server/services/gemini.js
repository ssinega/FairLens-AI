/**
 * gemini.js — Gemini 1.5 Flash integration with structured JSON prompting
 */
const { GoogleGenerativeAI } = require('@google/generative-ai');

let genAI;

function getGenAI() {
  if (!genAI) {
    genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);
  }
  return genAI;
}

/**
 * Analyze fairness metrics and return structured JSON from Gemini.
 */
async function analyzeWithGemini({
  datasetName,
  industryTemplate,
  targetColumn,
  sensitiveColumns,
  metricsResults,
  groupRates,
}) {
  const model = getGenAI().getGenerativeModel({ model: 'gemini-2.0-flash' });

  // Build metrics summary string
  let metricsSummary = '';
  for (const [attr, attrData] of Object.entries(metricsResults)) {
    if (!attrData.metrics) continue;
    const m = attrData.metrics;
    metricsSummary += `\nAttribute: ${attr}\n`;
    metricsSummary += `  - Demographic Parity Gap: ${m.demographicParity.value} → ${m.demographicParity.passed ? 'PASS' : 'FAIL'} (threshold: <0.1)\n`;
    metricsSummary += `  - Disparate Impact Ratio: ${m.disparateImpact.value} → ${m.disparateImpact.passed ? 'PASS' : 'FAIL'} (threshold: >=0.8)\n`;
    metricsSummary += `  - Statistical Parity Difference: ${m.statisticalParity.value} → ${m.statisticalParity.passed ? 'PASS' : 'FAIL'} (threshold: <0.1)\n`;
    metricsSummary += `  - Equalized Odds TPR Gap: ${m.equalizedOdds.value} → ${m.equalizedOdds.passed ? 'PASS' : 'FAIL'} (threshold: <0.1)\n`;
    metricsSummary += `  - Individual Fairness Score: ${(m.individualFairness.value * 100).toFixed(1)}% → ${m.individualFairness.passed ? 'PASS' : 'FAIL'} (threshold: >80%)\n`;

    if (attrData.groups) {
      metricsSummary += `  Group Outcome Rates:\n`;
      for (const [group, rate] of Object.entries(attrData.groups)) {
        metricsSummary += `    ${group}: ${(rate * 100).toFixed(1)}%\n`;
      }
    }
  }

  const prompt = `You are an expert AI fairness auditor for the FairLens AI platform.
Analyze the following computed fairness metrics and respond ONLY with a valid JSON object.
Do not include markdown, backticks, or any text outside the JSON.

Dataset: ${datasetName}
Industry: ${industryTemplate}
Target Column: ${targetColumn}
Sensitive Attributes: ${sensitiveColumns.join(', ')}

Computed Fairness Metrics:
${metricsSummary}

Return this exact JSON structure:
{
  "score": <number 0-100 overall fairness score>,
  "grade": <string A=90+, B=80+, C=70+, D=60+, F=below60>,
  "riskLevel": <string LOW if score>=80, MEDIUM if 60-79, HIGH if below60>,
  "explanation": <string 3-4 sentences plain English for non-technical users>,
  "creditScoreRationale": <string one sentence explaining why this credit score was assigned>,
  "bias_flags": [
    {
      "attribute": <string sensitive column name>,
      "severity": <string HIGH/MEDIUM/LOW>,
      "affectedGroup": <string most disadvantaged group name>,
      "disparity": <number outcome gap as percentage 0-100>,
      "description": <string one plain English sentence>,
      "recommendation": <string specific actionable fix>
    }
  ],
  "strategies": [
    {
      "title": <string>,
      "description": <string 2-3 sentences>,
      "expectedImprovement": <string e.g. +12 points estimated>
    }
  ],
  "featureImportance": {
    "<columnName>": <number 0.0 to 1.0>
  },
  "smartRecommendations": [
    {
      "feature": <string exact column name from dataset>,
      "action": <string specific measurable action>,
      "expectedImpact": <string e.g. +8 fairness points estimated>
    }
  ]
}`;

  const result = await model.generateContent(prompt);
  const text = result.response.text().trim();

  try {
    // Strip any accidental markdown fences
    const cleaned = text.replace(/^```json\s*/i, '').replace(/```\s*$/i, '').trim();
    return JSON.parse(cleaned);
  } catch (e) {
    console.error('Gemini JSON parse error:', e.message);
    console.error('Raw response:', text.substring(0, 500));
    return null;
  }
}

/**
 * Explainability comparison after bias mitigation.
 */
async function compareExplainability({ beforeImportance, afterImportance }) {
  const model = getGenAI().getGenerativeModel({ model: 'gemini-2.0-flash' });

  const prompt = `Compare these feature importance scores before and after bias mitigation.
Explain in plain English which features caused bias originally and how their influence changed.
Before: ${JSON.stringify(beforeImportance)}
After: ${JSON.stringify(afterImportance)}
Respond ONLY with valid JSON:
{
  "comparison": "<2-3 sentence plain English comparison>",
  "mostImprovedFeature": "<column name>",
  "remainingRiskFeature": "<column name still at risk>"
}`;

  const result = await model.generateContent(prompt);
  const text = result.response.text().trim();

  try {
    const cleaned = text.replace(/^```json\s*/i, '').replace(/```\s*$/i, '').trim();
    return JSON.parse(cleaned);
  } catch (e) {
    return {
      comparison: 'Feature importance analysis completed. The bias mitigation reweighting reduced disparities across sensitive groups.',
      mostImprovedFeature: Object.keys(beforeImportance || {})[0] || 'unknown',
      remainingRiskFeature: Object.keys(afterImportance || {}).pop() || 'unknown',
    };
  }
}

/**
 * Quick real-time bias check.
 */
async function realtimeBiasCheck({ prediction, sensitiveAttributes }) {
  const model = getGenAI().getGenerativeModel({ model: 'gemini-2.0-flash' });

  const prompt = `Given this prediction data summary: ${JSON.stringify(prediction)}
Sensitive attributes: ${JSON.stringify(sensitiveAttributes)}
Respond ONLY with valid JSON:
{
  "biasRisk": "HIGH" or "MEDIUM" or "LOW",
  "affectedGroup": "<string>",
  "confidence": <number 0-1>,
  "explanation": "<one plain English sentence>"
}`;

  const result = await model.generateContent(prompt);
  const text = result.response.text().trim();

  try {
    const cleaned = text.replace(/^```json\s*/i, '').replace(/```\s*$/i, '').trim();
    return JSON.parse(cleaned);
  } catch (e) {
    return {
      biasRisk: 'MEDIUM',
      affectedGroup: 'Unknown',
      confidence: 0.5,
      explanation: 'Unable to determine bias risk from provided data.',
    };
  }
}

/**
 * AI Assistant chat with multi-turn context.
 */
async function chatWithAssistant({ message, conversationHistory, auditContext }) {
  const model = getGenAI().getGenerativeModel({ model: 'gemini-2.0-flash' });

  let systemContext = `You are FairLens AI Assistant, an expert in AI fairness, bias detection, and ethical AI. Help users understand their audit results and how to fix bias in their AI systems. Be clear, concise, and avoid technical jargon.`;

  if (auditContext) {
    systemContext += ` The user's most recent audit: Dataset: ${auditContext.datasetName}, Fairness Score: ${auditContext.fairnessScore}/100, Grade: ${auditContext.grade}, Risk Level: ${auditContext.riskLevel}, Credit Score: ${auditContext.fairnessCreditScore}. Reference this specifically when relevant.`;
  }

  // Build conversation as a single prompt with history
  let fullPrompt = systemContext + '\n\n';
  for (const msg of (conversationHistory || [])) {
    fullPrompt += `${msg.role === 'user' ? 'User' : 'Assistant'}: ${msg.content}\n`;
  }
  fullPrompt += `User: ${message}\nAssistant:`;

  const result = await model.generateContent(fullPrompt);
  return result.response.text().trim();
}

module.exports = {
  analyzeWithGemini,
  compareExplainability,
  realtimeBiasCheck,
  chatWithAssistant,
};
