// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/token/ERC1155/extensions/ERC1155Supply.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract GameItems is ERC1155Supply, Ownable {
    using Strings for uint256;
    
    // Token IDs for fungible resources
    uint256 public constant GOLD = 0;
    uint256 public constant WOOD = 1;
    uint256 public constant IRON = 2;
    
    // Token IDs for non-fungible items
    uint256 public constant LEGENDARY_SWORD = 100;
    uint256 public constant DRAGON_SHIELD = 101;
    
    // Crafting requirements
    mapping(uint256 => mapping(uint256 => uint256)) public craftingRequirements;
    
    // Metadata URI
    string private _baseTokenURI;
    
    event ItemCrafted(address indexed to, uint256 indexed itemId, uint256[] burnedResources, uint256[] burnedAmounts);
    
    constructor(string memory baseTokenURI) ERC1155(baseTokenURI) Ownable(msg.sender) {
        _baseTokenURI = baseTokenURI;
        
        // Set up crafting requirements for Legendary Sword (100)
        // Requires: 100 Gold, 50 Wood, 25 Iron
        craftingRequirements[LEGENDARY_SWORD][GOLD] = 100;
        craftingRequirements[LEGENDARY_SWORD][WOOD] = 50;
        craftingRequirements[LEGENDARY_SWORD][IRON] = 25;
        
        // Set up crafting requirements for Dragon Shield (101)
        // Requires: 150 Iron, 75 Wood, 10 Gold
        craftingRequirements[DRAGON_SHIELD][IRON] = 150;
        craftingRequirements[DRAGON_SHIELD][WOOD] = 75;
        craftingRequirements[DRAGON_SHIELD][GOLD] = 10;
    }
    
    function mint(address to, uint256 id, uint256 amount, bytes memory data) public onlyOwner {
        _mint(to, id, amount, data);
    }
    
    function mintBatch(address to, uint256[] memory ids, uint256[] memory amounts, bytes memory data) public onlyOwner {
        _mintBatch(to, ids, amounts, data);
    }
    
    function craftItem(address to, uint256 itemId) external {
        require(itemId == LEGENDARY_SWORD || itemId == DRAGON_SHIELD, "Invalid item");
        require(totalSupply(itemId) == 0, "NFT already minted");
        
        // Get required resources - use fixed arrays for known resources
        uint256[] memory requiredResourceIds = new uint256[](3);
        uint256[] memory requiredAmounts = new uint256[](3);
        uint256 resourceCount = 0;
        
        // Check each known resource type
        if(craftingRequirements[itemId][GOLD] > 0) {
            requiredResourceIds[resourceCount] = GOLD;
            requiredAmounts[resourceCount] = craftingRequirements[itemId][GOLD];
            resourceCount++;
        }
        if(craftingRequirements[itemId][WOOD] > 0) {
            requiredResourceIds[resourceCount] = WOOD;
            requiredAmounts[resourceCount] = craftingRequirements[itemId][WOOD];
            resourceCount++;
        }
        if(craftingRequirements[itemId][IRON] > 0) {
            requiredResourceIds[resourceCount] = IRON;
            requiredAmounts[resourceCount] = craftingRequirements[itemId][IRON];
            resourceCount++;
        }
        
        // Resize arrays to actual count
        uint256[] memory finalResourceIds = new uint256[](resourceCount);
        uint256[] memory finalAmounts = new uint256[](resourceCount);
        for(uint256 i = 0; i < resourceCount; i++) {
            finalResourceIds[i] = requiredResourceIds[i];
            finalAmounts[i] = requiredAmounts[i];
        }
        
        // Check if user has enough resources (check 'to' parameter)
        for(uint256 i = 0; i < resourceCount; i++) {
            uint256 userBalance = balanceOf(to, finalResourceIds[i]);
            if(userBalance < finalAmounts[i]) {
                revert("Insufficient resources");
            }
        }
        
        // Burn the resources from recipient
        _burnBatch(to, finalResourceIds, finalAmounts);
        
        // Mint the NFT to recipient
        _mint(to, itemId, 1, "");
        
        emit ItemCrafted(to, itemId, finalResourceIds, finalAmounts);
    }
    
    function uri(uint256 tokenId) public view override returns (string memory) {
        require(exists(tokenId), "URI: nonexistent token");
        
        return bytes(_baseTokenURI).length > 0 
            ? string(abi.encodePacked(_baseTokenURI, tokenId.toString()))
            : "";
    }
    
    function setBaseURI(string memory baseTokenURI) external onlyOwner {
        _baseTokenURI = baseTokenURI;
    }
}
