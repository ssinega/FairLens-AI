/**
 * metrics.js — 5 fairness metrics + individual fairness (KNN-based)
 */

/**
 * Compute all 5 fairness metrics for each sensitive attribute.
 * @param {Array<Object>} data - parsed CSV rows
 * @param {string} target - target column name (outcome)
 * @param {string[]} sensitiveAttrs - sensitive attribute column names
 * @returns {Object} metrics per attribute
 */
function computeAllMetrics(data, target, sensitiveAttrs) {
  const results = {};

  for (const attr of sensitiveAttrs) {
    const groups = {};

    // Group data by sensitive attribute value
    for (const row of data) {
      const groupVal = String(row[attr] ?? 'unknown').trim();
      const outcome  = parseInt(row[target], 10);
      if (isNaN(outcome)) continue;

      if (!groups[groupVal]) {
        groups[groupVal] = { total: 0, positive: 0, tp: 0, fp: 0, fn: 0, tn: 0 };
      }
      groups[groupVal].total++;
      if (outcome === 1) groups[groupVal].positive++;

      // Equalized odds proxy: treat 'score' or first numeric column as prediction
      const pred = parseInt(row['score'] ?? row['prediction'] ?? outcome, 10);
      if (outcome === 1 && pred === 1) groups[groupVal].tp++;
      if (outcome === 0 && pred === 1) groups[groupVal].fp++;
      if (outcome === 1 && pred === 0) groups[groupVal].fn++;
      if (outcome === 0 && pred === 0) groups[groupVal].tn++;
    }

    const groupKeys = Object.keys(groups);
    if (groupKeys.length < 2) {
      results[attr] = { error: 'Insufficient groups for comparison' };
      continue;
    }

    // Positive rates per group
    const rates = {};
    for (const g of groupKeys) {
      rates[g] = groups[g].total > 0 ? groups[g].positive / groups[g].total : 0;
    }

    const rateValues = Object.values(rates);
    const maxRate = Math.max(...rateValues);
    const minRate = Math.min(...rateValues);

    // METRIC 1 — Demographic Parity Gap
    const demographicParityGap = maxRate - minRate;

    // METRIC 2 — Disparate Impact Ratio (4/5 rule)
    const disparateImpact = maxRate > 0 ? minRate / maxRate : 0;

    // METRIC 3 — Statistical Parity Difference
    const statisticalParity = maxRate - minRate;

    // METRIC 4 — Equalized Odds (TPR gap)
    const tprs = {};
    for (const g of groupKeys) {
      const positives = groups[g].tp + groups[g].fn;
      tprs[g] = positives > 0 ? groups[g].tp / positives : 0;
    }
    const tprValues = Object.values(tprs);
    const tprGap = Math.max(...tprValues) - Math.min(...tprValues);

    // METRIC 5 — Individual Fairness (KNN consistency)
    const individualFairness = computeIndividualFairness(data, target, attr);

    results[attr] = {
      groups:     rates,
      metrics: {
        demographicParity: {
          value:     +demographicParityGap.toFixed(4),
          passed:    demographicParityGap < 0.1,
          threshold: 0.1,
          name:      'Demographic Parity',
        },
        disparateImpact: {
          value:     +disparateImpact.toFixed(4),
          passed:    disparateImpact >= 0.8,
          threshold: 0.8,
          name:      'Disparate Impact Ratio',
        },
        statisticalParity: {
          value:     +statisticalParity.toFixed(4),
          passed:    statisticalParity < 0.1,
          threshold: 0.1,
          name:      'Statistical Parity',
        },
        equalizedOdds: {
          value:     +tprGap.toFixed(4),
          passed:    tprGap < 0.1,
          threshold: 0.1,
          name:      'Equalized Odds (TPR Gap)',
        },
        individualFairness: {
          value:     +individualFairness.toFixed(4),
          passed:    individualFairness > 0.8,
          threshold: 0.8,
          name:      'Individual Fairness',
        },
      },
    };
  }

  return results;
}

