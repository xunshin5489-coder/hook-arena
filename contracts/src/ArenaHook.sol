// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {ArenaTypes} from "./libraries/ArenaTypes.sol";

abstract contract BaseHook {
    IPoolManager public immutable poolManager;

    constructor(IPoolManager manager) {
        poolManager = manager;
    }

    function getHookPermissions() public pure virtual returns (Hooks.Permissions memory);
}

contract ArenaHook is BaseHook {
    uint24 public constant BASE_FEE = 3000;
    uint24 public constant LEADER_FEE = 1000;

    mapping(PoolId => ArenaTypes.ArenaState) internal arenaStates;

    event SwapPowerUpdated(PoolId indexed poolId, ArenaTypes.Faction indexed faction, uint256 amount);
    event LpControlUpdated(PoolId indexed poolId, uint256 bullAmount, uint256 bearAmount);

    constructor(IPoolManager manager) BaseHook(manager) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: false,
            afterInitialize: false,
            beforeAddLiquidity: false,
            afterAddLiquidity: true,
            beforeRemoveLiquidity: false,
            afterRemoveLiquidity: true,
            beforeSwap: true,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    function getArenaState(PoolId poolId) external view returns (ArenaTypes.ArenaState memory) {
        return arenaStates[poolId];
    }

    function getScores(PoolId poolId) public view returns (uint256 bullScore, uint256 bearScore) {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        bullScore = state.bullSwapPower + state.bullLpControl;
        bearScore = state.bearSwapPower + state.bearLpControl;
    }

    function getLeader(PoolId poolId) public view returns (ArenaTypes.Faction) {
        (uint256 bullScore, uint256 bearScore) = getScores(poolId);

        if (bullScore > bearScore) return ArenaTypes.Faction.Bull;
        if (bearScore > bullScore) return ArenaTypes.Faction.Bear;

        return ArenaTypes.Faction.None;
    }

    function getCurrentFeeForDirection(PoolId poolId, bool buyBull) public view returns (uint24) {
        ArenaTypes.Faction leader = getLeader(poolId);

        if (leader == ArenaTypes.Faction.Bull && buyBull) return LEADER_FEE;
        if (leader == ArenaTypes.Faction.Bear && !buyBull) return LEADER_FEE;

        return BASE_FEE;
    }

    function _recordSwapPower(PoolId poolId, ArenaTypes.Faction faction, uint256 amount) internal {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        if (faction == ArenaTypes.Faction.Bull) {
            state.bullSwapPower += amount;
        } else if (faction == ArenaTypes.Faction.Bear) {
            state.bearSwapPower += amount;
        }

        state.lastUpdated = block.timestamp;

        emit SwapPowerUpdated(poolId, faction, amount);
    }

    function _recordLpControl(PoolId poolId, uint256 bullAmount, uint256 bearAmount) internal {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        state.bullLpControl += bullAmount;
        state.bearLpControl += bearAmount;
        state.lastUpdated = block.timestamp;

        emit LpControlUpdated(poolId, bullAmount, bearAmount);
    }
}
