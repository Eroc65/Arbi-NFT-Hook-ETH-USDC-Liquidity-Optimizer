// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {ArbiNFTHook} from "../src/ArbiNFTHook.sol";
import {VolatilityOracle} from "../src/VolatilityOracle.sol";
import {FeeOptimizer} from "../src/FeeOptimizer.sol";
import {IPoolManager} from "../src/interfaces/IPoolManager.sol";

/// @title Deploy Script for Arbitrum NFT Hook
/// @notice Deploys the complete system on Arbitrum
contract DeployScript is Script {
    // Arbitrum addresses
    address constant POOL_MANAGER = address(0x1); // Update with actual Uniswap v4 PoolManager on Arbitrum
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);

        // Deploy VolatilityOracle
        console2.log("Deploying VolatilityOracle...");
        VolatilityOracle volatilityOracle = new VolatilityOracle();
        console2.log("VolatilityOracle deployed at:", address(volatilityOracle));

        // Deploy FeeOptimizer
        console2.log("Deploying FeeOptimizer...");
        FeeOptimizer feeOptimizer = new FeeOptimizer(address(volatilityOracle));
        console2.log("FeeOptimizer deployed at:", address(feeOptimizer));

        // Configure ArbiNFTHook parameters
        ArbiNFTHook.Config memory config = ArbiNFTHook.Config({
            minFeeTier: 100,           // 0.01%
            maxFeeTier: 10000,         // 1%
            maxGasPrice: 0.1 gwei,     // Arbitrum has very low gas
            maxSlippage: 100,          // 1%
            maxDrawdown: 2000,         // 20%
            volatilityWindow: 24 hours,
            rebalanceThreshold: 500    // 5%
        });

        // Deploy ArbiNFTHook
        console2.log("Deploying ArbiNFTHook...");
        ArbiNFTHook hook = new ArbiNFTHook(IPoolManager(POOL_MANAGER), config);
        console2.log("ArbiNFTHook deployed at:", address(hook));

        vm.stopBroadcast();

        // Log deployment summary
        console2.log("\n=== Deployment Summary ===");
        console2.log("Network: Arbitrum");
        console2.log("VolatilityOracle:", address(volatilityOracle));
        console2.log("FeeOptimizer:", address(feeOptimizer));
        console2.log("ArbiNFTHook:", address(hook));
        console2.log("========================\n");

        // Save deployment addresses
        string memory deploymentInfo = string(abi.encodePacked(
            "VOLATILITY_ORACLE=", vm.toString(address(volatilityOracle)), "\n",
            "FEE_OPTIMIZER=", vm.toString(address(feeOptimizer)), "\n",
            "ARBI_NFT_HOOK=", vm.toString(address(hook)), "\n"
        ));
        
        vm.writeFile("deployments/arbitrum.txt", deploymentInfo);
        console2.log("Deployment addresses saved to deployments/arbitrum.txt");
    }
}
