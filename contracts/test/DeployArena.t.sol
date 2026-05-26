// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaHookCreate2Deployer, DeployArena} from "../script/DeployArena.s.sol";

contract DeployArenaHarness is DeployArena {
    function validateHookSalt(address create2Deployer, bytes32 salt, IPoolManager poolManager)
        external
        pure
        returns (address)
    {
        return _validateHookSalt(create2Deployer, salt, poolManager);
    }

    function deploymentJsonPath() external view returns (string memory) {
        return _deploymentJsonPath();
    }

    function writeDeployment(
        string memory path,
        address poolManager_,
        address bull,
        address bear,
        address hook,
        bytes32 hookSalt
    ) external {
        _writeDeployment(path, poolManager_, bull, bear, hook, hookSalt);
    }

    function arenaHookFlags() external pure returns (uint160) {
        return ARENA_HOOK_FLAGS;
    }
}

contract DeployArenaTest is Test {
    DeployArenaHarness deployArena = new DeployArenaHarness();
    IPoolManager poolManager = IPoolManager(address(0x4444));

    function testInvalidHookSaltRevertsWithPredictedAddress() public {
        ArenaHookCreate2Deployer create2Deployer = new ArenaHookCreate2Deployer();
        bytes32 salt = _findInvalidSalt(address(create2Deployer), poolManager);
        address predicted = deployArena.predictHookAddress(address(create2Deployer), salt, poolManager);

        vm.expectRevert(abi.encodeWithSelector(DeployArena.InvalidHookSalt.selector, predicted, salt));
        deployArena.validateHookSalt(address(create2Deployer), salt, poolManager);
    }

    function testMinedSaltPredictsAndDeploysValidHookAddress() public {
        ArenaHookCreate2Deployer create2Deployer = new ArenaHookCreate2Deployer();

        bytes32 salt = _mineHookSalt(address(create2Deployer), poolManager);
        address predicted = deployArena.predictHookAddress(address(create2Deployer), salt, poolManager);
        address validated = deployArena.validateHookSalt(address(create2Deployer), salt, poolManager);
        ArenaHook hook = create2Deployer.deploy(salt, poolManager);

        assertEq(validated, predicted);
        assertEq(address(hook), predicted);
        assertEq(uint160(address(hook)) & 0x3fff, deployArena.arenaHookFlags());
    }

    function testDeploymentJsonPathUsesEnvOrLocalDefault() public view {
        string memory defaultPath = "deployments/xlayer.local.json";
        assertEq(deployArena.deploymentJsonPath(), vm.envOr("DEPLOYMENT_JSON_PATH", defaultPath));
    }

    function testWriteDeploymentJsonIncludesRequiredFields() public {
        string memory path = "deployments/test-deploy-arena.local.json";
        ArenaHookCreate2Deployer create2Deployer = new ArenaHookCreate2Deployer();
        bytes32 salt = _mineHookSalt(address(create2Deployer), poolManager);
        address predicted = deployArena.predictHookAddress(address(create2Deployer), salt, poolManager);

        deployArena.writeDeployment(path, address(poolManager), address(0xB011), address(0xBEA2), predicted, salt);

        string memory json = vm.readFile(path);

        assertEq(vm.parseJsonUint(json, ".chainId"), block.chainid);
        assertEq(vm.parseJsonAddress(json, ".poolManager"), address(poolManager));
        assertEq(vm.parseJsonAddress(json, ".bull"), address(0xB011));
        assertEq(vm.parseJsonAddress(json, ".bear"), address(0xBEA2));
        assertEq(vm.parseJsonAddress(json, ".arenaHook"), predicted);
        assertEq(vm.parseJsonBytes32(json, ".hookSalt"), salt);
        assertEq(vm.parseJsonUint(json, ".hookFlags"), deployArena.arenaHookFlags());
    }

    function _mineHookSalt(address create2Deployer, IPoolManager poolManager_) internal view returns (bytes32) {
        for (uint256 i = 0; i < 1_000_000; i++) {
            bytes32 salt = bytes32(i);
            address predicted = deployArena.predictHookAddress(create2Deployer, salt, poolManager_);

            if (uint160(predicted) & 0x3fff == deployArena.arenaHookFlags()) {
                return salt;
            }
        }

        revert("NO_VALID_TEST_HOOK_SALT");
    }

    function _findInvalidSalt(address create2Deployer, IPoolManager poolManager_) internal view returns (bytes32) {
        for (uint256 i = 0; i < 100; i++) {
            bytes32 salt = bytes32(i);
            address predicted = deployArena.predictHookAddress(create2Deployer, salt, poolManager_);

            if (uint160(predicted) & 0x3fff != deployArena.arenaHookFlags()) {
                return salt;
            }
        }

        revert("NO_INVALID_TEST_HOOK_SALT");
    }
}
