// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title LPVault
/// @notice Automated market maker contract that provides on-chain liquidity and swap routing.
contract LPVault is ERC20 {
    using SafeERC20 for IERC20;

    IERC20 public underlying;

    constructor(address _underlying) ERC20("LP Vault Share", "vLP") {
        underlying = IERC20(_underlying);
    }

    /// @notice Total assets
    function totalAssets() public view returns (uint256) {
        return underlying.balanceOf(address(this));
    }

    /// @notice Deposit tokens into the contract
    function deposit(uint256 assets) external returns (uint256 shares) {
        uint256 supply = totalSupply();
        if (supply == 0) {
            shares = assets;
        } else {
            shares = (assets * supply) / totalAssets();
        }
        require(shares > 0, "Zero shares");
        underlying.safeTransferFrom(msg.sender, address(this), assets);
        _mint(msg.sender, shares);
    }

    /// @notice Withdraw tokens from the contract
    function withdraw(uint256 shares) external returns (uint256 assets) {
        assets = (shares * totalAssets()) / totalSupply();
        require(assets > 0, "Zero assets");
        _burn(msg.sender, shares);
        underlying.safeTransfer(msg.sender, assets);
    }

    /// @notice Price per share
    function pricePerShare() external view returns (uint256) {
        if (totalSupply() == 0) return 1e18;
        return (totalAssets() * 1e18) / totalSupply();
    }
    
    /// @notice Preview deposit
    function previewDeposit(uint256 assets) external view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return assets;
        return (assets * supply) / totalAssets();
    }
}