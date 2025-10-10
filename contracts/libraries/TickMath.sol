// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title TickMath
 * @notice Helper library for tick calculations in Uniswap V3
 */
library TickMath {
    int24 internal constant MIN_TICK = -887272;
    int24 internal constant MAX_TICK = 887272;
    
    /**
     * @notice Calculates tick from basis points range
     * @param currentTick Current pool tick
     * @param rangeBps Range in basis points
     * @param isUpper Whether calculating upper tick
     * @return tick The calculated tick
     */
    function calculateTickFromRange(
        int24 currentTick,
        uint256 rangeBps,
        bool isUpper
    ) internal pure returns (int24 tick) {
        // Each 1% is approximately 100 ticks (simplified)
        int24 tickOffset = int24(uint24(rangeBps * 10));
        
        if (isUpper) {
            tick = currentTick + tickOffset;
            if (tick > MAX_TICK) tick = MAX_TICK;
        } else {
            tick = currentTick - tickOffset;
            if (tick < MIN_TICK) tick = MIN_TICK;
        }
        
        return tick;
    }
    
    /**
     * @notice Rounds tick to nearest valid tick for given tick spacing
     * @param tick The tick to round
     * @param tickSpacing The tick spacing (e.g., 10, 60, 200)
     * @return roundedTick The rounded tick
     */
    function roundToTickSpacing(int24 tick, int24 tickSpacing) internal pure returns (int24 roundedTick) {
        int24 remainder = tick % tickSpacing;
        
        if (remainder == 0) {
            return tick;
        }
        
        if (remainder < 0) {
            return tick - remainder - tickSpacing;
        } else {
            return tick - remainder;
        }
    }
}
