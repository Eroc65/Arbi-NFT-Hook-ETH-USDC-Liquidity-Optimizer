// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {FeeOptimizer} from "../src/FeeOptimizer.sol";
import {VolatilityOracle} from "../src/VolatilityOracle.sol";

contract FeeOptimizerTest is Test {
    FeeOptimizer optimizer;
    VolatilityOracle oracle;

    function setUp() public {
        oracle = new VolatilityOracle();
        optimizer = new FeeOptimizer(address(oracle));
    }

    function testInitialization() public view {
        uint24[] memory tiers = optimizer.getSupportedFeeTiers();
        assertEq(tiers.length, 4);
        assertEq(tiers[0], 100);
        assertEq(tiers[1], 500);
        assertEq(tiers[2], 3000);
        assertEq(tiers[3], 10000);
    }

    function testUpdateFeeTierStats() public {
        uint24 feeTier = 3000;
        uint256 volume = 1000000e18;
        uint256 fees = 3000e18;
        uint256 utilizationRate = 8500; // 85%

        optimizer.updateFeeTierStats(feeTier, volume, fees, utilizationRate);

        (
            uint256 totalVolume,
            uint256 totalFees,
            uint256 utilRate,
            uint256 lastUpdate
        ) = optimizer.getFeeTierStats(feeTier);

        assertEq(totalVolume, volume);
        assertEq(totalFees, fees);
        assertEq(utilRate, utilizationRate);
        assertEq(lastUpdate, block.timestamp);
    }

    function testCalculateOptimalFeeTier() public {
        // Set up some price observations for volatility
        vm.warp(block.timestamp + 15 minutes);
        oracle.observe(2000e18);

        // Calculate optimal tier
        (uint24 optimalTier, uint256 expectedAPR) = optimizer.calculateOptimalFeeTier();

        assertTrue(optimalTier >= 100 && optimalTier <= 10000, "Fee tier should be valid");
        assertTrue(expectedAPR >= 0, "Expected APR should be non-negative");
    }

    function testMultipleFeeTierUpdates() public {
        // Update stats for multiple fee tiers
        optimizer.updateFeeTierStats(100, 500000e18, 50e18, 9000);
        optimizer.updateFeeTierStats(500, 750000e18, 375e18, 8500);
        optimizer.updateFeeTierStats(3000, 1000000e18, 3000e18, 7500);
        optimizer.updateFeeTierStats(10000, 500000e18, 5000e18, 6000);

        // Verify all were recorded
        (uint256 vol1,,,) = optimizer.getFeeTierStats(100);
        (uint256 vol2,,,) = optimizer.getFeeTierStats(500);
        (uint256 vol3,,,) = optimizer.getFeeTierStats(3000);
        (uint256 vol4,,,) = optimizer.getFeeTierStats(10000);

        assertEq(vol1, 500000e18);
        assertEq(vol2, 750000e18);
        assertEq(vol3, 1000000e18);
        assertEq(vol4, 500000e18);
    }

    function testFeeTierStatsAccumulation() public {
        uint24 feeTier = 3000;

        // Update multiple times
        optimizer.updateFeeTierStats(feeTier, 1000e18, 3e18, 8000);
        optimizer.updateFeeTierStats(feeTier, 2000e18, 6e18, 8500);
        optimizer.updateFeeTierStats(feeTier, 3000e18, 9e18, 9000);

        (uint256 totalVolume, uint256 totalFees,,) = optimizer.getFeeTierStats(feeTier);

        // Volume and fees should accumulate
        assertEq(totalVolume, 6000e18);
        assertEq(totalFees, 18e18);
    }
}
