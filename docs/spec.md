Acceptance Criteria — Arbi NFT Hook (ETH/USDC)
Deliverables
1) Contracts (Solidity, Foundry)

LP-manager exposes:

mintPosition(range), increaseLiquidity, decreaseLiquidity, collectFees, rebalanceIfNeeded(), migratePoolIfBetter().

Strategy module computes:

Volatility-aware range (e.g., ±k·ATR or ±σ bands) and a minimum edge required to rebalance.

Pool/fee-tier score using recent volume, fees/APR, utilization, and expected IL.

Risk guardrails:

Max gas per action; slippage limits; min TVL; cooldowns; circuit-breaker/pause.

Events & views:

Fees earned, time-in-range %, realized PnL, IL estimate, and decision telemetry.

2) Automation

Keeper interface for Chainlink/Gelato.

Sample serverless cron (TypeScript) that calls rebalanceIfNeeded() and collectFees() on schedule or on thresholds.

3) Off-chain watcher (TypeScript)

Pulls pool stats (volume, TVL, fee APR, tick spacing), computes volatility, scores pools, proposes next range.

Submits proposals on-chain via the manager (owner/role-gated).

4) Config & Safety

.env / config for RPC_URL, PRIVATE_KEY (deployer/ops), optional SAFE_ADDRESS, GAS_CAPS.

Role-based access (owner/operator) or Gnosis Safe integration.

5) Docs

README sections: How it works, Deploy, Run keeper, Risk, Metrics.

Acceptance Criteria (must pass)

Rebalance only when expected net benefit > gas + slippage.

Pool/fee tier chosen via a transparent scoring function (e.g., APR × time-in-range probability).

Expose a simulate view to preview next action and expected improvement.

Emit structured events for every decision; CLI prints a daily summary.
