// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title VolatilityOracle
/// @notice Tracks and calculates price volatility for ETH/USDC
/// @dev Uses historical price data to compute realized volatility
contract VolatilityOracle {
    struct PriceObservation {
        uint256 timestamp;
        uint256 price;
        uint256 cumulativeVolatility;
    }

    uint256 public constant OBSERVATION_CARDINALITY = 96; // 24 hours of 15-min intervals
    uint256 public constant OBSERVATION_INTERVAL = 15 minutes;
    
    PriceObservation[] public observations;
    uint256 public lastObservationTime;

    event PriceObservationRecorded(uint256 timestamp, uint256 price, uint256 volatility);

    constructor() {
        observations.push(PriceObservation({
            timestamp: block.timestamp,
            price: 0,
            cumulativeVolatility: 0
        }));
        lastObservationTime = block.timestamp;
    }

    /// @notice Record a new price observation
    /// @param price Current ETH/USDC price (scaled by 1e18)
    function observe(uint256 price) external {
        require(block.timestamp >= lastObservationTime + OBSERVATION_INTERVAL, "Too soon");
        
        uint256 volatility = _calculateInstantVolatility(price);
        uint256 cumulativeVolatility = observations[observations.length - 1].cumulativeVolatility + volatility;
        
        observations.push(PriceObservation({
            timestamp: block.timestamp,
            price: price,
            cumulativeVolatility: cumulativeVolatility
        }));
        
        // Keep only recent observations
        if (observations.length > OBSERVATION_CARDINALITY) {
            _removeOldestObservation();
        }
        
        lastObservationTime = block.timestamp;
        emit PriceObservationRecorded(block.timestamp, price, volatility);
    }

    /// @notice Get realized volatility over a time window
    /// @param windowSeconds Time window in seconds
    /// @return volatility Annualized volatility (basis points)
    function getRealizedVolatility(uint256 windowSeconds) external view returns (uint256 volatility) {
        if (observations.length < 2) return 5000; // Default 50% volatility
        
        uint256 endTime = block.timestamp;
        uint256 startTime = endTime - windowSeconds;
        
        (uint256 startIndex, uint256 endIndex) = _getObservationIndices(startTime, endTime);
        
        if (endIndex <= startIndex) return 5000;
        
        uint256 cumulativeVolDiff = observations[endIndex].cumulativeVolatility - observations[startIndex].cumulativeVolatility;
        uint256 periods = endIndex - startIndex;
        
        // Annualize the volatility
        volatility = (cumulativeVolDiff * 365 days) / (periods * windowSeconds);
        
        return volatility;
    }

    /// @notice Get current short-term volatility (1 hour)
    function getCurrentVolatility() external view returns (uint256) {
        return this.getRealizedVolatility(1 hours);
    }

    /// @notice Calculate instant volatility from price change
    function _calculateInstantVolatility(uint256 newPrice) internal view returns (uint256) {
        if (observations.length == 0) return 0;
        
        uint256 lastPrice = observations[observations.length - 1].price;
        if (lastPrice == 0) return 0;
        
        uint256 priceChange = newPrice > lastPrice ? newPrice - lastPrice : lastPrice - newPrice;
        return (priceChange * 10000) / lastPrice; // Return as basis points
    }

    /// @notice Get observation indices for time range
    function _getObservationIndices(uint256 startTime, uint256 endTime) 
        internal 
        view 
        returns (uint256 startIndex, uint256 endIndex) 
    {
        startIndex = 0;
        endIndex = observations.length - 1;
        
        // Binary search for start index
        uint256 left = 0;
        uint256 right = observations.length - 1;
        while (left < right) {
            uint256 mid = (left + right) / 2;
            if (observations[mid].timestamp < startTime) {
                left = mid + 1;
            } else {
                right = mid;
            }
        }
        startIndex = left;
        
        // Binary search for end index
        left = startIndex;
        right = observations.length - 1;
        while (left < right) {
            uint256 mid = (left + right + 1) / 2;
            if (observations[mid].timestamp <= endTime) {
                left = mid;
            } else {
                right = mid - 1;
            }
        }
        endIndex = left;
    }

    /// @notice Remove oldest observation to maintain cardinality
    function _removeOldestObservation() internal {
        for (uint256 i = 0; i < observations.length - 1; i++) {
            observations[i] = observations[i + 1];
        }
        observations.pop();
    }

    /// @notice Get total number of observations
    function getObservationCount() external view returns (uint256) {
        return observations.length;
    }
}
