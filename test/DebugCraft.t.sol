// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/GameItems.sol";
import "@openzeppelin/contracts/token/ERC1155/IERC1155Receiver.sol";

contract DebugCraftTest is Test, IERC1155Receiver {
    GameItems public gameItems;
    address public user1;
    
    function setUp() public {
        user1 = address(0x1);
        gameItems = new GameItems("https://api.example.com/metadata/");
    }
    
    function testDebugCraft() public {
        // Debug: print addresses
        console.log("user1 address:", uint256(uint160(user1)));
        console.log("this address:", uint256(uint160(address(this))));
        
        // Mint resources to this contract (test contract)
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        
        amounts[0] = 100;
        amounts[1] = 50;
        amounts[2] = 25;
        
        gameItems.mintBatch(address(this), ids, amounts, "");
        
        // Check balances
        assertEq(gameItems.balanceOf(address(this), gameItems.GOLD()), 100);
        assertEq(gameItems.balanceOf(address(this), gameItems.WOOD()), 50);
        assertEq(gameItems.balanceOf(address(this), gameItems.IRON()), 25);
        
        // Try to craft (this contract calls craftItem)
        gameItems.craftItem(address(this), gameItems.LEGENDARY_SWORD());
    }
    
    function onERC1155Received(
        address operator,
        address from,
        uint256 id,
        uint256 value,
        bytes calldata data
    ) external override returns (bytes4) {
        return this.onERC1155Received.selector;
    }
    
    function onERC1155BatchReceived(
        address operator,
        address from,
        uint256[] calldata ids,
        uint256[] calldata values,
        bytes calldata data
    ) external override returns (bytes4) {
        return this.onERC1155BatchReceived.selector;
    }
    
    function supportsInterface(bytes4 interfaceId) external view override returns (bool) {
        return interfaceId == type(IERC1155Receiver).interfaceId;
    }
}
