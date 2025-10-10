// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IPoolManager} from "./interfaces/IPoolManager.sol";
import {Hooks} from "./libraries/Hooks.sol";
import {BaseHook} from "./base/BaseHook.sol";
import {PoolKey} from "./types/PoolKey.sol";
import {PoolId} from "./types/PoolId.sol";
import {BalanceDelta} from "./types/BalanceDelta.sol";
import {BeforeSwapDelta} from "./types/BeforeSwapDelta.sol";

/// @title ArbiNFTHook
/// @notice NFT LP hook for Arbitrum that optimizes ETH/USDC liquidity positions
/// @dev Implements auto-fee collection, optimal pool/fee tier selection, and volatility-based range adjustments
contract ArbiNFTHook is BaseHook {
    // Configuration parameters
    struct Config {
        uint24 minFeeTier;          // Minimum fee tier (e.g., 500 = 0.05%)
        uint24 maxFeeTier;          // Maximum fee tier (e.g., 10000 = 1%)
        uint256 maxGasPrice;        // Maximum gas price for operations (in wei)
        uint256 maxSlippage;        // Maximum slippage tolerance (basis points, e.g., 100 = 1%)
        uint256 maxDrawdown;        // Maximum drawdown limit (basis points, e.g., 2000 = 20%)
        uint256 volatilityWindow;   // Time window for volatility calculation (seconds)
        uint256 rebalanceThreshold; // Price deviation threshold to trigger rebalance (basis points)
    }

    struct Position {
        uint128 liquidity;
        int24 tickLower;
        int24 tickUpper;
        uint256 feesCollected;
        uint256 lastRebalance;
        uint24 currentFeeTier;
    }

    // State variables
    Config public config;
    mapping(address => Position) public positions;
    mapping(uint24 => uint256) public feeTierVolumes; // Track volume per fee tier
    
    // Volatility tracking
    uint256[] public priceSnapshots;
    uint256[] public snapshotTimestamps;
    uint256 public constant MAX_SNAPSHOTS = 24; // 24 hour window with hourly snapshots
    
    // Events
    event PositionCreated(address indexed owner, int24 tickLower, int24 tickUpper, uint128 liquidity);
    event FeesCollected(address indexed owner, uint256 amount);
    event PositionRebalanced(address indexed owner, int24 newTickLower, int24 newTickUpper);
    event FeeTierOptimized(address indexed owner, uint24 oldTier, uint24 newTier);
    event ConfigUpdated(Config newConfig);

    constructor(IPoolManager _poolManager, Config memory _config) BaseHook(_poolManager) {
        config = _config;
    }

    /// @notice Returns the hook permissions
    function getHookPermissions() public pure override returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: true,
            afterInitialize: true,
            beforeAddLiquidity: true,
            afterAddLiquidity: true,
            beforeRemoveLiquidity: true,
            afterRemoveLiquidity: true,
            beforeSwap: true,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    /// @notice Hook called before pool initialization
    function beforeInitialize(address, PoolKey calldata key, uint160, bytes calldata)
        external
        override
        returns (bytes4)
    {
        // Validate that this is the ETH/USDC pool
        require(isValidETHUSDCPool(key), "Invalid pool");
        return this.beforeInitialize.selector;
    }

    /// @notice Hook called after pool initialization
    function afterInitialize(address, PoolKey calldata, uint160 sqrtPriceX96, int24, bytes calldata)
        external
        override
        returns (bytes4)
    {
        // Initialize price tracking
        _recordPriceSnapshot(sqrtPriceX96);
        return this.afterInitialize.selector;
    }

    /// @notice Hook called before adding liquidity
    function beforeAddLiquidity(
        address sender,
        PoolKey calldata key,
        IPoolManager.ModifyLiquidityParams calldata params,
        bytes calldata
    ) external override returns (bytes4) {
        // Check gas price guardrail
        require(tx.gasprice <= config.maxGasPrice, "Gas price too high");
        
        // Optimize fee tier before adding liquidity
        uint24 optimalFeeTier = _calculateOptimalFeeTier(key);
        if (optimalFeeTier != key.fee) {
            emit FeeTierOptimized(sender, key.fee, optimalFeeTier);
        }

        return this.beforeAddLiquidity.selector;
    }

    /// @notice Hook called after adding liquidity
    function afterAddLiquidity(
        address sender,
        PoolKey calldata,
        IPoolManager.ModifyLiquidityParams calldata params,
        BalanceDelta,
        bytes calldata
    ) external override returns (bytes4, BalanceDelta) {
        // Update position tracking
        Position storage pos = positions[sender];
        pos.liquidity = uint128(uint256(int256(params.liquidityDelta)));
        pos.tickLower = params.tickLower;
        pos.tickUpper = params.tickUpper;
        pos.lastRebalance = block.timestamp;

        emit PositionCreated(sender, params.tickLower, params.tickUpper, pos.liquidity);
        
        return (this.afterAddLiquidity.selector, BalanceDelta.wrap(0));
    }

    /// @notice Hook called before removing liquidity
    function beforeRemoveLiquidity(
        address sender,
        PoolKey calldata,
        IPoolManager.ModifyLiquidityParams calldata,
        bytes calldata
    ) external override returns (bytes4) {
        // Auto-collect fees before removing liquidity
        _collectFees(sender);
        return this.beforeRemoveLiquidity.selector;
    }

    /// @notice Hook called after removing liquidity
    function afterRemoveLiquidity(
        address,
        PoolKey calldata,
        IPoolManager.ModifyLiquidityParams calldata,
        BalanceDelta,
        bytes calldata
    ) external override returns (bytes4, BalanceDelta) {
        return (this.afterRemoveLiquidity.selector, BalanceDelta.wrap(0));
    }

    /// @notice Hook called before swap execution
    function beforeSwap(address, PoolKey calldata key, IPoolManager.SwapParams calldata params, bytes calldata)
        external
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        // Check slippage protection
        _checkSlippage(params);
        
        // Track volume for fee tier optimization
        feeTierVolumes[key.fee] += uint256(params.amountSpecified < 0 ? -params.amountSpecified : params.amountSpecified);

        return (this.beforeSwap.selector, BeforeSwapDelta.wrap(0), 0);
    }

    /// @notice Hook called after swap execution
    function afterSwap(
        address sender,
        PoolKey calldata,
        IPoolManager.SwapParams calldata,
        BalanceDelta,
        bytes calldata
    ) external override returns (bytes4, int128) {
        // Auto-collect fees after significant swaps
        Position storage pos = positions[sender];
        if (pos.liquidity > 0) {
            _collectFees(sender);
            
            // Check if rebalance is needed based on volatility
            if (_shouldRebalance(sender)) {
                _rebalancePosition(sender);
            }
        }

        return (this.afterSwap.selector, 0);
    }

    /// @notice Manually trigger fee collection
    function collectFees() external {
        _collectFees(msg.sender);
    }

    /// @notice Manually trigger position rebalance
    function rebalancePosition() external {
        require(_shouldRebalance(msg.sender), "Rebalance not needed");
        _rebalancePosition(msg.sender);
    }

    /// @notice Update configuration (only owner)
    function updateConfig(Config memory newConfig) external {
        // In production, add access control here
        config = newConfig;
        emit ConfigUpdated(newConfig);
    }

    // Internal functions

    /// @notice Auto-collect accumulated fees
    function _collectFees(address owner) internal {
        Position storage pos = positions[owner];
        if (pos.liquidity == 0) return;

        // In production, interact with PoolManager to collect actual fees
        // For now, track that fees were collected
        uint256 feesCollected = _calculateAccruedFees(owner);
        pos.feesCollected += feesCollected;
        
        emit FeesCollected(owner, feesCollected);
    }

    /// @notice Calculate optimal fee tier based on volatility and volume
    function _calculateOptimalFeeTier(PoolKey calldata) internal view returns (uint24) {
        uint256 currentVolatility = _calculateVolatility();
        
        // Higher volatility = higher fee tier to compensate for IL
        if (currentVolatility > 100) { // High volatility
            return 10000; // 1% fee tier
        } else if (currentVolatility > 50) { // Medium volatility
            return 3000; // 0.3% fee tier
        } else if (currentVolatility > 20) { // Low-medium volatility
            return 500; // 0.05% fee tier
        } else { // Very low volatility
            return 100; // 0.01% fee tier
        }
    }

    /// @notice Check if position should be rebalanced
    function _shouldRebalance(address owner) internal view returns (bool) {
        Position storage pos = positions[owner];
        
        // Don't rebalance if recently rebalanced
        if (block.timestamp - pos.lastRebalance < 1 hours) {
            return false;
        }

        // Check if current price is within range
        // In production, get actual tick from pool
        int24 currentTick = 0; // Placeholder
        
        // Rebalance if close to range boundaries
        int24 tickRange = pos.tickUpper - pos.tickLower;
        int24 threshold = tickRange * int24(uint24(config.rebalanceThreshold)) / 10000;
        
        return currentTick <= pos.tickLower + threshold || currentTick >= pos.tickUpper - threshold;
    }

    /// @notice Rebalance position to optimal range
    function _rebalancePosition(address owner) internal {
        Position storage pos = positions[owner];
        
        // Calculate new optimal range based on volatility
        uint256 volatility = _calculateVolatility();
        (int24 newTickLower, int24 newTickUpper) = _calculateOptimalRange(volatility);
        
        // Check drawdown protection
        require(_checkDrawdownLimit(owner, newTickLower, newTickUpper), "Drawdown limit exceeded");
        
        // Update position
        pos.tickLower = newTickLower;
        pos.tickUpper = newTickUpper;
        pos.lastRebalance = block.timestamp;
        
        emit PositionRebalanced(owner, newTickLower, newTickUpper);
    }

    /// @notice Calculate optimal range based on volatility
    function _calculateOptimalRange(uint256 volatility) internal pure returns (int24 tickLower, int24 tickUpper) {
        // Wider range for higher volatility, tighter for lower
        int24 tickSpacing = 60; // Standard tick spacing for 0.3% fee tier
        
        if (volatility > 100) {
            // Wide range: ~40% price movement
            tickLower = -8000;
            tickUpper = 8000;
        } else if (volatility > 50) {
            // Medium range: ~20% price movement
            tickLower = -4000;
            tickUpper = 4000;
        } else {
            // Tight range: ~10% price movement
            tickLower = -2000;
            tickUpper = 2000;
        }
        
        // Align to tick spacing
        tickLower = (tickLower / tickSpacing) * tickSpacing;
        tickUpper = (tickUpper / tickSpacing) * tickSpacing;
    }

    /// @notice Calculate current volatility from price snapshots
    function _calculateVolatility() internal view returns (uint256) {
        if (priceSnapshots.length < 2) return 50; // Default medium volatility
        
        uint256 sum = 0;
        uint256 count = 0;
        
        for (uint256 i = 1; i < priceSnapshots.length; i++) {
            uint256 priceChange = priceSnapshots[i] > priceSnapshots[i-1]
                ? priceSnapshots[i] - priceSnapshots[i-1]
                : priceSnapshots[i-1] - priceSnapshots[i];
            
            sum += (priceChange * 10000) / priceSnapshots[i-1]; // Percentage change in basis points
            count++;
        }
        
        return count > 0 ? sum / count : 50;
    }

    /// @notice Record price snapshot for volatility tracking
    function _recordPriceSnapshot(uint160 sqrtPriceX96) internal {
        uint256 price = (uint256(sqrtPriceX96) * uint256(sqrtPriceX96)) >> 192;
        
        priceSnapshots.push(price);
        snapshotTimestamps.push(block.timestamp);
        
        // Keep only recent snapshots
        if (priceSnapshots.length > MAX_SNAPSHOTS) {
            // Shift array left
            for (uint256 i = 0; i < priceSnapshots.length - 1; i++) {
                priceSnapshots[i] = priceSnapshots[i + 1];
                snapshotTimestamps[i] = snapshotTimestamps[i + 1];
            }
            priceSnapshots.pop();
            snapshotTimestamps.pop();
        }
    }

    /// @notice Check slippage protection
    function _checkSlippage(IPoolManager.SwapParams calldata params) internal view {
        // In production, calculate expected output and compare with actual
        // For now, just check that sqrtPriceLimitX96 is set
        require(params.sqrtPriceLimitX96 != 0, "Slippage limit not set");
    }

    /// @notice Check if drawdown limit is exceeded
    function _checkDrawdownLimit(address owner, int24 newTickLower, int24 newTickUpper) internal view returns (bool) {
        Position storage pos = positions[owner];
        
        // Calculate potential loss from range change
        int24 oldRange = pos.tickUpper - pos.tickLower;
        int24 newRange = newTickUpper - newTickLower;
        
        // If new range is significantly smaller, check drawdown
        if (newRange < oldRange) {
            uint256 rangeReduction = uint256(uint24(oldRange - newRange)) * 10000 / uint256(uint24(oldRange));
            return rangeReduction <= config.maxDrawdown;
        }
        
        return true;
    }

    /// @notice Calculate accrued fees for a position
    function _calculateAccruedFees(address) internal pure returns (uint256) {
        // In production, calculate based on actual pool fees and position
        // This is a placeholder
        return 0;
    }

    /// @notice Validate that pool is ETH/USDC
    function isValidETHUSDCPool(PoolKey calldata key) internal pure returns (bool) {
        // In production, check actual token addresses
        // For Arbitrum: ETH = 0x82aF49447D8a07e3bd95BD0d56f35241523fBab1
        // USDC = 0xaf88d065e77c8cC2239327C5EDb3A432268e5831
        return key.currency0 != key.currency1;
    }
}
