// watcher/scoring.ts
export type Tier = { fee: 100 | 500 | 3000 | 10000; aprBps: number; utilizationBps: number };

function timeInRangeBps(volBps: number, fee: Tier['fee']): number {
  const tierFactor = fee === 100 ? 12 : fee === 500 ? 18 : fee === 3000 ? 26 : 32;
  const decay = Math.floor((volBps * 100) / tierFactor);
  return decay >= 10000 ? 0 : 10000 - decay;
}

export function scoreTier(volBps: number, t: Tier): number {
  const tir = timeInRangeBps(volBps, t.fee);
  const util = t.utilizationBps || 8000;
  return Math.floor((t.aprBps * tir * util) / 1e8);
}

export function pickBest(volBps: number, tiers: Tier[]) {
  let best = { fee: 100 as Tier['fee'], score: -1, index: -1 };
  tiers.forEach((t, i) => {
    const s = scoreTier(volBps, t);
    if (s > best.score) best = { fee: t.fee, score: s, index: i };
  });
  return best;
}
