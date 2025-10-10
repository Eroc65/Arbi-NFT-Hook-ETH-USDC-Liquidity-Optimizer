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
# Architecture Documentation

## System Overview

The NFT LP Hook system is designed to optimize Uniswap V3 liquidity provision on Arbitrum for the ETH/USDC pair. The system automatically manages positions to maximize returns while protecting against losses.

## Component Architecture

### 1. Core Contract: NFTLPHook.sol

The main contract implementing all core functionality:

```
┌─────────────────────────────────────────────────────────────┐
│                       NFTLPHook                              │
├─────────────────────────────────────────────────────────────┤
│  State Variables                                             │
│  - Position tracking (tokenId, ticks, liquidity)            │
│  - Volatility metrics (current, last update)                │
│  - Guardrails (gas, slippage, drawdown limits)              │
│  - Performance metrics (fees collected, liquidity)           │
├─────────────────────────────────────────────────────────────┤
│  Core Functions                                              │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Auto-Fee Collection                                    │ │
│  │ - collectFees()                                        │ │
│  │ - Time/value threshold checks                          │ │
│  │ - Automatic collection trigger                         │ │
│  └────────────────────────────────────────────────────────┘ │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Fee Tier Optimization                                  │ │
│  │ - optimizeFeeTier()                                    │ │
│  │ - Volatility-based selection (500/3000/10000)          │ │
│  │ - Dynamic switching logic                              │ │
│  └────────────────────────────────────────────────────────┘ │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Volatility Management                                  │ │
│  │ - updateVolatility()                                   │ │
│  │ - calculateOptimalRange()                              │ │
│  │ - Range adaptation (200/500/1000 bps)                  │ │
│  └────────────────────────────────────────────────────────┘ │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Position Rebalancing                                   │ │
│  │ - rebalancePosition()                                  │ │
│  │ - Fee collection + liquidity removal + new position    │ │
│  │ - Gas-efficient execution                              │ │
│  └────────────────────────────────────────────────────────┘ │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Guardrails                                             │ │
│  │ - checkGasPrice() modifier                             │ │
│  │ - checkDrawdown() modifier                             │ │
│  │ - updateGuardrails()                                   │ │
│  │ - emergencyStop()                                      │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### 2. Interface Contracts

#### INonfungiblePositionManager.sol
Interfaces with Uniswap V3 Position Manager for:
- Minting new positions
- Increasing/decreasing liquidity
- Collecting fees
- Burning positions

#### IUniswapV3Pool.sol
Interfaces with Uniswap V3 pools for:
- Reading current tick/price
- Getting pool parameters
- Querying liquidity

### 3. Library Contracts

#### VolatilityOracle.sol
Provides volatility calculation utilities:
- `calculateVolatility()` - Computes volatility from price array
- `estimateVolatilityFromPriceChange()` - Quick volatility estimate
- `sqrt()` - Babylonian square root method

#### TickMath.sol
Handles tick calculations:
- `calculateTickFromRange()` - Converts basis points to ticks
- `roundToTickSpacing()` - Ensures valid tick values

## Data Flow

### Fee Collection Flow
```
┌──────────────────┐
│ Threshold Check  │
│ (Time or Value)  │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│  collectFees()   │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Position Manager │
│  collect() call  │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Update Tracking  │
│ (totalFees, etc) │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Emit Event       │
│ FeesCollected    │
└──────────────────┘
```

### Rebalancing Flow
```
┌──────────────────┐
│ Owner Initiates  │
│ rebalancePosition│
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Check Guardrails │
│ (Gas & Drawdown) │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Collect Pending  │
│     Fees         │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Remove Liquidity │
│ from Old Position│
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Optimize Fee Tier│
│ (if needed)      │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Create New       │
│ Position         │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Update State     │
│ Variables        │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Emit Event       │
│PositionRebalanced│
└──────────────────┘
```

### Volatility Update Flow
```
┌──────────────────┐
│ Owner/Oracle     │
│ calls            │
│ updateVolatility │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Check Update     │
│ Interval         │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Update Volatility│
│ State Variable   │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Trigger Range    │
│ Recalculation    │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Potentially      │
│ Trigger Rebalance│
└──────────────────┘
```

## Decision Logic

### Fee Tier Selection Algorithm

```python
def select_fee_tier(volatility):
    if volatility < LOW_VOLATILITY_THRESHOLD (5%):
        # Lower fees attract more volume in stable markets
        return 500  # 0.05%
    elif volatility > HIGH_VOLATILITY_THRESHOLD (20%):
        # Higher fees compensate for IL in volatile markets
        return 10000  # 1.00%
    else:
        # Standard tier for normal conditions
        return 3000  # 0.30%
```

### Range Width Selection Algorithm

```python
def select_range_width(volatility):
    if volatility < LOW_VOLATILITY_THRESHOLD (5%):
        # Tight range maximizes fees when price is stable
        return 200  # ±2%
    elif volatility > HIGH_VOLATILITY_THRESHOLD (20%):
        # Wide range reduces rebalancing costs
        return 1000  # ±10%
    else:
        # Balanced approach
        return 500  # ±5%
```

### Fee Collection Trigger Logic

```python
def should_collect_fees():
    time_threshold = (current_time >= last_collection + collection_interval)
    value_threshold = (estimated_fee_value >= min_collection_threshold)
    
    return time_threshold OR value_threshold
