// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/Vault.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20 {
    constructor() ERC20("Mock Token", "MTK") {
        _mint(msg.sender, 1000000 * 10**18);
    }
    
    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract VaultTest is Test {
    Vault public vault;
    MockERC20 public asset;
    address public owner;
    address public user1;
    address public user2;
    
    function setUp() public {
        owner = address(this);
        user1 = address(0x1);
        user2 = address(0x2);
        
        asset = new MockERC20();
        vault = new Vault(asset, owner, 500); // 5% yield rate
        
        // Transfer some tokens to users for testing
        asset.transfer(user1, 1000 * 10**18);
        asset.transfer(user2, 500 * 10**18);
    }
    
    function testDeposit() public {
        uint256 depositAmount = 100 * 10**18;
        
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        
        vm.prank(user1);
        uint256 shares = vault.deposit(depositAmount, user1);
        
        assertEq(vault.balanceOf(user1), shares);
        assertEq(asset.balanceOf(address(vault)), depositAmount);
        assertEq(asset.balanceOf(user1), 900 * 10**18); // 1000 - 100
    }
    
    function testWithdraw() public {
        // First deposit
        uint256 depositAmount = 100 * 10**18;
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        vm.prank(user1);
        uint256 shares = vault.deposit(depositAmount, user1);
        
        // Then withdraw
        uint256 withdrawAmount = 50 * 10**18;
        vm.prank(user1);
        uint256 redeemedShares = vault.withdraw(withdrawAmount, user1, user1);
        
        assertEq(vault.balanceOf(user1), shares - redeemedShares);
        assertEq(asset.balanceOf(user1), 950 * 10**18); // 900 + 50
    }
    
    function testMint() public {
        uint256 sharesAmount = 100 * 10**18;
        uint256 requiredAssets = vault.previewMint(sharesAmount);
        
        vm.prank(user1);
        asset.approve(address(vault), requiredAssets);
        
        vm.prank(user1);
        uint256 assetsUsed = vault.mint(sharesAmount, user1);
        
        assertEq(vault.balanceOf(user1), sharesAmount);
        assertEq(assetsUsed, requiredAssets);
    }
    
    function testRedeem() public {
        // First deposit
        uint256 depositAmount = 100 * 10**18;
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        vm.prank(user1);
        uint256 shares = vault.deposit(depositAmount, user1);
        
        // Then redeem
        uint256 redeemShares = 50 * 10**18;
        vm.prank(user1);
        uint256 assetsReceived = vault.redeem(redeemShares, user1, user1);
        
        assertEq(vault.balanceOf(user1), shares - redeemShares);
        assertEq(asset.balanceOf(user1), 900 * 10**18 + assetsReceived);
    }
    
    function testSharePriceAfterHarvest() public {
        // Initial deposit
        uint256 depositAmount = 100 * 10**18;
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        vm.prank(user1);
        uint256 initialShares = vault.deposit(depositAmount, user1);
        
        // Fast forward time and harvest
        vm.warp(block.timestamp + 2 days);
        vault.harvest();
        
        // Check that share price increased
        uint256 assetsPerShare = vault.convertToAssets(1 * 10**18);
        uint256 initialAssetsPerShare = depositAmount * 1 * 10**18 / initialShares;
        
        assertTrue(assetsPerShare > initialAssetsPerShare);
    }
    
    function testYieldRateUpdate() public {
        uint256 newRate = 1000; // 10%
        
        vault.setYieldRate(newRate);
        assertEq(vault.yieldRate(), newRate);
    }
    
    function testPreviewYield() public {
        // Deposit some assets
        uint256 depositAmount = 100 * 10**18;
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        vm.prank(user1);
        vault.deposit(depositAmount, user1);
        
        // Fast forward time
        vm.warp(block.timestamp + 2 days);
        
        uint256 pendingYield = vault.previewYield();
        assertTrue(pendingYield > 0);
    }
    
    function testConvertToSharesAndAssets() public {
        uint256 assets = 100 * 10**18;
        uint256 shares = vault.convertToShares(assets);
        uint256 convertedAssets = vault.convertToAssets(shares);
        
        assertEq(convertedAssets, assets);
    }
    
    function testEdgeCases() public {
        // Test with zero assets
        assertEq(vault.convertToShares(0), 0);
        assertEq(vault.convertToAssets(0), 0);
        
        // Test with zero total supply
        assertEq(vault.totalSupply(), 0);
        assertEq(vault.convertToShares(100 * 10**18), 100 * 10**18);
        assertEq(vault.convertToAssets(100 * 10**18), 100 * 10**18);
    }
    
    function testMaxFunctions() public {
        // Test max deposit
        assertEq(vault.maxDeposit(user1), type(uint256).max);
        
        // Test max mint
        assertEq(vault.maxMint(user1), type(uint256).max);
        
        // After deposit, test max withdraw/redeem
        uint256 depositAmount = 100 * 10**18;
        vm.prank(user1);
        asset.approve(address(vault), depositAmount);
        vm.prank(user1);
        uint256 shares = vault.deposit(depositAmount, user1);
        
        assertEq(vault.maxWithdraw(user1), vault.convertToAssets(shares));
        assertEq(vault.maxRedeem(user1), shares);
    }
}
