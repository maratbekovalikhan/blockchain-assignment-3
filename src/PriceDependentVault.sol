// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./PriceFeedConsumer.sol";

contract PriceDependentVault is ERC4626, Ownable, ReentrancyGuard {
    PriceFeedConsumer public priceFeed;
    uint256 public priceThreshold; // Minimum ETH price in USD (8 decimals)
    bool public withdrawalsEnabled;
    
    // Events
    event WithdrawalEnabled(bool enabled);
    event PriceThresholdUpdated(uint256 oldThreshold, uint256 newThreshold);
    event WithdrawalBlocked(uint256 currentPrice, uint256 threshold);
    event PriceThresholdBreached(uint256 currentPrice, uint256 threshold);
    
    // Errors
    error WithdrawalsDisabled();
    error PriceBelowThreshold(uint256 currentPrice, uint256 threshold);
    error InvalidThreshold();
    
    constructor(
        IERC20Metadata asset_,
        address initialOwner,
        address priceFeedAddress,
        uint256 _priceThreshold
    ) ERC4626(asset_) ERC20("Price-Dependent Vault Shares", "PDVS") Ownable(initialOwner) {
        require(_priceThreshold > 0, "Price threshold must be greater than 0");
        
        priceFeed = new PriceFeedConsumer(priceFeedAddress);
        priceThreshold = _priceThreshold;
        withdrawalsEnabled = true;
        
        emit WithdrawalEnabled(true);
        emit PriceThresholdUpdated(0, _priceThreshold);
    }
    
    /**
     * @dev Deposit ETH into the vault
     * @param assets Amount of ETH to deposit (in wei)
     * @param receiver Address to receive vault shares
     * @return shares Amount of vault shares minted
     */
    function deposit(uint256 assets, address receiver) 
        public 
        override 
        nonReentrant 
        returns (uint256 shares) 
    {
        return super.deposit(assets, receiver);
    }
    
    /**
     * @dev Withdraw ETH from the vault (only if price is above threshold)
     * @param assets Amount of ETH to withdraw
     * @param receiver Address to receive ETH
     * @param owner Address of the shares to burn
     * @return shares Amount of shares burned
     */
    function withdraw(uint256 assets, address receiver, address owner) 
        public 
        override 
        nonReentrant 
        returns (uint256 shares) 
    {
        if (!withdrawalsEnabled) {
            revert WithdrawalsDisabled();
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        
        if (currentPrice < priceThreshold) {
            emit WithdrawalBlocked(currentPrice, priceThreshold);
            revert PriceBelowThreshold(currentPrice, priceThreshold);
        }
        
        return super.withdraw(assets, receiver, owner);
    }
    
    /**
     * @dev Redeem vault shares for ETH (only if price is above threshold)
     * @param shares Amount of shares to redeem
     * @param receiver Address to receive ETH
     * @param owner Address of the shares to burn
     * @return assets Amount of ETH received
     */
    function redeem(uint256 shares, address receiver, address owner) 
        public 
        override 
        nonReentrant 
        returns (uint256 assets) 
    {
        if (!withdrawalsEnabled) {
            revert WithdrawalsDisabled();
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        
        if (currentPrice < priceThreshold) {
            emit WithdrawalBlocked(currentPrice, priceThreshold);
            revert PriceBelowThreshold(currentPrice, priceThreshold);
        }
        
        return super.redeem(shares, receiver, owner);
    }
    
    /**
     * @dev Emergency withdraw function that bypasses price check (owner only)
     * @param assets Amount of ETH to withdraw
     * @param receiver Address to receive ETH
     * @param owner Address of the shares to burn
     * @return shares Amount of shares burned
     */
    function emergencyWithdraw(uint256 assets, address receiver, address owner) 
        external 
        onlyOwner 
        nonReentrant 
        returns (uint256 shares) 
    {
        shares = previewWithdraw(assets);
        
        // Transfer shares from owner to this contract
        _transfer(owner, address(this), shares);
        
        // Burn shares and transfer assets
        _burn(address(this), shares);
        IERC20(asset()).transfer(receiver, assets);
        
        emit Withdraw(_msgSender(), receiver, owner, assets, shares);
    }
    
    /**
     * @dev Emergency redeem function that bypasses price check (owner only)
     * @param shares Amount of shares to redeem
     * @param receiver Address to receive ETH
     * @param owner Address of the shares to burn
     * @return assets Amount of ETH received
     */
    function emergencyRedeem(uint256 shares, address receiver, address owner) 
        external 
        onlyOwner 
        nonReentrant 
        returns (uint256 assets) 
    {
        assets = previewRedeem(shares);
        
        // Transfer shares from owner to this contract
        _transfer(owner, address(this), shares);
        
        // Burn shares and transfer assets
        _burn(address(this), shares);
        IERC20(asset()).transfer(receiver, assets);
        
        emit Withdraw(_msgSender(), receiver, owner, assets, shares);
    }
    
    /**
     * @dev Enable or disable withdrawals (owner only)
     * @param enabled Whether withdrawals should be enabled
     */
    function setWithdrawalsEnabled(bool enabled) external onlyOwner {
        withdrawalsEnabled = enabled;
        emit WithdrawalEnabled(enabled);
    }
    
    /**
     * @dev Update the price threshold (owner only)
     * @param newThreshold New price threshold in USD (8 decimals)
     */
    function setPriceThreshold(uint256 newThreshold) external onlyOwner {
        if (newThreshold == 0) {
            revert InvalidThreshold();
        }
        
        uint256 oldThreshold = priceThreshold;
        priceThreshold = newThreshold;
        emit PriceThresholdUpdated(oldThreshold, newThreshold);
    }
    
    /**
     * @dev Check if withdrawals are currently allowed
     * @return allowed True if withdrawals are allowed
     * @return currentPrice Current ETH price in USD (8 decimals)
     * @return threshold Current price threshold in USD (8 decimals)
     */
    function areWithdrawalsAllowed() external view returns (
        bool allowed, 
        uint256 currentPrice, 
        uint256 threshold
    ) {
        if (!withdrawalsEnabled) {
            return (false, 0, priceThreshold);
        }
        
        (currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        allowed = currentPrice >= priceThreshold;
        threshold = priceThreshold;
    }
    
    /**
     * @dev Get detailed price information
     * @return price Current ETH price in USD (8 decimals)
     * @return timestamp Last price update timestamp
     * @return roundId Price feed round ID
     * @return isStale Whether the price data is stale
     */
    function getPriceInfo() external view returns (
        uint256 price,
        uint256 timestamp,
        uint80 roundId,
        bool isStale
    ) {
        (price, timestamp, roundId) = priceFeed.getLatestPriceWithDetailsView();
        (isStale, ) = priceFeed.isPriceStaleView();
    }
    
    /**
     * @dev Get vault statistics including price information
     * @return totalAssets Total assets in the vault
     * @return totalSupply Total supply of vault shares
     * @return currentPrice Current ETH price in USD (8 decimals)
     * @return priceThreshold_ Current price threshold in USD (8 decimals)
     * @return withdrawalsEnabled_ Whether withdrawals are enabled
     */
    function getVaultStats() external view returns (
        uint256 totalAssets,
        uint256 totalSupply,
        uint256 currentPrice,
        uint256 priceThreshold_,
        bool withdrawalsEnabled_
    ) {
        totalAssets = super.totalAssets();
        totalSupply = this.totalSupply();
        (currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        priceThreshold_ = priceThreshold;
        withdrawalsEnabled_ = withdrawalsEnabled;
    }
    
    /**
     * @dev Preview withdrawal with price check
     * @param assets Amount of ETH to withdraw
     * @return shares Amount of shares that would be burned
     * @return canWithdraw Whether withdrawal is currently allowed
     */
    function previewWithdrawWithPriceCheck(uint256 assets) external view returns (uint256 shares, bool canWithdraw) {
        if (!withdrawalsEnabled) {
            return (0, false);
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        canWithdraw = currentPrice >= priceThreshold;
        
        if (canWithdraw) {
            shares = previewWithdraw(assets);
        } else {
            shares = 0;
        }
    }
    
    /**
     * @dev Preview redeem with price check
     * @param shares Amount of shares to redeem
     * @return assets Amount of ETH that would be received
     * @return canRedeem Whether redemption is currently allowed
     */
    function previewRedeemWithPriceCheck(uint256 shares) external view returns (uint256 assets, bool canRedeem) {
        if (!withdrawalsEnabled) {
            return (0, false);
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        canRedeem = currentPrice >= priceThreshold;
        
        if (canRedeem) {
            assets = previewRedeem(shares);
        } else {
            assets = 0;
        }
    }
    
    /**
     * @dev Get maximum withdrawable amount considering price constraints
     * @param owner Address of the share owner
     * @return maxAssets Maximum withdrawable assets
     */
    function maxWithdraw(address owner) public view override returns (uint256 maxAssets) {
        if (!withdrawalsEnabled) {
            return 0;
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        if (currentPrice < priceThreshold) {
            return 0;
        }
        
        return super.maxWithdraw(owner);
    }
    
    /**
     * @dev Get maximum redeemable shares considering price constraints
     * @param owner Address of the share owner
     * @return maxShares Maximum redeemable shares
     */
    function maxRedeem(address owner) public view override returns (uint256 maxShares) {
        if (!withdrawalsEnabled) {
            return 0;
        }
        
        (uint256 currentPrice, , ) = priceFeed.getLatestPriceWithDetailsView();
        if (currentPrice < priceThreshold) {
            return 0;
        }
        
        return super.maxRedeem(owner);
    }
}
