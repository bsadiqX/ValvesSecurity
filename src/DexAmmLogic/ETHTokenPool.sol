// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title ETHTokenPool
/// @notice Automated market maker contract that provides on-chain liquidity and swap routing.
contract ETHTokenPool {
    using SafeERC20 for IERC20;

    IERC20 public token;
    uint256 public reserveETH;
    uint256 public reserveToken;
    uint256 public totalLP;

    mapping(address => uint256) public lpBalance;

    constructor(address _token) {
        token = IERC20(_token);
    }

    /// @notice Add liquidity to the pool
    function addLiquidity(uint256 tokenAmount) external payable returns (uint256 lp) {
        require(msg.value > 0 && tokenAmount > 0, "Zero");
        token.safeTransferFrom(msg.sender, address(this), tokenAmount);
        if (totalLP == 0) {
            lp = msg.value + tokenAmount;
        } else {
            uint256 lpETH = (msg.value * totalLP) / reserveETH;
            uint256 lpToken = (tokenAmount * totalLP) / reserveToken;
            lp = lpETH < lpToken ? lpETH : lpToken;
        }
        reserveETH += msg.value;
        reserveToken += tokenAmount;
        lpBalance[msg.sender] += lp;
        totalLP += lp;
    }

    /// @notice Exchange one token for another
    function swapETHForToken() external payable returns (uint256 amountOut) {
        require(msg.value > 0, "Zero ETH");
        amountOut = (msg.value * reserveToken) / (reserveETH + msg.value);
        require(amountOut > 0, "Zero output");
        reserveETH += msg.value;
        reserveToken -= amountOut;
        token.safeTransfer(msg.sender, amountOut);
    }

    /// @notice Exchange one token for another
    function swapTokenForETH(uint256 tokenAmount) external returns (uint256 ethOut) {
        require(tokenAmount > 0, "Zero");
        token.safeTransferFrom(msg.sender, address(this), tokenAmount);
        ethOut = (tokenAmount * reserveETH) / (reserveToken + tokenAmount);
        require(ethOut > 0, "Zero output");
        (bool ok, ) = payable(msg.sender).call{value: ethOut}("");
        require(ok, "ETH transfer failed");
        reserveToken += tokenAmount;
        reserveETH -= ethOut;
    }
    
    /// @notice Get reserves
    function getReserves() external view returns (uint256, uint256) {
        return (reserveETH, reserveToken);
    }
}