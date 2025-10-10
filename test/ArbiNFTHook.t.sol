// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ArbiNFTHook} from "../src/ArbiNFTHook.sol";
import {IPoolManager} from "../src/interfaces/IPoolManager.sol";
import {PoolKey} from "../src/types/PoolKey.sol";
import {Currency} from "../src/types/Currency.sol";
import {IHooks} from "../src/interfaces/IHooks.sol";

contract ArbiNFTHookTest is Test {
    ArbiNFTHook hook;
    IPoolManager poolManager;

    address constant ETH_ADDRESS = 0x82aF49447D8a07e3bd95BD0d56f35241523fBab1;
    address constant USDC_ADDRESS = 0xaf88d065e77c8cC2239327C5EDb3A432268e5831;

    function setUp() public {
        // Mock pool manager
        poolManager = IPoolManager(address(0x1));
        
        // Create hook config
        ArbiNFTHook.Config memory config = ArbiNFTHook.Config({
            minFeeTier: 100,
            maxFeeTier: 10000,
            maxGasPrice: 100 gwei,
            maxSlippage: 100, // 1%
            maxDrawdown: 2000, // 20%
            volatilityWindow: 24 hours,
            rebalanceThreshold: 500 // 5%
        });

        // Deploy hook
        vm.etch(address(poolManager), "0x00"); // Mock the pool manager
        hook = new ArbiNFTHook(poolManager, config);
    }

    function testConfigInitialization() public view {
        (
            uint24 minFeeTier,
            uint24 maxFeeTier,
            uint256 maxGasPrice,
            uint256 maxSlippage,
            uint256 maxDrawdown,
            uint256 volatilityWindow,
            uint256 rebalanceThreshold
        ) = hook.config();

        assertEq(minFeeTier, 100);
        assertEq(maxFeeTier, 10000);
        assertEq(maxGasPrice, 100 gwei);
        assertEq(maxSlippage, 100);
        assertEq(maxDrawdown, 2000);
        assertEq(volatilityWindow, 24 hours);
        assertEq(rebalanceThreshold, 500);
    }

    function testHookPermissions() public view {
        ArbiNFTHook.Permissions memory perms = hook.getHookPermissions();
        
        assertTrue(perms.beforeInitialize);
        assertTrue(perms.afterInitialize);
        assertTrue(perms.beforeAddLiquidity);
        assertTrue(perms.afterAddLiquidity);
        assertTrue(perms.beforeRemoveLiquidity);
        assertTrue(perms.afterRemoveLiquidity);
        assertTrue(perms.beforeSwap);
        assertTrue(perms.afterSwap);
    }

    function testValidPoolKey() public view {
        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(ETH_ADDRESS),
            currency1: Currency.wrap(USDC_ADDRESS),
            fee: 3000,
            tickSpacing: 60,
            hooks: IHooks(address(hook))
        });

        assertTrue(hook.isValidETHUSDCPool(key));
    }

    function testUpdateConfig() public {
        ArbiNFTHook.Config memory newConfig = ArbiNFTHook.Config({
            minFeeTier: 500,
            maxFeeTier: 5000,
            maxGasPrice: 50 gwei,
            maxSlippage: 50,
            maxDrawdown: 1000,
            volatilityWindow: 12 hours,
            rebalanceThreshold: 300
        });

        hook.updateConfig(newConfig);

        (
            uint24 minFeeTier,
            uint24 maxFeeTier,
            uint256 maxGasPrice,
            uint256 maxSlippage,
            uint256 maxDrawdown,
            uint256 volatilityWindow,
            uint256 rebalanceThreshold
        ) = hook.config();

        assertEq(minFeeTier, 500);
        assertEq(maxFeeTier, 5000);
        assertEq(maxGasPrice, 50 gwei);
        assertEq(maxSlippage, 50);
        assertEq(maxDrawdown, 1000);
        assertEq(volatilityWindow, 12 hours);
        assertEq(rebalanceThreshold, 300);
    }

    function testPositionTracking() public {
        address user = address(0x123);
        
        (
            uint128 liquidity,
            int24 tickLower,
            int24 tickUpper,
            uint256 feesCollected,
            uint256 lastRebalance,
            uint24 currentFeeTier
        ) = hook.positions(user);

        assertEq(liquidity, 0);
        assertEq(tickLower, 0);
        assertEq(tickUpper, 0);
        assertEq(feesCollected, 0);
        assertEq(lastRebalance, 0);
        assertEq(currentFeeTier, 0);
    }

    function testFeeTierVolumeTracking() public view {
        uint256 volume = hook.feeTierVolumes(3000);
        assertEq(volume, 0);
    }
}
