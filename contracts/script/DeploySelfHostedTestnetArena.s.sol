// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolManager} from "@uniswap/v4-core/src/PoolManager.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {TickMath} from "@uniswap/v4-core/src/libraries/TickMath.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {ModifyLiquidityParams, SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {PoolModifyLiquidityTest} from "@uniswap/v4-core/src/test/PoolModifyLiquidityTest.sol";
import {PoolSwapTest} from "@uniswap/v4-core/src/test/PoolSwapTest.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaToken} from "../src/ArenaToken.sol";
import {ArenaHookCreate2Deployer} from "./DeployArena.s.sol";

using PoolIdLibrary for PoolKey;

contract DeploySelfHostedTestnetArena is Script {
    uint160 internal constant SQRT_PRICE_1_1 = 79228162514264337593543950336;
    int24 internal constant TICK_SPACING = 60;
    uint256 internal constant INITIAL_SUPPLY = 1_000_000 ether;
    int256 internal constant INITIAL_LIQUIDITY = 1 ether;
    uint256 internal constant DEMO_SWAP_AMOUNT = 0.001 ether;
    string internal constant DEFAULT_DEPLOYMENT_JSON_PATH = "deployments/xlayer-self-hosted.local.json";

    struct Deployment {
        address poolManager;
        address modifyLiquidityRouter;
        address swapRouter;
        address bull;
        address bear;
        address hook;
        bytes32 hookSalt;
        PoolId poolId;
        PoolKey key;
    }

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);
        bytes32 hookSalt = vm.envBytes32("HOOK_SALT");
        string memory deploymentJsonPath = vm.envOr("DEPLOYMENT_JSON_PATH", DEFAULT_DEPLOYMENT_JSON_PATH);

        vm.startBroadcast(deployerKey);
        Deployment memory deployment = _deployArena(deployer, hookSalt);
        vm.stopBroadcast();

        _writeDeployment(deploymentJsonPath, deployment);
    }

    function _deployArena(address deployer, bytes32 hookSalt) internal returns (Deployment memory deployment) {
        PoolManager manager = new PoolManager(deployer);
        PoolModifyLiquidityTest modifyLiquidityRouter = new PoolModifyLiquidityTest(manager);
        PoolSwapTest swapRouter = new PoolSwapTest(manager);

        (ArenaToken bull, ArenaToken bear) = _deploySortedFactionTokens(deployer);

        ArenaHookCreate2Deployer hookDeployer = new ArenaHookCreate2Deployer();
        address predictedHook = _predictHookAddress(address(hookDeployer), hookSalt, manager);
        _requireArenaHookFlags(predictedHook);
        ArenaHook hook = hookDeployer.deploy(hookSalt, manager);

        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(address(bull)),
            currency1: Currency.wrap(address(bear)),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: TICK_SPACING,
            hooks: IHooks(address(hook))
        });
        PoolId poolId = key.toId();

        manager.initialize(key, SQRT_PRICE_1_1);

        bull.approve(address(modifyLiquidityRouter), type(uint256).max);
        bear.approve(address(modifyLiquidityRouter), type(uint256).max);
        bull.approve(address(swapRouter), type(uint256).max);
        bear.approve(address(swapRouter), type(uint256).max);

        modifyLiquidityRouter.modifyLiquidity(
            key,
            ModifyLiquidityParams({tickLower: -120, tickUpper: 120, liquidityDelta: INITIAL_LIQUIDITY, salt: 0}),
            ""
        );

        swapRouter.swap(
            key,
            SwapParams({
                zeroForOne: false,
                // casting to int256 is safe because DEMO_SWAP_AMOUNT is a small uint256 constant.
                // forge-lint: disable-next-line(unsafe-typecast)
                amountSpecified: -int256(DEMO_SWAP_AMOUNT),
                sqrtPriceLimitX96: TickMath.MAX_SQRT_PRICE - 1
            }),
            PoolSwapTest.TestSettings({takeClaims: false, settleUsingBurn: false}),
            ""
        );

        deployment.poolManager = address(manager);
        deployment.modifyLiquidityRouter = address(modifyLiquidityRouter);
        deployment.swapRouter = address(swapRouter);
        deployment.bull = address(bull);
        deployment.bear = address(bear);
        deployment.hook = address(hook);
        deployment.hookSalt = hookSalt;
        deployment.poolId = poolId;
        deployment.key = key;
    }

    function _deploySortedFactionTokens(address recipient) internal returns (ArenaToken bull, ArenaToken bear) {
        uint256 nextNonce = vm.getNonce(recipient);
        address first = vm.computeCreateAddress(recipient, nextNonce);
        address second = vm.computeCreateAddress(recipient, nextNonce + 1);

        if (first < second) {
            bull = new ArenaToken("Bull Arena", "BULL", recipient, INITIAL_SUPPLY);
            bear = new ArenaToken("Bear Arena", "BEAR", recipient, INITIAL_SUPPLY);
        } else {
            bear = new ArenaToken("Bear Arena", "BEAR", recipient, INITIAL_SUPPLY);
            bull = new ArenaToken("Bull Arena", "BULL", recipient, INITIAL_SUPPLY);
        }

        require(address(bull) < address(bear), "BULL_NOT_CURRENCY0");
    }

    function _requireArenaHookFlags(address hook) internal pure {
        require(uint160(hook) & 0x3fff == 0x05c0, "INVALID_HOOK_FLAGS");
    }

    function _predictHookAddress(address create2Deployer, bytes32 salt, IPoolManager manager)
        internal
        pure
        returns (address)
    {
        bytes memory initCode = abi.encodePacked(type(ArenaHook).creationCode, abi.encode(manager));
        bytes32 initCodeHash = keccak256(initCode);
        bytes32 digest = keccak256(abi.encodePacked(bytes1(0xff), create2Deployer, salt, initCodeHash));

        return address(uint160(uint256(digest)));
    }

    function _writeDeployment(string memory path, Deployment memory deployment) internal {
        string memory json = "deployment";

        vm.serializeUint(json, "chainId", block.chainid);
        vm.serializeAddress(json, "poolManager", deployment.poolManager);
        vm.serializeAddress(json, "modifyLiquidityRouter", deployment.modifyLiquidityRouter);
        vm.serializeAddress(json, "swapRouter", deployment.swapRouter);
        vm.serializeAddress(json, "bull", deployment.bull);
        vm.serializeAddress(json, "bear", deployment.bear);
        vm.serializeAddress(json, "arenaHook", deployment.hook);
        vm.serializeBytes32(json, "hookSalt", deployment.hookSalt);
        vm.serializeBytes32(json, "poolId", PoolId.unwrap(deployment.poolId));
        vm.serializeAddress(json, "poolCurrency0", Currency.unwrap(deployment.key.currency0));
        vm.serializeAddress(json, "poolCurrency1", Currency.unwrap(deployment.key.currency1));
        vm.serializeUint(json, "poolFee", deployment.key.fee);
        string memory output = vm.serializeInt(json, "tickSpacing", deployment.key.tickSpacing);

        vm.writeJson(output, path);
    }
}
