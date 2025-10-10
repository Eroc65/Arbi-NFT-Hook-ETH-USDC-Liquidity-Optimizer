// watcher/volatility.ts
// Realized volatility (bps) from an array of prices (assumed mid-prices)
export function realizedVolBps(prices: number[]): number {
  if (prices.length < 2) return 0;
  const logRets: number[] = [];
  for (let i = 1; i < prices.length; i++) {
    const r = Math.log(prices[i] / prices[i - 1]);
    logRets.push(r);
  }
  const mean = logRets.reduce((a,b)=>a+b,0) / logRets.length;
  const var_ = logRets.reduce((a,r)=>a + (r-mean)*(r-mean),0) / (logRets.length - 1 || 1);
  const stdev = Math.sqrt(var_);
  // Convert to bps per interval; caller should annualize if desired
  return Math.floor(stdev * 1e4);
}
