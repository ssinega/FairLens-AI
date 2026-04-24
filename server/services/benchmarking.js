/**
 * benchmarking.js — Global comparison and percentile ranking
 */

/**
 * Calculate percentile rank vs global dataset scores.
 * @param {number} userScore - user's fairness score
 * @param {Array<number>} allScores - array of all audit scores
 * @returns {number} percentile (0-100)
 */
function calculatePercentile(userScore, allScores) {
  if (!allScores || allScores.length === 0) return 50;
  const below = allScores.filter(s => s < userScore).length;
  return Math.round((below / allScores.length) * 100);
}

/**
 * Build benchmark comparison object.
 */
function buildBenchmarkComparison(userScore, globalStats) {
  const globalAverage = globalStats?.averageFairnessScore || 65;
  const percentile = globalStats?.percentileRank || calculatePercentile(userScore, [globalAverage]);

  let message;
  if (percentile > 50) {
    message = `Your dataset is fairer than ${percentile}% of datasets analyzed globally`;
  } else {
    message = `Your dataset is more biased than ${100 - percentile}% of datasets analyzed globally`;
  }

  return {
    userScore,
    globalAverage,
    percentileRank: percentile,
    message,
  };
}

module.exports = {
  calculatePercentile,
  buildBenchmarkComparison,
};
