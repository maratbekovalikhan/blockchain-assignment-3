// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/GameItems.sol";

contract GameItemsTest is Test {
    GameItems public gameItems;
    address public owner;
    address public user1;
    address public user2;
    
    event ItemCrafted(address indexed to, uint256 indexed itemId, uint256[] burnedResources, uint256[] burnedAmounts);
    
    function setUp() public {
        owner = address(this);
        user1 = address(0x1);
        user2 = address(0x2);
        
        gameItems = new GameItems("https://api.example.com/metadata/");
    }
    
    function testMintFungibleTokens() public {
        uint256 amount = 1000;
        gameItems.mint(user1, gameItems.GOLD(), amount, "");
        
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), amount);
        assertTrue(gameItems.exists(gameItems.GOLD()));
    }
    
    function testMintNFT() public {
        gameItems.mint(user1, gameItems.LEGENDARY_SWORD(), 1, "");
        
        assertEq(gameItems.balanceOf(user1, gameItems.LEGENDARY_SWORD()), 1);
        assertTrue(gameItems.exists(gameItems.LEGENDARY_SWORD()));
    }
    
    function testMintBatch() public {
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        
        amounts[0] = 100;
        amounts[1] = 200;
        amounts[2] = 150;
        
        gameItems.mintBatch(user1, ids, amounts, "");
        
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 100);
        assertEq(gameItems.balanceOf(user1, gameItems.WOOD()), 200);
        assertEq(gameItems.balanceOf(user1, gameItems.IRON()), 150);
    }
    
    function testSafeTransferFrom() public {
        gameItems.mint(user1, gameItems.GOLD(), 100, "");
        
        vm.prank(user1);
        gameItems.setApprovalForAll(address(this), true);
        
        gameItems.safeTransferFrom(user1, user2, gameItems.GOLD(), 50, "");
        
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 50);
        assertEq(gameItems.balanceOf(user2, gameItems.GOLD()), 50);
    }
    
    function testSafeBatchTransferFrom() public {
        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](2);
        
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        amounts[0] = 100;
        amounts[1] = 200;
        
        gameItems.mintBatch(user1, ids, amounts, "");
        
        vm.prank(user1);
        gameItems.setApprovalForAll(address(this), true);
        
        uint256[] memory transferAmounts = new uint256[](2);
        transferAmounts[0] = 30;
        transferAmounts[1] = 50;
        
        gameItems.safeBatchTransferFrom(user1, user2, ids, transferAmounts, "");
        
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 70);
        assertEq(gameItems.balanceOf(user1, gameItems.WOOD()), 150);
        assertEq(gameItems.balanceOf(user2, gameItems.GOLD()), 30);
        assertEq(gameItems.balanceOf(user2, gameItems.WOOD()), 50);
    }
    
    function testCraftLegendarySword() public {
        // Mint required resources for user1
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        
        amounts[0] = 100;  // Required: 100
        amounts[1] = 50;   // Required: 50
        amounts[2] = 25;   // Required: 25
        
        gameItems.mintBatch(user1, ids, amounts, "");
        
        // Craft the sword
        vm.prank(user1);
        gameItems.craftItem(user1, gameItems.LEGENDARY_SWORD());
        
        // Check that NFT was minted
        assertEq(gameItems.balanceOf(user1, gameItems.LEGENDARY_SWORD()), 1);
        assertTrue(gameItems.exists(gameItems.LEGENDARY_SWORD()));
        
        // Check that resources were burned
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 0);
        assertEq(gameItems.balanceOf(user1, gameItems.WOOD()), 0);
        assertEq(gameItems.balanceOf(user1, gameItems.IRON()), 0);
    }
    
    function testCraftDragonShield() public {
        // Mint required resources for user1
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        
        amounts[0] = 10;   // Required: 10
        amounts[1] = 75;   // Required: 75
        amounts[2] = 150;  // Required: 150
        
        gameItems.mintBatch(user1, ids, amounts, "");
        
        // Craft the shield
        vm.prank(user1);
        gameItems.craftItem(user1, gameItems.DRAGON_SHIELD());
        
        // Check that NFT was minted
        assertEq(gameItems.balanceOf(user1, gameItems.DRAGON_SHIELD()), 1);
        assertTrue(gameItems.exists(gameItems.DRAGON_SHIELD()));
        
        // Check that resources were burned
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 0);
        assertEq(gameItems.balanceOf(user1, gameItems.WOOD()), 0);
        assertEq(gameItems.balanceOf(user1, gameItems.IRON()), 0);
    }
    
    function testCraftItemInsufficientResources() public {
        // Mint insufficient resources
        gameItems.mint(user1, gameItems.GOLD(), 50, ""); // Need 100
        
        // Should fail to craft
        vm.prank(user1);
        vm.expectRevert("Insufficient resources");
        gameItems.craftItem(user1, gameItems.LEGENDARY_SWORD());
    }
    
    function testCraftItemAlreadyMinted() public {
        // Craft first sword
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        amounts[0] = 100;
        amounts[1] = 50;
        amounts[2] = 25;
        gameItems.mintBatch(user1, ids, amounts, "");
        
        vm.prank(user1);
        gameItems.craftItem(user1, gameItems.LEGENDARY_SWORD());
        
        // Try to craft again - should fail
        gameItems.mintBatch(user1, ids, amounts, "");
        vm.expectRevert("NFT already minted");
        vm.prank(user1);
        gameItems.craftItem(user1, gameItems.LEGENDARY_SWORD());
    }
    
    function testURI() public {
        gameItems.mint(user1, gameItems.GOLD(), 100, "");
        
        string memory expectedURI = "https://api.example.com/metadata/0";
        assertEq(gameItems.uri(gameItems.GOLD()), expectedURI);
    }
    
    function testURINonExistentToken() public {
        vm.expectRevert("URI: nonexistent token");
        gameItems.uri(999);
    }
    
    function testBalanceChecks() public {
        // Test initial balances
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 0);
        assertEq(gameItems.balanceOf(user2, gameItems.GOLD()), 0);
        
        // Test after minting
        gameItems.mint(user1, gameItems.GOLD(), 100, "");
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 100);
        assertEq(gameItems.balanceOf(user2, gameItems.GOLD()), 0);
        
        // Test after transfer
        vm.prank(user1);
        gameItems.setApprovalForAll(address(this), true);
        
        gameItems.safeTransferFrom(user1, user2, gameItems.GOLD(), 30, "");
        assertEq(gameItems.balanceOf(user1, gameItems.GOLD()), 70);
        assertEq(gameItems.balanceOf(user2, gameItems.GOLD()), 30);
    }
}