```

## Integration Points

### Arbitrum Addresses

| Component | Address | Purpose |
|-----------|---------|---------|
| Position Manager | `0xC36442b4a4522E871399CD717aBDD847Ab11FE88` | Manage NFT positions |
| WETH | `0x82aF49447D8a07e3bd95BD0d56f35241523fBab1` | Token 0 in pair |
| USDC | `0xaf88d065e77c8cC2239327C5EDb3A432268e5831` | Token 1 in pair |
| Pool 0.05% | `0xC6962004f452bE9203591991D15f6b388e09E8D0` | Low fee tier pool |
| Pool 0.30% | `0xC31E54c7a869B9FcBEcc14363CF510d1c41fa443` | Medium fee tier pool |

### External Calls

The contract makes external calls to:
1. **Uniswap V3 Position Manager**
   - `mint()` - Create new positions
   - `increaseLiquidity()` - Add liquidity
   - `decreaseLiquidity()` - Remove liquidity
   - `collect()` - Collect fees
   - `burn()` - Burn NFT positions

2. **Uniswap V3 Pools**
   - `slot0()` - Get current tick/price
   - `liquidity()` - Get pool liquidity

## Security Model

### Access Control

| Function | Access | Rationale |
|----------|--------|-----------|
| `collectFees()` | Public | Safe, only affects owned position |
| `updateVolatility()` | Owner | Critical parameter update |
| `rebalancePosition()` | Owner | High-impact operation |
| `updateGuardrails()` | Owner | Security parameters |
| `emergencyStop()` | Owner | Emergency control |

### Protection Mechanisms

1. **ReentrancyGuard**
   - Applied to all state-changing functions
   - Prevents reentrancy attacks

2. **Gas Price Checks**
   - `checkGasPrice()` modifier
   - Prevents expensive operations during congestion

3. **Drawdown Limits**
   - `checkDrawdown()` modifier
   - Automatically stops if losses exceed limit

4. **Input Validation**
   - All parameters validated
   - Prevents invalid state

5. **Owner-only Critical Functions**
   - Uses OpenZeppelin's Ownable
   - Only owner can call critical functions

## Performance Considerations

### Gas Optimization

1. **Batch Operations**
   - Rebalancing collects fees + removes liquidity + creates new position in one tx
   - Reduces overall gas costs

2. **Efficient Storage**
   - Packed storage where possible
   - Minimizes storage reads/writes

3. **View Functions**
   - Calculation functions are view-only
   - No gas cost for off-chain queries

### Net Return Maximization

The system optimizes for net returns after costs:

```
Net Return = Fee Income - Gas Costs - Slippage Costs - Impermanent Loss
```

Strategy:
1. **Fee Income**: Optimize tier and range for maximum fee capture
2. **Gas Costs**: Limit rebalancing frequency, check gas prices
3. **Slippage**: Enforce slippage limits on all trades
4. **IL**: Use volatility-adjusted ranges to balance IL vs fee capture

## Monitoring & Observability

### Events

All key operations emit events:
- `FeesCollected(amount0, amount1, timestamp)`
- `PositionRebalanced(oldTokenId, newTokenId, tickLower, tickUpper)`
- `FeeTierOptimized(oldFeeTier, newFeeTier)`
- `VolatilityUpdated(newVolatility, timestamp)`
- `GuardrailsUpdated(maxGasPrice, maxSlippageBps, maxDrawdownBps)`
- `EmergencyStop(reason)`

### View Functions

Monitor system state:
- `getCurrentPosition()` - Current position details
- `getPerformanceMetrics()` - Fees, liquidity, drawdown
- `getGuardrails()` - Current safety limits
- `optimizeFeeTier()` - What tier should be used
- `calculateOptimalRange()` - What range should be used

## Deployment Process

1. **Pre-deployment**
   - Review Arbitrum addresses
   - Verify gas prices acceptable
   - Prepare initial parameters

2. **Deployment**
   - Deploy NFTLPHook contract
   - Verify on Arbiscan
   - Transfer ownership if needed

3. **Initialization**
   - Set initial volatility
   - Approve tokens
   - Create first position
   - Set appropriate guardrails

4. **Operation**
   - Regular volatility updates
   - Monitor performance
   - Rebalance as needed
   - Collect fees automatically

## Upgrade Path

While this version is not upgradeable, future versions could implement:

1. **Proxy Pattern**
   - TransparentUpgradeableProxy or UUPS
   - Allows bug fixes and enhancements

2. **Governance**
   - Timelock for parameter changes
   - Multi-sig for critical operations

3. **Oracle Integration**
   - Chainlink or other oracles for volatility data
   - Automated volatility updates

4. **Advanced Strategies**
   - Machine learning models
   - Multi-pool optimization
   - Cross-chain liquidity management

## Testing Strategy

### Unit Tests
- Individual function testing
- Edge case validation
- Access control verification

### Integration Tests
- Full rebalancing flow
- Fee collection process
- Emergency procedures

### Simulation Tests
- Historical price data replay
- Performance backtesting
- Stress testing

## Risk Mitigation

### Smart Contract Risks
- ✅ ReentrancyGuard protection
- ✅ Input validation
- ✅ Access controls
- ⚠️ Not yet audited

### Economic Risks
- ✅ Drawdown limits
- ✅ Slippage protection
- ✅ Gas price limits
- ✅ Emergency stop

### Operational Risks
- ✅ Event logging
- ✅ View functions for monitoring
- ✅ Clear error messages
- ✅ Emergency procedures

## Future Enhancements

### Phase 2
- [ ] Professional security audit
- [ ] Automated bot for volatility updates
- [ ] Advanced volatility models (GARCH)
- [ ] Backtesting framework

### Phase 3
- [ ] Multi-pool support
- [ ] Cross-chain deployment
- [ ] Governance token
- [ ] Web dashboard

### Phase 4
- [ ] Machine learning optimization
- [ ] Flash loan integration
- [ ] MEV protection
- [ ] Mobile app
