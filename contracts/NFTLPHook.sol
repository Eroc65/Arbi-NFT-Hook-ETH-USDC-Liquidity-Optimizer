// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title NFTLPHook
 * @notice An NFT LP hook for Arbitrum ETH/USDC that auto-collects fees, optimizes pool/fee-tier selection,
 *         and adjusts ranges based on volatility to maximize net returns with guardrails.
 */
contract NFTLPHook is IERC721Receiver, Ownable, ReentrancyGuard {
    // Uniswap V3 Position Manager on Arbitrum
    address public constant POSITION_MANAGER = 0xC36442b4a4522E871399CD717aBDD847Ab11FE88;
    
    // ETH/USDC pool addresses on Arbitrum for different fee tiers
    address public constant POOL_500 = 0xC6962004f452bE9203591991D15f6b388e09E8D0;  // 0.05%
    address public constant POOL_3000 = 0xC31E54c7a869B9FcBEcc14363CF510d1c41fa443; // 0.30%
    address public constant POOL_10000 = 0x0000000000000000000000000000000000000000; // 1.00% (if exists)
    
    /**
     * @dev Returns the pool address for a given fee tier. Reverts if the pool does not exist.
     * @param feeTier The fee tier in basis points (e.g., 500, 3000, 10000)
     */
    function getPoolAddress(uint24 feeTier) public pure returns (address) {
        if (feeTier == 500) {
            return POOL_500;
        } else if (feeTier == 3000) {
            return POOL_3000;
        } else if (feeTier == 10000) {
            require(POOL_10000 != address(0), "NFTLPHook: 1.00% pool does not exist");
            return POOL_10000;
        } else {
            revert("NFTLPHook: Unsupported fee tier");
        }
    }
    // Token addresses on Arbitrum
    address public constant WETH = 0x82aF49447D8a07e3bd95BD0d56f35241523fBab1;
    address public constant USDC = 0xaf88d065e77c8cC2239327C5EDb3A432268e5831;
    
    // Volatility parameters
    uint256 public constant LOW_VOLATILITY_THRESHOLD = 5; // 5% volatility
    uint256 public constant HIGH_VOLATILITY_THRESHOLD = 20; // 20% volatility
    
    // Range parameters (basis points around current price)
    uint256 public constant TIGHT_RANGE = 200; // 2% on each side during low volatility
    uint256 public constant MEDIUM_RANGE = 500; // 5% on each side during medium volatility
    uint256 public constant WIDE_RANGE = 1000; // 10% on each side during high volatility
    
    // Guardrails
    uint256 public maxGasPrice = 5 gwei; // Max gas price for rebalancing
    uint256 public maxSlippageBps = 100; // 1% max slippage
    uint256 public maxDrawdownBps = 1000; // 10% max drawdown before stopping
    
    // Fee collection parameters
    uint256 public minFeeCollectionThreshold = 0.001 ether; // Min ETH value to trigger collection
    uint256 public lastFeeCollection;
    uint256 public feeCollectionInterval = 1 days;
    
    // Volatility tracking
    uint256 public currentVolatility;
    uint256 public lastVolatilityUpdate;
    uint256 public volatilityUpdateInterval = 1 hours;
    
    // Position tracking
    uint256 public currentTokenId;
    uint24 public currentFeeTier = 3000; // Default to 0.3%
    int24 public currentTickLower;
    int24 public currentTickUpper;
    
    // Performance tracking
    uint256 public totalFeesCollected;
    uint256 public initialLiquidity;
    uint256 public currentLiquidity;
    
    // Events
    event FeesCollected(uint256 amount0, uint256 amount1, uint256 timestamp);
    event PositionRebalanced(uint256 oldTokenId, uint256 newTokenId, int24 tickLower, int24 tickUpper);
    event FeeTierOptimized(uint24 oldFeeTier, uint24 newFeeTier);
    event VolatilityUpdated(uint256 newVolatility, uint256 timestamp);
    event GuardrailsUpdated(uint256 maxGasPrice, uint256 maxSlippageBps, uint256 maxDrawdownBps);
    event EmergencyStop(string reason);
    
    // Modifiers
    modifier checkGasPrice() {
        require(tx.gasprice <= maxGasPrice, "Gas price too high");
        _;
    }
    
    modifier checkDrawdown() {
        if (initialLiquidity > 0) {
            uint256 drawdownBps = ((initialLiquidity - currentLiquidity) * 10000) / initialLiquidity;
            require(drawdownBps <= maxDrawdownBps, "Drawdown limit exceeded");
        }
        _;
    }
    
    constructor() Ownable(msg.sender) {
        lastFeeCollection = block.timestamp;
        lastVolatilityUpdate = block.timestamp;
    }
    
    /**
     * @notice Auto-collects fees from the current position
     * @dev Called automatically or manually when threshold is met
     */
    function collectFees() external nonReentrant checkGasPrice returns (uint256 amount0, uint256 amount1) {
        require(currentTokenId > 0, "No active position");
        require(
            block.timestamp >= lastFeeCollection + feeCollectionInterval ||
            _estimateFeeValue() >= minFeeCollectionThreshold,
            "Collection threshold not met"
        );
        
        // Collect fees from Uniswap V3 Position Manager
        (amount0, amount1) = _collectFeesFromPosition(currentTokenId);
        
        totalFeesCollected += amount0 + amount1;
        lastFeeCollection = block.timestamp;
        
        emit FeesCollected(amount0, amount1, block.timestamp);
    }
    
    /**
     * @notice Optimizes the fee tier based on current market conditions
     * @return optimalFeeTier The optimal fee tier (500, 3000, or 10000)
     */
    function optimizeFeeTier() public view returns (uint24 optimalFeeTier) {
        // Low volatility -> use lower fee tier (500) for competitive pricing
        if (currentVolatility < LOW_VOLATILITY_THRESHOLD) {
            return 500;
        }
        // High volatility -> use higher fee tier (10000) for better compensation
        else if (currentVolatility > HIGH_VOLATILITY_THRESHOLD) {
            return 10000;
        }
        // Medium volatility -> use medium fee tier (3000)
        else {
            return 3000;
        }
    }
    
    /**
     * @notice Updates volatility estimate based on recent price movements
     * @param newVolatility The new volatility estimate (in percentage points)
     */
    function updateVolatility(uint256 newVolatility) external onlyOwner {
        require(
            block.timestamp >= lastVolatilityUpdate + volatilityUpdateInterval,
            "Update too frequent"
        );
        
        currentVolatility = newVolatility;
        lastVolatilityUpdate = block.timestamp;
        
        emit VolatilityUpdated(newVolatility, block.timestamp);
    }
    
    /**
     * @notice Calculates optimal price range based on current volatility
     * @return rangeBps Range width in basis points
     */
    function calculateOptimalRange() public view returns (uint256 rangeBps) {
        if (currentVolatility < LOW_VOLATILITY_THRESHOLD) {
            return TIGHT_RANGE;
        } else if (currentVolatility > HIGH_VOLATILITY_THRESHOLD) {
            return WIDE_RANGE;
        } else {
            return MEDIUM_RANGE;
        }
    }
    
    /**
     * @notice Rebalances position to optimal range and fee tier
     * @param tickLower New lower tick
     * @param tickUpper New upper tick
     */
    function rebalancePosition(
        int24 tickLower,
        int24 tickUpper
    ) external onlyOwner nonReentrant checkGasPrice checkDrawdown {
        require(currentTokenId > 0, "No active position");
        
        // 1. Collect any pending fees
        (uint256 fees0, uint256 fees1) = _collectFeesFromPosition(currentTokenId);
        
        // 2. Remove liquidity from old position
        (uint256 amount0, uint256 amount1) = _removeLiquidity(currentTokenId);
        
        // 3. Check if fee tier should be updated
        uint24 optimalFeeTier = optimizeFeeTier();
        if (optimalFeeTier != currentFeeTier) {
            emit FeeTierOptimized(currentFeeTier, optimalFeeTier);
            currentFeeTier = optimalFeeTier;
        }
        
        // 4. Create new position with optimal parameters
        uint256 newTokenId = _createNewPosition(
            tickLower,
            tickUpper,
            amount0 + fees0,
            amount1 + fees1
        );
        
        // 5. Update state
        uint256 oldTokenId = currentTokenId;
        currentTokenId = newTokenId;
        currentTickLower = tickLower;
        currentTickUpper = tickUpper;
        
        emit PositionRebalanced(oldTokenId, newTokenId, tickLower, tickUpper);
    }
    
    /**
     * @notice Updates guardrail parameters
     */
    function updateGuardrails(
        uint256 _maxGasPrice,
        uint256 _maxSlippageBps,
        uint256 _maxDrawdownBps
    ) external onlyOwner {
        require(_maxSlippageBps <= 1000, "Slippage too high"); // Max 10%
        require(_maxDrawdownBps <= 5000, "Drawdown too high"); // Max 50%
        
        maxGasPrice = _maxGasPrice;
        maxSlippageBps = _maxSlippageBps;
        maxDrawdownBps = _maxDrawdownBps;
        
        emit GuardrailsUpdated(_maxGasPrice, _maxSlippageBps, _maxDrawdownBps);
    }
    
    /**
     * @notice Emergency stop function
     */
    function emergencyStop(string calldata reason) external onlyOwner {
        if (currentTokenId > 0) {
            // Collect fees and remove all liquidity
            _collectFeesFromPosition(currentTokenId);
            _removeLiquidity(currentTokenId);
            currentTokenId = 0;
        }
        
        emit EmergencyStop(reason);
    }
    
    // Internal helper functions
    
    function _collectFeesFromPosition(uint256 tokenId) internal returns (uint256 amount0, uint256 amount1) {
        // In a real implementation, this would call:
        // INonfungiblePositionManager(POSITION_MANAGER).collect(...)
        // For now, return dummy values
        return (0, 0);
    }
    
    function _removeLiquidity(uint256 tokenId) internal returns (uint256 amount0, uint256 amount1) {
        // In a real implementation, this would call:
        // INonfungiblePositionManager(POSITION_MANAGER).decreaseLiquidity(...)
        // then collect the tokens
        return (0, 0);
    }
    
    function _createNewPosition(
        int24 tickLower,
        int24 tickUpper,
        uint256 amount0,
        uint256 amount1
    ) internal returns (uint256 tokenId) {
        // In a real implementation, this would call:
        // INonfungiblePositionManager(POSITION_MANAGER).mint(...)
        // For now, return dummy value
        return 1;
    }
    
    function _estimateFeeValue() internal view returns (uint256) {
        // Estimate current uncollected fee value
        // In real implementation, would query position and calculate fee value
        return 0;
    }
    
    // Required for receiving NFTs
    function onERC721Received(
        address operator,
        address from,
        uint256 tokenId,
        bytes calldata data
    ) external override returns (bytes4) {
        return this.onERC721Received.selector;
    }
    
    // View functions for monitoring
    
    function getCurrentPosition() external view returns (
        uint256 tokenId,
        uint24 feeTier,
        int24 tickLower,
        int24 tickUpper,
        uint256 liquidity
    ) {
        return (currentTokenId, currentFeeTier, currentTickLower, currentTickUpper, currentLiquidity);
    }
    
    function getPerformanceMetrics() external view returns (
        uint256 feesCollected,
        uint256 initialValue,
        uint256 currentValue,
        uint256 drawdownBps
    ) {
        uint256 drawdown = 0;
        if (initialLiquidity > 0 && currentLiquidity < initialLiquidity) {
            drawdown = ((initialLiquidity - currentLiquidity) * 10000) / initialLiquidity;
        }
        
        return (totalFeesCollected, initialLiquidity, currentLiquidity, drawdown);
    }
    
    function getGuardrails() external view returns (
        uint256 _maxGasPrice,
        uint256 _maxSlippageBps,
        uint256 _maxDrawdownBps
    ) {
        return (maxGasPrice, maxSlippageBps, maxDrawdownBps);
    }
}
