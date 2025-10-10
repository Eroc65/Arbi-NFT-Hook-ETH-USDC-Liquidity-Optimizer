// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

type BalanceDelta is int256;

library BalanceDeltaLibrary {
    function amount0(BalanceDelta delta) internal pure returns (int128) {
        return int128(BalanceDelta.unwrap(delta));
    }

    function amount1(BalanceDelta delta) internal pure returns (int128) {
        return int128(BalanceDelta.unwrap(delta) >> 128);
    }

    function wrap(int256 value) internal pure returns (BalanceDelta) {
        return BalanceDelta.wrap(value);
    }
}
