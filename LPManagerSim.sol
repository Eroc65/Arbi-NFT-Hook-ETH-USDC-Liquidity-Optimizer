// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ScoreLib} from "../Strategy/ScoreLib.sol";

contract LPManagerSim {
    using ScoreLib for ScoreLib.Tier[];

    enum Action { None, CollectFees, RebalanceRange, MigrateTier }

    struct SimResult {
        Action action;
        uint24 targetFeeTier;  // 100, 500, 3000, 10000
        int24  lowerTick;
        int24  upperTick;
        uint256 expectedNetBps;
        uint256 gasWei;
        bool    shouldExecute;
    }

    uint256 public constant MIN_EDGE_BPS = 8;        // require at least 8 bps improvement
    uint256 public constant NEAR_BOUNDARY_BPS = 200; // if within 200 bps of a boundary, consider rebalance

    function _ticksForWidthBps(uint256 midTick, uint256 widthBps) internal pure returns (int24 lower, int24 upper) {
        // Placeholder for real tick math (v3/v4). Replace with correct spacing calculations.
        lower = int24(int256(midTick) - int256(int32(widthBps / 2)));
        upper = int24(int256(midTick) + int256(int32(widthBps / 2)));
    }

    function _widthFromVol(uint256 volBps) internal pure returns (uint256 widthBps) {
        if (volBps > 100) return 8000;     // +/-40%
        if (volBps > 50)  return 4000;     // +/-20%
        return 2000;                        // +/-10%
    }

    function simulateNextAction(
        uint256 priceBpsFromLower,
        uint256 priceBpsToUpper,
        uint256 volBps,
        uint24  currentFeeTier,
        uint256 estAprBpsCurrentTier,
        uint256 gasWei
    ) external pure returns (SimResult memory r) {
        bool nearEdge = (priceBpsFromLower < NEAR_BOUNDARY_BPS || priceBpsToUpper < NEAR_BOUNDARY_BPS);

        ScoreLib.Tier[] memory tiers = new ScoreLib.Tier[](4);
        tiers[0] = ScoreLib.Tier({fee: 100, utilization: 9000, aprBps:  estAprBpsCurrentTier / 2 + 100});  // placeholders
        tiers[1] = ScoreLib.Tier({fee: 500, utilization: 9000, aprBps:  estAprBpsCurrentTier});
        tiers[2] = ScoreLib.Tier({fee: 3000, utilization: 8500, aprBps: estAprBpsCurrentTier * 11 / 10});
        tiers[3] = ScoreLib.Tier({fee: 10000, utilization: 8000, aprBps: estAprBpsCurrentTier * 12 / 10});

        ScoreLib.Pick memory best = ScoreLib.pickBest(volBps, tiers);

        uint256 currentScore;
        for (uint256 i = 0; i < tiers.length; i++) {
            if (tiers[i].fee == currentFeeTier) {
                currentScore = ScoreLib.scoreTier(volBps, tiers[i]);
                break;
            }
        }
        uint256 scoreDelta = (best.score > currentScore) ? (best.score - currentScore) : 0;

        if (best.fee != currentFeeTier && scoreDelta > 10) {
            r.action = Action.MigrateTier;
            r.targetFeeTier = best.fee;
            r.expectedNetBps = scoreDelta;
        } else if (nearEdge) {
            r.action = Action.RebalanceRange;
            uint256 width = _widthFromVol(volBps);
            (r.lowerTick, r.upperTick) = _ticksForWidthBps(0, width);
            r.expectedNetBps = (width > 4000 ? 12 : 6);
        } else {
            r.action = Action.CollectFees;
            r.expectedNetBps = 3;
        }

        r.gasWei = gasWei;
        r.shouldExecute = (r.expectedNetBps >= MIN_EDGE_BPS);
    }
}
