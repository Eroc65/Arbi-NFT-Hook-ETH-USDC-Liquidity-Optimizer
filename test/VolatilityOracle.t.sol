// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VolatilityOracle} from "../src/VolatilityOracle.sol";

contract VolatilityOracleTest is Test {
    VolatilityOracle oracle;

    function setUp() public {
        oracle = new VolatilityOracle();
    }

    function testInitialization() public view {
        assertEq(oracle.getObservationCount(), 1);
        assertEq(oracle.lastObservationTime(), block.timestamp);
    }

    function testObservation() public {
        // Skip forward past observation interval
        vm.warp(block.timestamp + 15 minutes);
        
        uint256 price = 2000e18; // $2000 per ETH
        oracle.observe(price);

        assertEq(oracle.getObservationCount(), 2);
    }

    function testObservationTooSoon() public {
        uint256 price = 2000e18;
        
        vm.expectRevert("Too soon");
        oracle.observe(price);
    }

    function testMultipleObservations() public {
        uint256[] memory prices = new uint256[](5);
        prices[0] = 2000e18;
        prices[1] = 2050e18;
        prices[2] = 2025e18;
        prices[3] = 2075e18;
        prices[4] = 2100e18;

        for (uint256 i = 0; i < prices.length; i++) {
            vm.warp(block.timestamp + 15 minutes);
            oracle.observe(prices[i]);
        }

        assertEq(oracle.getObservationCount(), 6); // 1 initial + 5 observations
    }

    function testGetRealizedVolatility() public {
        // Record several price observations
        uint256[] memory prices = new uint256[](4);
        prices[0] = 2000e18;
        prices[1] = 2100e18;
        prices[2] = 1950e18;
        prices[3] = 2050e18;

        for (uint256 i = 0; i < prices.length; i++) {
            vm.warp(block.timestamp + 15 minutes);
            oracle.observe(prices[i]);
        }

        uint256 volatility = oracle.getRealizedVolatility(1 hours);
        assertTrue(volatility > 0, "Volatility should be greater than 0");
    }

    function testGetCurrentVolatility() public {
        vm.warp(block.timestamp + 15 minutes);
        oracle.observe(2000e18);
        
        vm.warp(block.timestamp + 15 minutes);
        oracle.observe(2100e18);

        uint256 volatility = oracle.getCurrentVolatility();
        assertTrue(volatility > 0, "Current volatility should be greater than 0");
    }

    function testObservationCardinality() public {
        // Try to add more than max observations
        for (uint256 i = 0; i < 100; i++) {
            vm.warp(block.timestamp + 15 minutes);
            oracle.observe(2000e18 + i * 1e18);
        }

        // Should not exceed max cardinality
        assertLe(oracle.getObservationCount(), oracle.OBSERVATION_CARDINALITY());
    }
}
