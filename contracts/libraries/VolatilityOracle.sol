// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title VolatilityOracle
 * @notice Library for calculating volatility from price observations
 */
library VolatilityOracle {
    /**
     * @notice Calculates volatility from price standard deviation
     * @param prices Array of recent price observations
     * @return volatility Volatility in percentage points (e.g., 15 = 15%)
     */
    function calculateVolatility(uint256[] memory prices) internal pure returns (uint256 volatility) {
        require(prices.length >= 2, "Insufficient data");
        
        // Calculate mean
        uint256 sum = 0;
        for (uint256 i = 0; i < prices.length; i++) {
            sum += prices[i];
        }
        uint256 mean = sum / prices.length;
        
        // Calculate variance
        uint256 varianceSum = 0;
        for (uint256 i = 0; i < prices.length; i++) {
            uint256 diff = prices[i] > mean ? prices[i] - mean : mean - prices[i];
            varianceSum += (diff * diff) / 1e18; // Scale down to prevent overflow
        }
        uint256 variance = varianceSum / prices.length;
        
        // Standard deviation (simplified sqrt approximation)
        uint256 stdDev = sqrt(variance);
        
        // Convert to percentage volatility
        volatility = (stdDev * 100) / mean;
        
        return volatility;
    }
    
    /**
     * @notice Square root function using Babylonian method
     */
    function sqrt(uint256 x) internal pure returns (uint256 y) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
    }
    
    /**
     * @notice Estimates volatility from price change percentage
     * @param oldPrice Previous price
     * @param newPrice Current price
     * @return volatility Estimated volatility
     */
    function estimateVolatilityFromPriceChange(
        uint256 oldPrice,
        uint256 newPrice
    ) internal pure returns (uint256 volatility) {
        require(oldPrice > 0, "Invalid old price");
        
        uint256 priceChange;
        if (newPrice > oldPrice) {
            priceChange = ((newPrice - oldPrice) * 100) / oldPrice;
        } else {
            priceChange = ((oldPrice - newPrice) * 100) / oldPrice;
        }
        
        // Simple volatility estimate (in practice, would use more sophisticated models)
        volatility = priceChange * 2; // Multiply by factor for annualized estimate
        
        return volatility;
    }
}
