// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaTypes} from "../src/libraries/ArenaTypes.sol";

contract ArenaHookHarness is ArenaHook {
    constructor(IPoolManager manager) ArenaHook(manager) {}

    function recordSwapPowerExternal(PoolId poolId, ArenaTypes.Faction faction, uint256 amount) external {
        _recordSwapPower(poolId, faction, amount);
    }

    function recordLpControlExternal(PoolId poolId, uint256 bullAmount, uint256 bearAmount) external {
        _recordLpControl(poolId, bullAmount, bearAmount);
    }
}

contract ArenaHookTest is Test {
    ArenaHookHarness hook;
    PoolId poolId = PoolId.wrap(bytes32(uint256(1)));

    function setUp() public {
        hook = new ArenaHookHarness(IPoolManager(address(0x4444)));
    }

    function testSwapPowerUpdatesLeader() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);

        (uint256 bullScore, uint256 bearScore) = hook.getScores(poolId);

        assertEq(bullScore, 100 ether);
        assertEq(bearScore, 0);
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.Bull));
    }

    function testLpControlCanFlipLeader() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);
        hook.recordLpControlExternal(poolId, 0, 150 ether);

        (uint256 bullScore, uint256 bearScore) = hook.getScores(poolId);

        assertEq(bullScore, 100 ether);
        assertEq(bearScore, 150 ether);
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.Bear));
    }

    function testTieHasNoLeader() public view {
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.None));
    }
}
