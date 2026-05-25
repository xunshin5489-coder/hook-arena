// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

library ArenaTypes {
    enum Faction {
        None,
        Bull,
        Bear
    }

    struct ArenaState {
        uint256 bullSwapPower;
        uint256 bearSwapPower;
        uint256 bullLpControl;
        uint256 bearLpControl;
        uint256 lastUpdated;
    }
}