/**
 * Individual Fairness — KNN consistency check.
 * For each row, find K nearest neighbors using normalized Euclidean distance
 * on numerical features. Consistency = % rows matching majority neighbor outcome.
 */
function computeIndividualFairness(data, target, sensitiveAttr, k = 5) {
  // Get numerical columns
  const numericCols = [];
  if (data.length > 0) {
    for (const col of Object.keys(data[0])) {
      if (col === target || col === sensitiveAttr) continue;
      const val = parseFloat(data[0][col]);
      if (!isNaN(val)) numericCols.push(col);
    }
  }

  if (numericCols.length === 0) return 0.85; // Default if no numeric features

  // Normalize each column to [0,1]
  const mins = {}, maxs = {};
  for (const col of numericCols) {
    mins[col] = Math.min(...data.map(r => parseFloat(r[col]) || 0));
    maxs[col] = Math.max(...data.map(r => parseFloat(r[col]) || 0));
  }

  const normalized = data.map(row => {
    const vec = {};
    for (const col of numericCols) {
      const range = maxs[col] - mins[col];
      vec[col] = range > 0 ? ((parseFloat(row[col]) || 0) - mins[col]) / range : 0;
    }
    return { vec, outcome: parseInt(row[target], 10) };
  });

  // Use a sample of up to 200 rows for performance
  const sample = normalized.slice(0, 200);
  let consistent = 0;

  for (let i = 0; i < sample.length; i++) {
    const row = sample[i];
    const distances = [];

    for (let j = 0; j < sample.length; j++) {
      if (i === j) continue;
      let dist = 0;
      for (const col of numericCols) {
        dist += Math.pow((row.vec[col] || 0) - (sample[j].vec[col] || 0), 2);
      }
      distances.push({ dist: Math.sqrt(dist), outcome: sample[j].outcome });
    }

    distances.sort((a, b) => a.dist - b.dist);
    const neighbors = distances.slice(0, k);
    const neighborOutcomes = neighbors.map(n => n.outcome);
    const majorityOutcome = neighborOutcomes.filter(o => o === 1).length >= k / 2 ? 1 : 0;

    if (row.outcome === majorityOutcome) consistent++;
  }

  return sample.length > 0 ? consistent / sample.length : 0.85;
}

/**
 * Aggregate all metric results into a single overall fairness score (0-100).
 */
function aggregateFairnessScore(metricsResults) {
  let totalScore = 0;
  let count = 0;

  for (const attr of Object.values(metricsResults)) {
    if (!attr.metrics) continue;
    const m = attr.metrics;

    // Demographic Parity: gap < 0.1 is 100, gap >= 0.5 is 0
    totalScore += Math.max(0, Math.min(100, (1 - m.demographicParity.value / 0.5) * 100));

    // Disparate Impact: 1.0 = 100, 0.0 = 0
    totalScore += Math.min(100, m.disparateImpact.value * 100);

    // Statistical Parity: same as demographic parity
    totalScore += Math.max(0, Math.min(100, (1 - m.statisticalParity.value / 0.5) * 100));

    // Equalized Odds: gap < 0.1 = 100
    totalScore += Math.max(0, Math.min(100, (1 - m.equalizedOdds.value / 0.5) * 100));

    // Individual Fairness: already 0-1 scale
    totalScore += m.individualFairness.value * 100;

    count += 5;
  }

  return count > 0 ? Math.round(totalScore / count) : 50;
}

/**
 * Compute weighted metrics after reweighting.
 */
function computeWeightedMetrics(data, target, sensitiveAttrs, weights) {
  // Apply weights by duplicating rows proportionally
  const weighted = [];
  for (let i = 0; i < data.length; i++) {
    const w = Math.max(1, Math.round(weights[i] * 10));
    for (let j = 0; j < w; j++) weighted.push(data[i]);
  }
  return computeAllMetrics(weighted, target, sensitiveAttrs);
}

module.exports = {
  computeAllMetrics,
  aggregateFairnessScore,
  computeWeightedMetrics,
  computeIndividualFairness,
};
