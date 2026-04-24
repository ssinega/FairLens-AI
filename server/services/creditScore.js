/**
 * creditScore.js — Fairness Credit Score engine (300-900)
 */

/**
 * Calculate Fairness Credit Score from fairness score (0-100).
 * Formula: creditScore = 300 + (fairnessScore / 100) * 600
 */
function calculateCreditScore(fairnessScore) {
  const score = Math.round(300 + (fairnessScore / 100) * 600);
  return Math.min(900, Math.max(300, score));
}

/**
 * Get credit score classification.
 */
function classifyCreditScore(creditScore) {
  if (creditScore >= 800) return 'Excellent — Highly Fair AI';
  if (creditScore >= 700) return 'Good — Mostly Fair';
  if (creditScore >= 600) return 'Risky — Bias Detected';
  return 'High Bias Risk — Immediate Action Required';
}

/**
 * Calculate rolling average credit score from last N audits.
 */
function rollingAverageCreditScore(history, newScore, n = 5) {
  const recent = [...history.slice(-n + 1), { score: newScore }];
  const sum = recent.reduce((acc, h) => acc + (h.score || 0), 0);
  return Math.round(sum / recent.length);
}

module.exports = {
  calculateCreditScore,
  classifyCreditScore,
  rollingAverageCreditScore,
};
