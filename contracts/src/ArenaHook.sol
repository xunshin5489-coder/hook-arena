// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {BalanceDelta, BalanceDeltaLibrary} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {ModifyLiquidityParams, SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {ArenaTypes} from "./libraries/ArenaTypes.sol";

using BalanceDeltaLibrary for BalanceDelta;
using PoolIdLibrary for PoolKey;

abstract contract ArenaHookScoringBase {
    IPoolManager public immutable poolManager;

    constructor(IPoolManager manager) {
        poolManager = manager;
    }

    function getHookPermissions() public pure virtual returns (Hooks.Permissions memory);
}

contract ArenaHook is ArenaHookScoringBase, IHooks {
    uint24 public constant BASE_FEE = 3000;
    uint24 public constant LEADER_FEE = 1000;

    mapping(PoolId => ArenaTypes.ArenaState) internal arenaStates;

    error InvalidFaction();
    error HookNotImplemented();
    error NotPoolManager();
    error ZeroAmount();

    event SwapPowerUpdated(
        PoolId indexed poolId, ArenaTypes.Faction indexed faction, uint256 amount, uint256 bullScore, uint256 bearScore
    );
    event LpControlUpdated(
        PoolId indexed poolId, uint256 bullAmount, uint256 bearAmount, uint256 bullScore, uint256 bearScore
    );

    modifier onlyPoolManager() {
        if (msg.sender != address(poolManager)) revert NotPoolManager();
        _;
    }

    constructor(IPoolManager manager) ArenaHookScoringBase(manager) {
        Hooks.validateHookPermissions(IHooks(address(this)), getHookPermissions());
    }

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

    function beforeInitialize(address, PoolKey calldata, uint160)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterInitialize(address, PoolKey calldata, uint160, int24)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function beforeAddLiquidity(address, PoolKey calldata, ModifyLiquidityParams calldata, bytes calldata)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterAddLiquidity(
        address,
        PoolKey calldata key,
        ModifyLiquidityParams calldata,
        BalanceDelta delta,
        BalanceDelta,
        bytes calldata
    ) external override onlyPoolManager returns (bytes4, BalanceDelta) {
        (uint128 bullAmount, uint128 bearAmount) = _negativeDeltaAmounts(delta);

        if (bullAmount > 0 || bearAmount > 0) {
            _recordLpControl(key.toId(), bullAmount, bearAmount);
        }

        return (IHooks.afterAddLiquidity.selector, BalanceDeltaLibrary.ZERO_DELTA);
    }

    function beforeRemoveLiquidity(address, PoolKey calldata, ModifyLiquidityParams calldata, bytes calldata)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterRemoveLiquidity(
        address,
        PoolKey calldata key,
        ModifyLiquidityParams calldata,
        BalanceDelta delta,
        BalanceDelta feesAccrued,
        bytes calldata
    ) external override onlyPoolManager returns (bytes4, BalanceDelta) {
        (uint128 bullAmount, uint128 bearAmount) = _removedPrincipalAmounts(delta, feesAccrued);

        if (bullAmount > 0 || bearAmount > 0) {
            _reduceLpControl(key.toId(), bullAmount, bearAmount);
        }

        return (IHooks.afterRemoveLiquidity.selector, BalanceDeltaLibrary.ZERO_DELTA);
    }

    function beforeSwap(address, PoolKey calldata key, SwapParams calldata params, bytes calldata)
        external
        view
        override
        onlyPoolManager
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        bool buyBull = _isBuyingToken0(params);
        uint24 fee = getCurrentFeeForDirection(key.toId(), buyBull);

        return (IHooks.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    function afterSwap(address, PoolKey calldata key, SwapParams calldata, BalanceDelta delta, bytes calldata)
        external
        override
        onlyPoolManager
        returns (bytes4, int128)
    {
        int128 amount0 = delta.amount0();
        int128 amount1 = delta.amount1();

        if (amount0 > 0) {
            _recordSwapPower(key.toId(), ArenaTypes.Faction.Bull, _positiveAmount(amount0));
        } else if (amount1 > 0) {
            _recordSwapPower(key.toId(), ArenaTypes.Faction.Bear, _positiveAmount(amount1));
        }

        return (IHooks.afterSwap.selector, 0);
    }

    function beforeDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        view
        override
        onlyPoolManager
        returns (bytes4)
    {
        revert HookNotImplemented();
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
        if (faction == ArenaTypes.Faction.None) revert InvalidFaction();
        if (amount == 0) revert ZeroAmount();

        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        if (faction == ArenaTypes.Faction.Bull) {
            state.bullSwapPower += amount;
        } else {
            state.bearSwapPower += amount;
        }

        state.lastUpdated = block.timestamp;

        (uint256 bullScore, uint256 bearScore) = getScores(poolId);

        emit SwapPowerUpdated(poolId, faction, amount, bullScore, bearScore);
    }

    function _recordLpControl(PoolId poolId, uint256 bullAmount, uint256 bearAmount) internal {
        if (bullAmount == 0 && bearAmount == 0) revert ZeroAmount();

        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        state.bullLpControl += bullAmount;
        state.bearLpControl += bearAmount;
        state.lastUpdated = block.timestamp;

        (uint256 bullScore, uint256 bearScore) = getScores(poolId);

        emit LpControlUpdated(poolId, bullAmount, bearAmount, bullScore, bearScore);
    }

    function _reduceLpControl(PoolId poolId, uint256 bullAmount, uint256 bearAmount) internal {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];

        state.bullLpControl = bullAmount > state.bullLpControl ? 0 : state.bullLpControl - bullAmount;
        state.bearLpControl = bearAmount > state.bearLpControl ? 0 : state.bearLpControl - bearAmount;
        state.lastUpdated = block.timestamp;

        (uint256 bullScore, uint256 bearScore) = getScores(poolId);

        emit LpControlUpdated(poolId, bullAmount, bearAmount, bullScore, bearScore);
    }

    function _isBuyingToken0(SwapParams calldata params) internal pure returns (bool) {
        return params.zeroForOne == false;
    }

    function _negativeDeltaAmounts(BalanceDelta delta) internal pure returns (uint128 bullAmount, uint128 bearAmount) {
        int128 amount0 = delta.amount0();
        int128 amount1 = delta.amount1();

        if (amount0 < 0) bullAmount = _absoluteNegativeAmount(amount0);
        if (amount1 < 0) bearAmount = _absoluteNegativeAmount(amount1);
    }

    function _removedPrincipalAmounts(BalanceDelta delta, BalanceDelta feesAccrued)
        internal
        pure
        returns (uint128 bullAmount, uint128 bearAmount)
    {
        bullAmount = _positivePrincipalAmount(delta.amount0(), feesAccrued.amount0());
        bearAmount = _positivePrincipalAmount(delta.amount1(), feesAccrued.amount1());
    }

    function _positivePrincipalAmount(int128 deltaAmount, int128 feeAmount) internal pure returns (uint128) {
        int256 principalAmount = int256(deltaAmount);

        if (feeAmount > 0) {
            principalAmount -= int256(feeAmount);
        }

        if (principalAmount <= 0) return 0;

        return _toUint128(principalAmount);
    }

    function _positiveAmount(int128 amount) internal pure returns (uint128) {
        return _toUint128(int256(amount));
    }

    function _absoluteNegativeAmount(int128 amount) internal pure returns (uint128) {
        return _toUint128(-int256(amount));
    }

    function _toUint128(int256 amount) internal pure returns (uint128 result) {
        assembly ("memory-safe") {
            result := amount
        }
    }
}
