// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaHookCreate2Deployer, DeployArena} from "../script/DeployArena.s.sol";

contract DeployArenaHarness is DeployArena {
    function findHookSalt(address create2Deployer, IPoolManager poolManager) external pure returns (bytes32) {
        return _findHookSalt(create2Deployer, poolManager);
    }

    function predictHookAddress(address create2Deployer, bytes32 salt, IPoolManager poolManager)
        external
        pure
        returns (address)
    {
        return _predictHookAddress(create2Deployer, salt, poolManager);
    }

    function arenaHookFlags() external pure returns (uint160) {
        return ARENA_HOOK_FLAGS;
    }
}

contract DeployArenaTest is Test {
    DeployArenaHarness deployArena = new DeployArenaHarness();
    IPoolManager poolManager = IPoolManager(address(0x4444));

    function testMinedSaltPredictsAndDeploysValidHookAddress() public {
        ArenaHookCreate2Deployer create2Deployer = new ArenaHookCreate2Deployer();

        bytes32 salt = deployArena.findHookSalt(address(create2Deployer), poolManager);
        address predicted = deployArena.predictHookAddress(address(create2Deployer), salt, poolManager);
        ArenaHook hook = create2Deployer.deploy(salt, poolManager);

        assertEq(address(hook), predicted);
        assertEq(uint160(address(hook)) & 0x3fff, deployArena.arenaHookFlags());
    }
}
