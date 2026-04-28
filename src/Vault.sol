// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

// Interface for mintable tokens (for testing purposes)
interface IMintableERC20 {
    function mint(address to, uint256 amount) external;
}

contract Vault is ERC4626, Ownable {
    uint256 private _yieldRate; // Yield rate in basis points (10000 = 100%)
    uint256 private _lastHarvestTime;
    uint256 private constant YIELD_INTERVAL = 1 days; // Yield accrues daily
    
    event Harvest(uint256 yieldAmount, uint256 newTotalAssets);
    event YieldRateUpdated(uint256 oldRate, uint256 newRate);
    
    constructor(
        IERC20Metadata asset_,
        address initialOwner,
        uint256 initialYieldRate
    ) ERC4626(asset_) ERC20("Vault Shares", "VS") Ownable(initialOwner) {
        require(initialYieldRate <= 10000, "Yield rate cannot exceed 100%");
        _yieldRate = initialYieldRate;
        _lastHarvestTime = block.timestamp;
    }
    
    function deposit(uint256 assets, address receiver) public override returns (uint256 shares) {
        // Harvest any pending yield before deposit
        _harvestYield();
        
        return super.deposit(assets, receiver);
    }
    
    function mint(uint256 shares, address receiver) public override returns (uint256 assets) {
        // Harvest any pending yield before mint
        _harvestYield();
        
        return super.mint(shares, receiver);
    }
    
    function withdraw(uint256 assets, address receiver, address owner) public override returns (uint256 shares) {
        // Harvest any pending yield before withdrawal
        _harvestYield();
        
        return super.withdraw(assets, receiver, owner);
    }
    
    function redeem(uint256 shares, address receiver, address owner) public override returns (uint256 assets) {
        // Harvest any pending yield before redemption
        _harvestYield();
        
        return super.redeem(shares, receiver, owner);
    }
    
    function harvest() external onlyOwner {
        _harvestYield();
    }
    
    function _harvestYield() internal {
        if (block.timestamp >= _lastHarvestTime + YIELD_INTERVAL) {
            uint256 timePassed = block.timestamp - _lastHarvestTime;
            uint256 intervals = timePassed / YIELD_INTERVAL;
            
            if (intervals > 0 && super.totalAssets() > 0) {
                uint256 yieldAmount = (super.totalAssets() * _yieldRate * intervals) / 10000;
                
                // For simulation, we need to actually get the yield tokens
                // In a real implementation, this would come from yield-generating activities
                // For testing, we'll mint the yield to the vault using the mock token
                address assetAddress = address(asset());
                IMintableERC20(assetAddress).mint(address(this), yieldAmount);
                
                _lastHarvestTime += intervals * YIELD_INTERVAL;
                
                emit Harvest(yieldAmount, totalAssets());
            }
        }
    }
    
    function setYieldRate(uint256 newYieldRate) external onlyOwner {
        require(newYieldRate <= 10000, "Yield rate cannot exceed 100%");
        uint256 oldRate = _yieldRate;
        _yieldRate = newYieldRate;
        emit YieldRateUpdated(oldRate, newYieldRate);
    }
    
    function yieldRate() external view returns (uint256) {
        return _yieldRate;
    }
    
    function lastHarvestTime() external view returns (uint256) {
        return _lastHarvestTime;
    }
    
    function previewYield() external view returns (uint256) {
        if (block.timestamp < _lastHarvestTime + YIELD_INTERVAL) {
            return 0;
        }
        
        uint256 timePassed = block.timestamp - _lastHarvestTime;
        uint256 intervals = timePassed / YIELD_INTERVAL;
        
        if (intervals == 0 || totalAssets() == 0) {
            return 0;
        }
        
        return (totalAssets() * _yieldRate * intervals) / 10000;
    }
    
    function totalAssets() public view override returns (uint256) {
        uint256 currentAssets = super.totalAssets();
        
        // Add pending yield to total assets for accurate preview
        uint256 pendingYield = _previewPendingYield();
        return currentAssets + pendingYield;
    }
    
    function _previewPendingYield() internal view returns (uint256) {
        if (block.timestamp < _lastHarvestTime + YIELD_INTERVAL) {
            return 0;
        }
        
        uint256 timePassed = block.timestamp - _lastHarvestTime;
        uint256 intervals = timePassed / YIELD_INTERVAL;
        
        if (intervals == 0 || super.totalAssets() == 0) {
            return 0;
        }
        
        return (super.totalAssets() * _yieldRate * intervals) / 10000;
    }
    
    // Override convert functions to account for pending yield
    function convertToShares(uint256 assets) public view override returns (uint256) {
        uint256 totalAssetsWithYield = totalAssets();
        if (totalSupply() == 0) {
            return assets;
        }
        return (assets * totalSupply()) / totalAssetsWithYield;
    }
    
    function convertToAssets(uint256 shares) public view override returns (uint256) {
        uint256 totalAssetsWithYield = totalAssets();
        if (totalSupply() == 0) {
            return shares;
        }
        return (shares * totalAssetsWithYield) / totalSupply();
    }
    
    function maxDeposit(address receiver) public view override returns (uint256) {
        return type(uint256).max;
    }
    
    function maxMint(address receiver) public view override returns (uint256) {
        return type(uint256).max;
    }
    
    function maxWithdraw(address owner) public view override returns (uint256) {
        return convertToAssets(balanceOf(owner));
    }
    
    function maxRedeem(address owner) public view override returns (uint256) {
        return balanceOf(owner);
    }
}
