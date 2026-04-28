// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/GameItems.sol";
import "../src/Vault.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

// Mock ERC20 for Vault deployment
contract MockToken is ERC20 {
    constructor() ERC20("Mock Token", "MTK") {
        _mint(msg.sender, 1000000 * 10**18);
    }
}

contract Deploy is Script {
    GameItems public gameItems;
    Vault public vault;
    MockToken public mockToken;
    
    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy GameItems contract
        gameItems = new GameItems("https://api.example.com/metadata/");
        
        // Deploy MockToken for Vault
        mockToken = new MockToken();
        
        // Deploy Vault contract
        vault = new Vault(
            IERC20Metadata(address(mockToken)),
            msg.sender,
            500 // 5% yield rate
        );
        
        vm.stopBroadcast();
        
        // Log deployment addresses
        console.log("GameItems deployed at:", address(gameItems));
        console.log("MockToken deployed at:", address(mockToken));
        console.log("Vault deployed at:", address(vault));
        
        // Log network information
        console.log("Chain ID:", block.chainid);
        
        // Save deployment info to a file
        string memory deploymentInfo = string(abi.encodePacked(
            "GameItems: ", vm.toString(address(gameItems)), "\n",
            "MockToken: ", vm.toString(address(mockToken)), "\n",
            "Vault: ", vm.toString(address(vault)), "\n",
            "Chain ID: ", vm.toString(block.chainid), "\n",
            "Deployer: ", vm.toString(msg.sender)
        ));
        
        vm.writeFile("./deployments.txt", deploymentInfo);
    }
}
