// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {StakingPool, IRewardReceiver} from "../../src/DoS/StakingPool.sol";
import {DrillToken} from "../../src/DrillToken.sol";

contract StakingPoolTest is Test {
    StakingPool pool;
    DrillToken stakingToken;
    DrillToken rewardToken;
    Attacker attacker;

    address deployer = makeAddr("deployer");
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    uint256 constant STAKE = 10 ether;

    function setUp() public {
        vm.startPrank(deployer);
        stakingToken = new DrillToken();
        rewardToken = new DrillToken();
        pool = new StakingPool(address(stakingToken), address(rewardToken));
        attacker = new Attacker(pool, stakingToken);

        // DrillToken mints the whole supply to the deployer, so hand tokens out from there
        stakingToken.transfer(alice, STAKE);
        stakingToken.transfer(bob, STAKE);
        stakingToken.transfer(address(attacker), STAKE);
        vm.stopPrank();

        vm.startPrank(alice);
        stakingToken.approve(address(pool), STAKE);
        pool.stake(STAKE);
        vm.stopPrank();

        vm.startPrank(bob);
        stakingToken.approve(address(pool), STAKE);
        pool.stake(STAKE);
        vm.stopPrank();

        attacker.stakeIn(STAKE);

        // 30 staked in total, the owner adds 30 rewards AFTER everyone staked
        vm.startPrank(deployer);
        rewardToken.approve(address(pool), 30 ether);
        pool.addRewards(30 ether);
        vm.stopPrank();
    }

    // sanity: normal call, the attacker gets only its fair share
    function test_fairShare() public {
        attacker.attack(0);
        assertEq(rewardToken.balanceOf(address(attacker)), 10 ether);
        assertEq(rewardToken.balanceOf(address(pool)), 20 ether);
    }

    // // exploit: reenter twice, three payments of 10 drain the whole pool
    // function test_canReenter() public {
    //     attacker.attack(2);
    //     assertEq(rewardToken.balanceOf(address(attacker)), 30 ether);
    //     assertEq(rewardToken.balanceOf(address(pool)), 0);
    // }

    // sanity: a staker whose contract implements the hook can exit normally
    function test_hookedContractCanUnstake() public {
        attacker.attack(0);
        assertEq(rewardToken.balanceOf(address(attacker)), 10 ether);
    }

    // The original contract had no reentrancy guard. I added one so that only the intended DoS bug is demonstrated.
    function test_reentrancyBlocked() public {
        vm.expectRevert();
        attacker.attack(2);
    }

    // the bug: an EOA with pending rewards can never unstake
    function test_eoaCannotUnstake() public {
        vm.prank(alice);
        vm.expectRevert();
        pool.unstake(STAKE);
    }
}

contract Attacker is IRewardReceiver {
    StakingPool pool;
    DrillToken stakingToken;
    uint256 rounds;

    constructor(StakingPool _pool, DrillToken _stakingToken) {
        pool = _pool;
        stakingToken = _stakingToken;
    }

    function stakeIn(uint256 amount) external {
        stakingToken.approve(address(pool), amount);
        pool.stake(amount);
    }

    function attack(uint256 reenters) external {
        rounds = reenters;
        pool.unstake(0);
    }

    // the pool calls this in the middle of _claimReward
    function onRewardReceived(address, uint256) external returns (bytes4) {
        if (rounds > 0) {
            rounds--;
            pool.unstake(0);
        }
        return IRewardReceiver.onRewardReceived.selector;
    }
}