# Extended Description — Arbi NFT Hook (ETH/USDC)

**Arbi NFT Hook** is a production-style reference for automated **ETH/USDC** liquidity on **Arbitrum** using **Uniswap v4 hooks**. It combines an on-chain hook (fee collection, range management, enforcement of guardrails) with an off-chain watcher/keeper that scores fee tiers and proposes adjustments based on **realized volatility**, volume, and utilization. The system rebalances only when the **expected net benefit exceeds gas + slippage**, widens ranges in high-vol regimes, and narrows them when markets are calm to maximize **time-in-range** and net fee capture.

**Safety:** configurable gas caps, slippage limits, cooldowns, drawdown ceilings, and a pause/circuit-breaker.  
**Ops:** emits structured events for analytics and includes a `simulate` view to preview the next action and expected improvement before executing.

The repo ships with contracts, tests, docs, and a TypeScript watcher/keeper for hands-off automation. It’s **testnet-ready** (Arbitrum Sepolia recommended) but **unaudited**—run your own tests, start with conservative params, and seek a professional audit before mainnet.

---

## Extras (optional)

**Why it’s different:** Vol-aware ranges, benefit-vs-cost gating, fee-tier scoring, and full guardrails.  

**Status:** Alpha, unaudited. Use on **Arbitrum Sepolia** first.  

**Config checklist:** `ARBITRUM_RPC_URL`, `PRIVATE_KEY` (test key), `KEEPER_URL`, `MIN_EDGE_BPS`, `MAX_GAS_ETH`, `REB_COOLDOWN`.

---

## Link from README
Add this line to your README to link here:

```
See the [Extended Description](docs/extended-description.md) for background, status, and config checklist.
```
