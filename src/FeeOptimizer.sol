// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {VolatilityOracle} from "./VolatilityOracle.sol";

/// @title FeeOptimizer
/// @notice Determines optimal fee tier based on market conditions
/// @dev Considers volatility, volume, and historical performance
contract FeeOptimizer {
    VolatilityOracle public immutable volatilityOracle;

    struct FeeTierStats {
        uint256 totalVolume;
        uint256 totalFees;
        uint256 utilizationRate; // Percentage of time in range (basis points)
        uint256 lastUpdate;
    }

    // Fee tiers: 100 (0.01%), 500 (0.05%), 3000 (0.3%), 10000 (1%)
    uint24[] public feeTiers = [100, 500, 3000, 10000];
    mapping(uint24 => FeeTierStats) public feeTierStats;

    event FeeTierStatsUpdated(uint24 indexed feeTier, uint256 volume, uint256 fees);
    event OptimalFeeTierSelected(uint24 feeTier, uint256 volatility, uint256 score);

    constructor(address _volatilityOracle) {
        volatilityOracle = VolatilityOracle(_volatilityOracle);
    }

    /// @notice Update statistics for a fee tier
    /// @param feeTier The fee tier to update
    /// @param volume Trading volume
    /// @param fees Fees collected
    /// @param utilizationRate How often position was in range (basis points)
    function updateFeeTierStats(
        uint24 feeTier,
        uint256 volume,
        uint256 fees,
        uint256 utilizationRate
    ) external {
        FeeTierStats storage stats = feeTierStats[feeTier];
        stats.totalVolume += volume;
        stats.totalFees += fees;
        stats.utilizationRate = (stats.utilizationRate + utilizationRate) / 2; // Moving average
        stats.lastUpdate = block.timestamp;

        emit FeeTierStatsUpdated(feeTier, volume, fees);
    }

    /// @notice Calculate optimal fee tier based on current conditions
    /// @return optimalFeeTier The recommended fee tier
    /// @return expectedAPR Expected APR estimate (basis points)
    function calculateOptimalFeeTier() 
        external 
        view 
        returns (uint24 optimalFeeTier, uint256 expectedAPR) 
    {
        uint256 volatility = volatilityOracle.getCurrentVolatility();
        
        uint24 bestTier = feeTiers[0];
        uint256 bestScore = 0;

        for (uint256 i = 0; i < feeTiers.length; i++) {
            uint24 tier = feeTiers[i];
            uint256 score = _calculateFeeTierScore(tier, volatility);
            
            if (score > bestScore) {
                bestScore = score;
                bestTier = tier;
            }
        }

        optimalFeeTier = bestTier;
        expectedAPR = _estimateAPR(bestTier, volatility);
        
        return (optimalFeeTier, expectedAPR);
    }

    /// @notice Calculate score for a fee tier
    /// @dev Higher score = better tier for current conditions
    function _calculateFeeTierScore(uint24 feeTier, uint256 volatility) 
        internal 
        view 
        returns (uint256 score) 
    {
        FeeTierStats storage stats = feeTierStats[feeTier];
        
        // Base score from fee tier
        uint256 feeScore = uint256(feeTier);
        
        // Adjust for volatility match
        uint256 volatilityScore;
        if (volatility > 100) { // High volatility
            volatilityScore = feeTier >= 3000 ? 10000 : 5000;
        } else if (volatility > 50) { // Medium volatility
            volatilityScore = feeTier >= 500 && feeTier <= 3000 ? 10000 : 5000;
        } else { // Low volatility
            volatilityScore = feeTier <= 500 ? 10000 : 5000;
        }
        
        // Factor in historical performance
        uint256 utilizationScore = stats.utilizationRate;
        
        // Weighted score calculation
        score = (feeScore * 30 + volatilityScore * 40 + utilizationScore * 30) / 100;
        
        return score;
    }

    /// @notice Estimate APR for a fee tier
    function _estimateAPR(uint24 feeTier, uint256 volatility) 
        internal 
        view 
        returns (uint256 apr) 
    {
        FeeTierStats storage stats = feeTierStats[feeTier];
        
        // Base APR from fee tier and utilization
        uint256 baseAPR = (uint256(feeTier) * stats.utilizationRate) / 100;
        
        // Adjust for volatility (higher vol = more volume = higher APR, but more IL)
        uint256 volAdjustment = (volatility * 50) / 100; // 50% weight to volatility
        
        apr = baseAPR + volAdjustment;
        
        // Cap at reasonable maximum
        if (apr > 50000) apr = 50000; // Max 500% APR
        
        return apr;
    }

    /// @notice Get statistics for a fee tier
    function getFeeTierStats(uint24 feeTier) 
        external 
        view 
        returns (
            uint256 totalVolume,
            uint256 totalFees,
            uint256 utilizationRate,
            uint256 lastUpdate
        ) 
    {
        FeeTierStats storage stats = feeTierStats[feeTier];
        return (stats.totalVolume, stats.totalFees, stats.utilizationRate, stats.lastUpdate);
    }

    /// @notice Get all supported fee tiers
    function getSupportedFeeTiers() external view returns (uint24[] memory) {
        return feeTiers;
    }
}
