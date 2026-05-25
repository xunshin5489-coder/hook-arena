// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {BalanceDelta, BalanceDeltaLibrary, toBalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {ModifyLiquidityParams, SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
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
    // Task 5 deployment must mine/deploy this hook at the 0x05c0 suffix and create a dynamic-fee pool.
    address constant VALID_HOOK_ADDRESS = address(uint160(0x05c0));

    ArenaHookHarness hook;
    IPoolManager manager = IPoolManager(address(0x4444));
    PoolId poolId = PoolId.wrap(bytes32(uint256(1)));
    PoolId otherPoolId = PoolId.wrap(bytes32(uint256(2)));

    event SwapPowerUpdated(
        PoolId indexed poolId, ArenaTypes.Faction indexed faction, uint256 amount, uint256 bullScore, uint256 bearScore
    );
    event LpControlUpdated(
        PoolId indexed poolId, uint256 bullAmount, uint256 bearAmount, uint256 bullScore, uint256 bearScore
    );

    function setUp() public {
        bytes memory args = abi.encode(manager);
        deployCodeTo("ArenaHook.t.sol:ArenaHookHarness", args, VALID_HOOK_ADDRESS);
        hook = ArenaHookHarness(VALID_HOOK_ADDRESS);
    }

    function testBeforeSwapReturnsDiscountedOverrideFeeWhenBullLeadsAndBuyingToken0() public {
        PoolKey memory key = _poolKey();
        hook.recordSwapPowerExternal(key.toId(), ArenaTypes.Faction.Bull, 100 ether);

        vm.prank(address(manager));
        (bytes4 selector, BeforeSwapDelta hookDelta, uint24 fee) =
            hook.beforeSwap(address(this), key, _swapParams(false), "");

        assertEq(selector, IHooks.beforeSwap.selector);
        assertEq(BeforeSwapDelta.unwrap(hookDelta), BeforeSwapDelta.unwrap(BeforeSwapDeltaLibrary.ZERO_DELTA));
        assertEq(fee, hook.LEADER_FEE() | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    function testBeforeSwapReturnsBaseOverrideFeeWhenDirectionIsNotLeader() public {
        PoolKey memory key = _poolKey();
        hook.recordSwapPowerExternal(key.toId(), ArenaTypes.Faction.Bull, 100 ether);

        vm.prank(address(manager));
        (bytes4 selector, BeforeSwapDelta hookDelta, uint24 fee) =
            hook.beforeSwap(address(this), key, _swapParams(true), "");

        assertEq(selector, IHooks.beforeSwap.selector);
        assertEq(BeforeSwapDelta.unwrap(hookDelta), BeforeSwapDelta.unwrap(BeforeSwapDeltaLibrary.ZERO_DELTA));
        assertEq(fee, hook.BASE_FEE() | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    function testBeforeSwapRevertsWhenCallerIsNotPoolManager() public {
        vm.expectRevert(ArenaHook.NotPoolManager.selector);

        hook.beforeSwap(address(this), _poolKey(), _swapParams(false), "");
    }

    function testAfterSwapPositiveAmount0RecordsBullSwapPower() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, int128 hookDelta) =
            hook.afterSwap(address(this), key, _swapParams(false), toBalanceDelta(2 ether, -1 ether), "");

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterSwap.selector);
        assertEq(hookDelta, 0);
        assertEq(bullScore, 2 ether);
        assertEq(bearScore, 0);
    }

    function testAfterSwapPositiveAmount1RecordsBearSwapPower() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, int128 hookDelta) =
            hook.afterSwap(address(this), key, _swapParams(false), toBalanceDelta(-1 ether, 3 ether), "");

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterSwap.selector);
        assertEq(hookDelta, 0);
        assertEq(bullScore, 0);
        assertEq(bearScore, 3 ether);
    }

    function testAfterSwapNoPositiveDeltasReturnsSelectorAndDoesNotRevert() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, int128 hookDelta) =
            hook.afterSwap(address(this), key, _swapParams(false), toBalanceDelta(0, -3 ether), "");

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterSwap.selector);
        assertEq(hookDelta, 0);
        assertEq(bullScore, 0);
        assertEq(bearScore, 0);
    }

    function testAfterSwapRevertsWhenCallerIsNotPoolManager() public {
        vm.expectRevert(ArenaHook.NotPoolManager.selector);

        hook.afterSwap(address(this), _poolKey(), _swapParams(false), toBalanceDelta(2 ether, -1 ether), "");
    }

    function testAfterAddLiquidityRecordsNegativeAmountsAndReturnsZeroHookDelta() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterAddLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(-5 ether, -7 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterAddLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 5 ether);
        assertEq(bearScore, 7 ether);
    }

    function testAfterAddLiquidityNoPositiveDeltasReturnsSelectorAndDoesNotRevert() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterAddLiquidity(
            address(this), key, _modifyLiquidityParams(), toBalanceDelta(0, 4 ether), BalanceDeltaLibrary.ZERO_DELTA, ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterAddLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 0);
        assertEq(bearScore, 0);
    }

    function testAfterAddLiquidityRevertsWhenCallerIsNotPoolManager() public {
        vm.expectRevert(ArenaHook.NotPoolManager.selector);

        hook.afterAddLiquidity(
            address(this),
            _poolKey(),
            _modifyLiquidityParams(),
            toBalanceDelta(-5 ether, -7 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );
    }

    function testAfterRemoveLiquidityPositivePrincipalReducesLpControl() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        hook.afterAddLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(-10 ether, -12 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterRemoveLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(4 ether, 5 ether),
            toBalanceDelta(1 ether, 2 ether),
            ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterRemoveLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 7 ether);
        assertEq(bearScore, 9 ether);
    }

    function testAfterRemoveLiquidityCapsReductionAtZero() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        hook.afterAddLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(-2 ether, -3 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterRemoveLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(10 ether, 10 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterRemoveLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 0);
        assertEq(bearScore, 0);
    }

    function testAfterRemoveLiquidityFeesOnlyDoesNotReduceLpControl() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        hook.afterAddLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(-4 ether, -6 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterRemoveLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(1 ether, 2 ether),
            toBalanceDelta(1 ether, 2 ether),
            ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterRemoveLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 4 ether);
        assertEq(bearScore, 6 ether);
    }

    function testAfterRemoveLiquidityNoPositiveDeltasReturnsSelectorAndDoesNotRevert() public {
        PoolKey memory key = _poolKey();

        vm.prank(address(manager));
        (bytes4 selector, BalanceDelta hookDelta) = hook.afterRemoveLiquidity(
            address(this),
            key,
            _modifyLiquidityParams(),
            toBalanceDelta(0, -4 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );

        (uint256 bullScore, uint256 bearScore) = hook.getScores(key.toId());
        assertEq(selector, IHooks.afterRemoveLiquidity.selector);
        assertEq(BalanceDelta.unwrap(hookDelta), BalanceDelta.unwrap(BalanceDeltaLibrary.ZERO_DELTA));
        assertEq(bullScore, 0);
        assertEq(bearScore, 0);
    }

    function testAfterRemoveLiquidityRevertsWhenCallerIsNotPoolManager() public {
        vm.expectRevert(ArenaHook.NotPoolManager.selector);

        hook.afterRemoveLiquidity(
            address(this),
            _poolKey(),
            _modifyLiquidityParams(),
            toBalanceDelta(5 ether, 7 ether),
            BalanceDeltaLibrary.ZERO_DELTA,
            ""
        );
    }

    function testBeforeInitializeRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.beforeInitialize(address(this), _poolKey(), 1);
    }

    function testAfterInitializeRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.afterInitialize(address(this), _poolKey(), 1, 0);
    }

    function testBeforeAddLiquidityRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.beforeAddLiquidity(address(this), _poolKey(), _modifyLiquidityParams(), "");
    }

    function testBeforeRemoveLiquidityRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.beforeRemoveLiquidity(address(this), _poolKey(), _modifyLiquidityParams(), "");
    }

    function testBeforeDonateRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.beforeDonate(address(this), _poolKey(), 1, 2, "");
    }

    function testAfterDonateRevertsWithHookNotImplemented() public {
        vm.expectRevert(ArenaHook.HookNotImplemented.selector);

        vm.prank(address(manager));
        hook.afterDonate(address(this), _poolKey(), 1, 2, "");
    }

    function testConstructorRevertsWhenHookAddressPermissionsDoNotMatch() public {
        try new ArenaHookHarness(manager) {
            fail();
        } catch (bytes memory reason) {
            assertEq(_errorSelector(reason), Hooks.HookAddressNotValid.selector);
        }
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

    function _poolKey() internal view returns (PoolKey memory) {
        return PoolKey({
            currency0: Currency.wrap(address(0x1000)),
            currency1: Currency.wrap(address(0x2000)),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: 60,
            hooks: IHooks(address(hook))
        });
    }

    function _swapParams(bool zeroForOne) internal pure returns (SwapParams memory) {
        return SwapParams({zeroForOne: zeroForOne, amountSpecified: -1 ether, sqrtPriceLimitX96: 0});
    }

    function _modifyLiquidityParams() internal pure returns (ModifyLiquidityParams memory) {
        return ModifyLiquidityParams({tickLower: -60, tickUpper: 60, liquidityDelta: 1 ether, salt: bytes32(0)});
    }

    function _errorSelector(bytes memory reason) internal pure returns (bytes4 selector) {
        require(reason.length >= 4);

        assembly ("memory-safe") {
            selector := mload(add(reason, 0x20))
        }
    }
}
