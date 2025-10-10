# System Architecture

## Overview

The Arbi NFT Hook system is built on Uniswap v4's hook architecture, providing automated liquidity optimization for ETH/USDC pools on Arbitrum.

## Component Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    Uniswap v4 Pool Manager                  │
└────────────────┬────────────────────────────────────────────┘
                 │
                 │ Hook Callbacks
                 │
┌────────────────▼────────────────────────────────────────────┐
│                      ArbiNFTHook                            │
│  - Hook lifecycle management                                │
│  - Position tracking                                        │
│  - Fee collection logic                                     │
│  - Rebalancing orchestration                                │
│  - Safety guardrails enforcement                            │
└──────┬─────────────────────┬────────────────────────────────┘
       │                     │
       │                     │
       │                     │
┌──────▼──────────┐   ┌──────▼──────────┐
│ VolatilityOracle│   │  FeeOptimizer   │
│                 │   │                 │
│ - Price history │   │ - Tier scoring  │
│ - Vol calc      │   │ - APR estimates │
│ - Snapshots     │   │ - Stats track   │
└─────────────────┘   └─────────────────┘
```

## Hook Lifecycle

### 1. Pool Initialization
```
User creates pool → beforeInitialize() → afterInitialize()
                         ↓                      ↓
                   Validate pool        Record initial price
```

### 2. Adding Liquidity
```
User adds liquidity → beforeAddLiquidity() → Pool updates → afterAddLiquidity()
                            ↓                                      ↓
                      Gas check                              Track position
                      Fee tier opt                           Store range
```

### 3. Swap Execution
```
User swaps → beforeSwap() → Pool executes → afterSwap()
                 ↓                              ↓
           Slippage check                 Collect fees
           Volume tracking                Check rebalance
                                         Update oracle
```

### 4. Removing Liquidity
```
User removes → beforeRemoveLiquidity() → Pool updates → afterRemoveLiquidity()
                      ↓
                 Collect fees
                 Clean up tracking
```

## Data Flow

### Volatility Tracking
```
Swap occurs
    ↓
Extract price from sqrtPriceX96
    ↓
Record snapshot (if interval elapsed)
    ↓
Calculate instant volatility
    ↓
Update cumulative volatility
    ↓
Maintain rolling 24h window
```

### Fee Tier Optimization
```
Volatility Oracle provides current volatility
    ↓
FeeOptimizer scores all tiers:
  - High vol → prefer 1% tier (compensate IL)
  - Med vol → prefer 0.3% tier (balance)
  - Low vol → prefer 0.05% tier (competitive)
    ↓
Consider historical utilization rates
    ↓
Return optimal tier + expected APR
```

### Rebalancing Decision
```
Check cooldown period (1 hour min)
    ↓
Get current tick from pool
    ↓
Compare to position range
    ↓
If within threshold% of boundary:
    ↓
    Calculate new optimal range from volatility
    ↓
    Verify drawdown protection
    ↓
    Execute rebalance
```

## Storage Layout

### ArbiNFTHook
```solidity
- config: Config struct (7 slots)
- positions: mapping(address => Position) (6 slots per entry)
- feeTierVolumes: mapping(uint24 => uint256) (1 slot per tier)
- priceSnapshots: uint256[] (dynamic)
- snapshotTimestamps: uint256[] (dynamic)
```

### VolatilityOracle
```solidity
- observations: PriceObservation[] (3 slots per observation, max 96)
- lastObservationTime: uint256 (1 slot)
```

### FeeOptimizer
```solidity
- volatilityOracle: address (1 slot)
- feeTiers: uint24[] (4 elements, 1 slot)
- feeTierStats: mapping(uint24 => FeeTierStats) (4 slots per tier)
```

## Gas Optimization Strategies

1. **Batch Operations**: Combine fee collection with swaps
2. **Efficient Storage**: Pack structs tightly
3. **Lazy Updates**: Only update when necessary
4. **View Functions**: Extensive use for off-chain queries
5. **Circular Buffers**: Fixed-size arrays for history
6. **Bitwise Operations**: Fast fee tier encoding

## Security Considerations

### Access Control
- No admin functions in MVP
- All operations permissionless
- Users control their own positions

### Reentrancy Protection
- Follows checks-effects-interactions pattern
- State updates before external calls
- No direct ETH transfers (uses PoolManager)

### Input Validation
- All parameters validated
- Range checks on ticks
- Slippage limits enforced
- Gas price limits

### Failure Modes
- Graceful degradation on oracle failure (default volatility)
- Skip rebalance if conditions not met
- Revert on safety violations

## Upgrade Path

Current implementation is immutable. Future versions could add:
- Proxy pattern for upgradeability
- Governance for parameter updates
- Multi-signature controls
- Emergency pause mechanism

## Integration Points

### External Dependencies
- Uniswap v4 PoolManager
- Arbitrum L2 infrastructure
- ETH/USDC token contracts

### Events for Integration
- `PositionCreated`: Track new positions
- `FeesCollected`: Monitor fee collection
- `PositionRebalanced`: Watch range adjustments
- `FeeTierOptimized`: Observe tier changes

## Performance Metrics

### Target Specifications
- Gas per swap: < 100k additional
- Rebalance frequency: 1-24 hours
- Fee collection: Every swap (minimal gas)
- Volatility update: Every 15 minutes

### Monitoring
- Position utilization rate
- Fee collection efficiency
- Rebalancing success rate
- IL vs fee generation ratio
