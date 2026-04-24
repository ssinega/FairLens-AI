/**
 * globalStats.js — Update Firestore global aggregated statistics
 */
const admin = require('firebase-admin');

async function updateGlobalStats({ fairnessScore, creditScore, industryTemplate }) {
  const db = admin.firestore();
  const ref = db.collection('globalStats').doc('summary');

  try {
    await db.runTransaction(async (t) => {
      const doc = await t.get(ref);
      const data = doc.exists ? doc.data() : {
        totalAudits: 0,
        averageFairnessScore: 0,
        averageCreditScore: 0,
        totalOrganizations: 0,
        creditScoreDistribution: { excellent: 0, good: 0, risky: 0, highRisk: 0 },
        sectorBreakdown: {
          hiring:     { count: 0, avgScore: 0 },
          loan:       { count: 0, avgScore: 0 },
          healthcare: { count: 0, avgScore: 0 },
        },
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      };

      const newTotal = (data.totalAudits || 0) + 1;
      const newAvgScore = ((data.averageFairnessScore || 0) * (newTotal - 1) + fairnessScore) / newTotal;
      const newAvgCredit = ((data.averageCreditScore || 0) * (newTotal - 1) + creditScore) / newTotal;

      // Update credit distribution
      const dist = { ...(data.creditScoreDistribution || {}) };
      if (creditScore >= 800) dist.excellent = (dist.excellent || 0) + 1;
      else if (creditScore >= 700) dist.good = (dist.good || 0) + 1;
      else if (creditScore >= 600) dist.risky = (dist.risky || 0) + 1;
      else dist.highRisk = (dist.highRisk || 0) + 1;

      // Update sector breakdown
      const sector = { ...(data.sectorBreakdown || {}) };
      const key = ['hiring', 'loan', 'healthcare'].includes(industryTemplate) ? industryTemplate : null;
      if (key) {
        const s = sector[key] || { count: 0, avgScore: 0 };
        const newCount = s.count + 1;
        sector[key] = { count: newCount, avgScore: ((s.avgScore * s.count) + fairnessScore) / newCount };
      }

      t.set(ref, {
        totalAudits: newTotal,
        averageFairnessScore: Math.round(newAvgScore * 10) / 10,
        averageCreditScore: Math.round(newAvgCredit),
        totalOrganizations: newTotal,
        creditScoreDistribution: dist,
        sectorBreakdown: sector,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    });
  } catch (e) {
    console.error('globalStats update failed:', e.message);
  }
}

module.exports = { updateGlobalStats };
