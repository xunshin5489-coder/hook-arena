// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/ArenaToken.sol";

contract ArenaTokenTest is Test {
    function testConstructorMintsInitialSupply() public {
        ArenaToken token = new ArenaToken("Bull Arena", "BULL", address(this), 1_000_000 ether);

        assertEq(token.name(), "Bull Arena");
        assertEq(token.symbol(), "BULL");
        assertEq(token.balanceOf(address(this)), 1_000_000 ether);
        assertEq(token.totalSupply(), 1_000_000 ether);
    }
}
