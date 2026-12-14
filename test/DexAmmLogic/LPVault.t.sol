// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LPVault} from "../../src/DexAmmLogic/LPVault.sol";
import {DrillToken} from "../../src/DrillToken.sol";

contract LPVaultTest is Test {
    LPVault public lpVault;
    DrillToken public token;

    address deployer = makeAddr("deployer");
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        startHoax(deployer);
        token = new DrillToken();
        lpVault = new LPVault(address(token));
        token.transfer(alice, 300e18);
        token.transfer(bob, 300e18);
        vm.stopPrank();

        vm.prank(alice);
        token.approve(address(lpVault), type(uint256).max);
        vm.prank(bob);
        token.approve(address(lpVault), type(uint256).max);
    }

    function test_shareInflation() public {
        // 1. Alice deposits 1 wei, so she owns the only share
        vm.prank(alice);
        uint256 sharesAlice = lpVault.deposit(1);
        assertEq(sharesAlice, 1);

        // 2. Alice donates 100 tokens directly, price per share jumps to 100e18 + 1
        vm.prank(alice);
        token.transfer(address(lpVault), 100e18);

        // 3. Bob tries to deposit 100 tokens, rounds down to 0 shares, so it reverts
        vm.prank(bob);
        vm.expectRevert("Zero shares");
        lpVault.deposit(100e18);

        // 4. Bob deposits 200 tokens and gets only 1 share (1.999... rounded down)
        vm.prank(bob);
        uint256 sharesBob = lpVault.deposit(200e18);
        assertEq(sharesBob, 1);

        // 5. Alice withdraws her share: paid 100e18 + 1, gets 150e18
        vm.prank(alice);
        uint256 assetsAlice = lpVault.withdraw(sharesAlice);
        assertEq(assetsAlice, 150e18);

        // 6. Bob withdraws his share: paid 200e18, gets 150e18 + 1
        vm.prank(bob);
        uint256 assetsBob = lpVault.withdraw(sharesBob);
        assertEq(assetsBob, 150e18 + 1);

        // Alice's profit equals Bob's loss
        assertEq(assetsAlice - (100e18 + 1), 200e18 - assetsBob);
    }
}