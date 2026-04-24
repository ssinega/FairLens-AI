/**
 * remediation.js — Inverse frequency reweighting for bias mitigation
 */

function computeReweights(data, sensitiveAttrs) {
  const totalCount = data.length;
  const groupCounts = {};
  for (const row of data) {
    const key = sensitiveAttrs.map(a => String(row[a] ?? 'unknown')).join('|');
    groupCounts[key] = (groupCounts[key] || 0) + 1;
  }
  const numGroups = Object.keys(groupCounts).length;
  const rawWeights = data.map(row => {
    const key = sensitiveAttrs.map(a => String(row[a] ?? 'unknown')).join('|');
    return totalCount / (numGroups * (groupCounts[key] || 1));
  });
  const weightSum = rawWeights.reduce((a, b) => a + b, 0);
  return rawWeights.map(w => (w * totalCount) / weightSum);
}

function generateReweightedCsv(data, weights) {
  if (!data.length) return '';
  const headers = [...Object.keys(data[0]), 'sample_weight'];
  const rows = [headers.join(',')];
  for (let i = 0; i < data.length; i++) {
    const vals = headers.map(h => {
      if (h === 'sample_weight') return weights[i].toFixed(6);
      const v = data[i][h] ?? '';
      return String(v).includes(',') ? `"${v}"` : v;
    });
    rows.push(vals.join(','));
  }
  return rows.join('\n');
}

module.exports = { computeReweights, generateReweightedCsv };
