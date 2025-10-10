// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library ScoreLib {
    struct Tier {
        uint24 fee;          // 100, 500, 3000, 10000 (v3-style bps)
        uint256 aprBps;      // expected APR for this tier (basis points)
        uint256 utilization; // 0..10000 (basis points)
    }

    struct Pick {
        uint24 fee;
        uint256 score;
        uint256 index;
    }

    function _timeInRangeBps(uint256 volBps, uint24 fee) internal pure returns (uint256) {
        uint256 tierFactor = (fee == 100) ? 12 : (fee == 500) ? 18 : (fee == 3000) ? 26 : 32;
        uint256 decay = (volBps * 100) / tierFactor;
        if (decay >= 10000) return 0;
        return 10000 - decay;
    }

    function scoreTier(uint256 volBps, Tier memory t) internal pure returns (uint256) {
        uint256 tir = _timeInRangeBps(volBps, t.fee);
        return (t.aprBps * tir * (t.utilization > 0 ? t.utilization : 8000)) / 1e8;
    }

    function pickBest(uint256 volBps, Tier[] memory tiers) internal pure returns (Pick memory best) {
        uint256 bestScore;
        uint24 bestFee;
        uint256 bestIdx;
        for (uint256 i = 0; i < tiers.length; i++) {
            uint256 s = scoreTier(volBps, tiers[i]);
            if (s > bestScore) {
                bestScore = s;
                bestFee = tiers[i].fee;
                bestIdx = i;
            }
        }
        best = Pick({fee: bestFee, score: bestScore, index: bestIdx});
    }
}
