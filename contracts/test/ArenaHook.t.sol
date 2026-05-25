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
    PoolId otherPoolId = PoolId.wrap(bytes32(uint256(2)));

    event SwapPowerUpdated(
        PoolId indexed poolId, ArenaTypes.Faction indexed faction, uint256 amount, uint256 bullScore, uint256 bearScore
    );
    event LpControlUpdated(
        PoolId indexed poolId, uint256 bullAmount, uint256 bearAmount, uint256 bullScore, uint256 bearScore
    );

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

    function testScoresAreIsolatedPerPoolId() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);
        hook.recordLpControlExternal(otherPoolId, 0, 75 ether);

        (uint256 bullScore, uint256 bearScore) = hook.getScores(poolId);
        (uint256 otherBullScore, uint256 otherBearScore) = hook.getScores(otherPoolId);

        assertEq(bullScore, 100 ether);
        assertEq(bearScore, 0);
        assertEq(otherBullScore, 0);
        assertEq(otherBearScore, 75 ether);
    }

    function testFeeDirectionDiscountsBullLeaderSide() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);

        assertEq(hook.getCurrentFeeForDirection(poolId, true), hook.LEADER_FEE());
        assertEq(hook.getCurrentFeeForDirection(poolId, false), hook.BASE_FEE());
    }

    function testFeeDirectionDiscountsBearLeaderSide() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bear, 100 ether);

        assertEq(hook.getCurrentFeeForDirection(poolId, false), hook.LEADER_FEE());
        assertEq(hook.getCurrentFeeForDirection(poolId, true), hook.BASE_FEE());
    }

    function testSwapPowerEventIncludesDerivedScores() public {
        hook.recordLpControlExternal(poolId, 25 ether, 0);

        vm.expectEmit(true, true, true, true);
        emit SwapPowerUpdated(poolId, ArenaTypes.Faction.Bull, 100 ether, 125 ether, 0);

        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);
    }

    function testLpControlEventIncludesDerivedScores() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bear, 40 ether);

        vm.expectEmit(true, true, true, true);
        emit LpControlUpdated(poolId, 70 ether, 5 ether, 70 ether, 45 ether);

        hook.recordLpControlExternal(poolId, 70 ether, 5 ether);
    }

    function testValidUpdatesRefreshLastUpdated() public {
        vm.warp(100);
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 1 ether);

        ArenaTypes.ArenaState memory state = hook.getArenaState(poolId);
        assertEq(state.lastUpdated, 100);

        vm.warp(250);
        hook.recordLpControlExternal(poolId, 2 ether, 0);

        state = hook.getArenaState(poolId);
        assertEq(state.lastUpdated, 250);
    }

    function testRecordSwapPowerRevertsForNoneFaction() public {
        vm.expectRevert(ArenaHook.InvalidFaction.selector);

        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.None, 1 ether);
    }

    function testRecordSwapPowerRevertsForZeroAmount() public {
        vm.expectRevert(ArenaHook.ZeroAmount.selector);

        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 0);
    }

    function testRecordLpControlRevertsWhenBothAmountsAreZero() public {
        vm.expectRevert(ArenaHook.ZeroAmount.selector);

        hook.recordLpControlExternal(poolId, 0, 0);
    }
}
