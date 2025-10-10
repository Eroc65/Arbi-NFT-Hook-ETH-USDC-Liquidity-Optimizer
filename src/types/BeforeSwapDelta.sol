// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

type BeforeSwapDelta is int256;

library BeforeSwapDeltaLibrary {
    function wrap(int256 value) internal pure returns (BeforeSwapDelta) {
        return BeforeSwapDelta.wrap(value);
    }
}
