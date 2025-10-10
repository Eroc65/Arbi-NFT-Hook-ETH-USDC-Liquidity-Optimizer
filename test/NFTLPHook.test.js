const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("NFTLPHook", function () {
  let nftLPHook;
  let owner;
  let addr1;

  beforeEach(async function () {
    [owner, addr1] = await ethers.getSigners();
    
    const NFTLPHook = await ethers.getContractFactory("NFTLPHook");
    nftLPHook = await NFTLPHook.deploy();
    await nftLPHook.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      expect(await nftLPHook.owner()).to.equal(owner.address);
    });

    it("Should initialize with correct default values", async function () {
      const guardrails = await nftLPHook.getGuardrails();
      expect(guardrails._maxGasPrice).to.equal(ethers.parseUnits("5", "gwei"));
      expect(guardrails._maxSlippageBps).to.equal(100);
      expect(guardrails._maxDrawdownBps).to.equal(1000);
    });
  });

  describe("Volatility Management", function () {
    it("Should update volatility correctly", async function () {
      await nftLPHook.updateVolatility(10);
      expect(await nftLPHook.currentVolatility()).to.equal(10);
    });

    it("Should calculate optimal range based on volatility", async function () {
      // Test low volatility
      await nftLPHook.updateVolatility(3);
      expect(await nftLPHook.calculateOptimalRange()).to.equal(200); // TIGHT_RANGE

      // Wait for update interval
      await ethers.provider.send("evm_increaseTime", [3600]);
      await ethers.provider.send("evm_mine");

      // Test high volatility
      await nftLPHook.updateVolatility(25);
      expect(await nftLPHook.calculateOptimalRange()).to.equal(1000); // WIDE_RANGE
    });

    it("Should not allow too frequent volatility updates", async function () {
      await nftLPHook.updateVolatility(10);
      
      await expect(
        nftLPHook.updateVolatility(15)
      ).to.be.revertedWith("Update too frequent");
    });
  });

  describe("Fee Tier Optimization", function () {
    it("Should select optimal fee tier based on volatility", async function () {
      // Low volatility -> 500 (0.05%)
      await nftLPHook.updateVolatility(3);
      expect(await nftLPHook.optimizeFeeTier()).to.equal(500);

      await ethers.provider.send("evm_increaseTime", [3600]);
      await ethers.provider.send("evm_mine");

      // High volatility -> 10000 (1%)
      await nftLPHook.updateVolatility(25);
      expect(await nftLPHook.optimizeFeeTier()).to.equal(10000);

      await ethers.provider.send("evm_increaseTime", [3600]);
      await ethers.provider.send("evm_mine");

      // Medium volatility -> 3000 (0.3%)
      await nftLPHook.updateVolatility(10);
      expect(await nftLPHook.optimizeFeeTier()).to.equal(3000);
    });
  });

  describe("Guardrails", function () {
    it("Should update guardrails correctly", async function () {
      const newMaxGasPrice = ethers.parseUnits("10", "gwei");
      const newMaxSlippageBps = 200;
      const newMaxDrawdownBps = 1500;

      await nftLPHook.updateGuardrails(
        newMaxGasPrice,
        newMaxSlippageBps,
        newMaxDrawdownBps
      );

      const guardrails = await nftLPHook.getGuardrails();
      expect(guardrails._maxGasPrice).to.equal(newMaxGasPrice);
      expect(guardrails._maxSlippageBps).to.equal(newMaxSlippageBps);
      expect(guardrails._maxDrawdownBps).to.equal(newMaxDrawdownBps);
    });

    it("Should reject excessive slippage", async function () {
      await expect(
        nftLPHook.updateGuardrails(
          ethers.parseUnits("5", "gwei"),
          1100, // 11% > 10% max
          1000
        )
      ).to.be.revertedWith("Slippage too high");
    });

    it("Should reject excessive drawdown", async function () {
      await expect(
        nftLPHook.updateGuardrails(
          ethers.parseUnits("5", "gwei"),
          100,
          5100 // 51% > 50% max
        )
      ).to.be.revertedWith("Drawdown too high");
    });

    it("Should only allow owner to update guardrails", async function () {
      await expect(
        nftLPHook.connect(addr1).updateGuardrails(
          ethers.parseUnits("5", "gwei"),
          100,
          1000
        )
      ).to.be.reverted;
    });
  });

  describe("Position Management", function () {
    it("Should return current position info", async function () {
      const position = await nftLPHook.getCurrentPosition();
      expect(position.tokenId).to.equal(0); // No position initially
      expect(position.feeTier).to.equal(3000); // Default fee tier
    });

    it("Should return performance metrics", async function () {
      const metrics = await nftLPHook.getPerformanceMetrics();
      expect(metrics.feesCollected).to.equal(0);
      expect(metrics.initialValue).to.equal(0);
      expect(metrics.currentValue).to.equal(0);
      expect(metrics.drawdownBps).to.equal(0);
    });
  });

  describe("Emergency Stop", function () {
    it("Should allow owner to trigger emergency stop", async function () {
      await expect(
        nftLPHook.emergencyStop("Test emergency")
      ).to.emit(nftLPHook, "EmergencyStop")
        .withArgs("Test emergency");
    });

    it("Should only allow owner to trigger emergency stop", async function () {
      await expect(
        nftLPHook.connect(addr1).emergencyStop("Test")
      ).to.be.reverted;
    });
  });

  describe("ERC721 Receiver", function () {
    it("Should implement ERC721 receiver interface", async function () {
      const selector = await nftLPHook.onERC721Received(
        owner.address,
        owner.address,
        1,
        "0x"
      );
      
      // Check it returns the correct selector
      const expectedSelector = ethers.id("onERC721Received(address,address,uint256,bytes)").slice(0, 10);
      expect(selector).to.equal(expectedSelector);
    });
  });
});
