// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IRewardReceiver {
    function onRewardReceived(address token, uint256 amount) external returns (bytes4);
}

/// @title StakingPool
contract StakingPool is ReentrancyGuard {
    IERC20 public stakingToken;
    IERC20 public rewardToken;

    mapping(address => uint256) public staked;
    mapping(address => uint256) public rewardDebt;

    uint256 public accRewardPerShare;
    uint256 public totalStaked;

    address public owner;

    constructor(address _stakingToken, address _rewardToken) {
        stakingToken = IERC20(_stakingToken);
        rewardToken = IERC20(_rewardToken);
        owner = msg.sender;
    }

    /// @notice Stake tokens to earn rewards
    function stake(uint256 amount) external nonReentrant {
        require(amount > 0, "Zero amount");
        _claimReward(msg.sender);
        require(stakingToken.transferFrom(msg.sender, address(this), amount), "Transfer failed");
        staked[msg.sender] += amount;
        totalStaked += amount;
        rewardDebt[msg.sender] = staked[msg.sender] * accRewardPerShare / 1e18;
    }

    /// @notice Unstake and reclaim tokens
    function unstake(uint256 amount) external nonReentrant {
        require(staked[msg.sender] >= amount, "Insufficient");
        _claimReward(msg.sender);
        staked[msg.sender] -= amount;
        totalStaked -= amount;
        rewardDebt[msg.sender] = staked[msg.sender] * accRewardPerShare / 1e18;
        require(stakingToken.transfer(msg.sender, amount), "Transfer failed");
    }

    /// @notice Add a new entry or allocation
    function addRewards(uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        require(totalStaked > 0, "No stakers");
        require(rewardToken.transferFrom(msg.sender, address(this), amount), "Transfer failed");
        accRewardPerShare += (amount * 1e18) / totalStaked;
    }

    function _claimReward(address user) internal {
        uint256 pending = (staked[user] * accRewardPerShare / 1e18) - rewardDebt[user];
        if (pending > 0) {
            require(rewardToken.transfer(user, pending), "Transfer failed");
            IRewardReceiver(user).onRewardReceived(address(rewardToken), pending);
        }
    }
}