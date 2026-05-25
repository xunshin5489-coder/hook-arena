// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaToken} from "../src/ArenaToken.sol";

contract ArenaHookCreate2Deployer {
    function deploy(bytes32 salt, IPoolManager poolManager) external returns (ArenaHook hook) {
        hook = new ArenaHook{salt: salt}(poolManager);
    }
}

contract DeployArena is Script {
    uint256 internal constant INITIAL_SUPPLY = 1_000_000 ether;
    uint160 internal constant ARENA_HOOK_FLAGS = 0x05c0;
    uint160 internal constant HOOK_MASK = 0x3fff;
    string internal constant DEFAULT_DEPLOYMENT_JSON_PATH = "deployments/xlayer.local.json";

    error InvalidHookSalt(address predicted, bytes32 salt);

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);
        address poolManager = vm.envAddress("POOL_MANAGER");
        bytes32 hookSalt = vm.envBytes32("HOOK_SALT");
        string memory deploymentJsonPath = _deploymentJsonPath();

        address predictedHookDeployer = vm.computeCreateAddress(deployer, vm.getNonce(deployer));
        _validateHookSalt(predictedHookDeployer, hookSalt, IPoolManager(poolManager));

        vm.startBroadcast(deployerKey);

        ArenaHookCreate2Deployer hookDeployer = new ArenaHookCreate2Deployer();
        ArenaToken bull = new ArenaToken("Bull Arena", "BULL", deployer, INITIAL_SUPPLY);
        ArenaToken bear = new ArenaToken("Bear Arena", "BEAR", deployer, INITIAL_SUPPLY);
        ArenaHook hook = hookDeployer.deploy(hookSalt, IPoolManager(poolManager));

        vm.stopBroadcast();

        _writeDeployment(deploymentJsonPath, poolManager, address(bull), address(bear), address(hook), hookSalt);
    }

    function predictHookAddress(address create2Deployer, bytes32 salt, IPoolManager poolManager)
        public
        pure
        returns (address)
    {
        bytes memory initCode = abi.encodePacked(type(ArenaHook).creationCode, abi.encode(poolManager));
        bytes32 initCodeHash = keccak256(initCode);
        bytes32 digest = keccak256(abi.encodePacked(bytes1(0xff), create2Deployer, salt, initCodeHash));

        return address(uint160(uint256(digest)));
    }

    function _validateHookSalt(address create2Deployer, bytes32 salt, IPoolManager poolManager)
        internal
        pure
        returns (address)
    {
        address predicted = predictHookAddress(create2Deployer, salt, poolManager);

        if (uint160(predicted) & HOOK_MASK != ARENA_HOOK_FLAGS) {
            revert InvalidHookSalt(predicted, salt);
        }

        return predicted;
    }

    function _deploymentJsonPath() internal view returns (string memory) {
        return vm.envOr("DEPLOYMENT_JSON_PATH", DEFAULT_DEPLOYMENT_JSON_PATH);
    }

    function _writeDeployment(
        string memory path,
        address poolManager,
        address bull,
        address bear,
        address hook,
        bytes32 hookSalt
    ) internal {
        string memory json = "deployment";

        vm.serializeUint(json, "chainId", block.chainid);
        vm.serializeAddress(json, "poolManager", poolManager);
        vm.serializeAddress(json, "bull", bull);
        vm.serializeAddress(json, "bear", bear);
        vm.serializeAddress(json, "arenaHook", hook);
        vm.serializeBytes32(json, "hookSalt", hookSalt);
        string memory output = vm.serializeUintToHex(json, "hookFlags", ARENA_HOOK_FLAGS);

        vm.writeJson(output, path);
    }
}
