// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

interface IPool {
    /// @notice Performs the getReserves operation for the protocol.
    function getReserves() external view returns (uint256, uint256);
}

/// @title VaultStrategy
/// @notice Automated market maker contract that provides on-chain liquidity and swap routing.
contract VaultStrategy {
    using SafeERC20 for IERC20;

    IERC20 public tokenA;
    IERC20 public tokenB;
    IPool public pool;

    address public manager;
    uint256 public cachedPriceA; // price of A in terms of B, scaled 1e18
    uint256 public lastPriceUpdate;
    uint256 public totalValueManaged;

    mapping(address => uint256) public userDeposits;

    constructor(address _a, address _b, address _pool) {
        tokenA = IERC20(_a);
        tokenB = IERC20(_b);
        pool = IPool(_pool);
        manager = msg.sender;
        _refreshPrice();
    }

    function _refreshPrice() internal {
        (uint256 resA, uint256 resB) = pool.getReserves();
        cachedPriceA = (resB * 1e18) / resA;
        lastPriceUpdate = block.timestamp;
    }

    /// @notice Refresh price
    function refreshPrice() external {
        _refreshPrice();
    }

    /// @notice Deposit tokens into the contract
    function deposit(uint256 amountA) external {
        tokenA.safeTransferFrom(msg.sender, address(this), amountA);
        uint256 valueInB = (amountA * cachedPriceA) / 1e18;
        userDeposits[msg.sender] += valueInB;
        totalValueManaged += valueInB;
    }

    /// @notice Withdraw tokens from the contract
    function withdraw(uint256 valueInB) external {
        require(userDeposits[msg.sender] >= valueInB, "Insufficient");
        uint256 amountA = (valueInB * 1e18) / cachedPriceA;
        require(tokenA.balanceOf(address(this)) >= amountA, "Low balance");
        userDeposits[msg.sender] -= valueInB;
        totalValueManaged -= valueInB;
        tokenA.safeTransfer(msg.sender, amountA);
    }

    /// @notice Get total value
    function getTotalValue() external view returns (uint256) {
        return totalValueManaged;
    }
    
    /// @notice Get cached price
    function getCachedPrice() external view returns (uint256) {
        return cachedPriceA;
    }
}