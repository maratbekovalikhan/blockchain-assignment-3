// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/GameItems.sol";
import "../src/Vault.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockToken is ERC20 {
    constructor() ERC20("Mock Token", "MTK") {
        _mint(msg.sender, 1000000 * 10**18);
    }
}

contract GasComparison is Script {
    GameItems public gameItems;
    Vault public vault;
    MockToken public mockToken;
    
    struct GasUsage {
        string operation;
        uint256 gasUsed;
        uint256 timestamp;
    }
    
    GasUsage[] public gasUsages;
    
    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy contracts
        gameItems = new GameItems("https://api.example.com/metadata/");
        mockToken = new MockToken();
        vault = new Vault(
            IERC20Metadata(address(mockToken)),
            msg.sender,
            500
        );
        
        vm.stopBroadcast();
        
        console.log("Contracts deployed on Chain ID:", block.chainid);
        console.log("GameItems:", address(gameItems));
        console.log("Vault:", address(vault));
        
        // Test gas usage for various operations
        testGameItemsGasUsage();
        testVaultGasUsage();
        
        // Print results
        printGasComparison();
        
        // Save results to file
        saveGasResults();
    }
    
    function testGameItemsGasUsage() internal {
        uint256 gasStart;
        
        // Test mint
        gasStart = gasleft();
        gameItems.mint(msg.sender, gameItems.GOLD(), 100, "");
        recordGasUsage("GameItems.mint", gasStart - gasleft());
        
        // Test mintBatch
        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        ids[0] = gameItems.GOLD();
        ids[1] = gameItems.WOOD();
        ids[2] = gameItems.IRON();
        amounts[0] = 100;
        amounts[1] = 200;
        amounts[2] = 150;
        
        gasStart = gasleft();
        gameItems.mintBatch(msg.sender, ids, amounts, "");
        recordGasUsage("GameItems.mintBatch", gasStart - gasleft());
        
        // Test safeTransferFrom
        gameItems.setApprovalForAll(address(this), true);
        gasStart = gasleft();
        gameItems.safeTransferFrom(msg.sender, address(this), gameItems.GOLD(), 50, "");
        recordGasUsage("GameItems.safeTransferFrom", gasStart - gasleft());
        
        // Test craftItem (if user has enough resources)
        // Mint required resources first
        gameItems.mint(msg.sender, gameItems.GOLD(), 100, "");
        gameItems.mint(msg.sender, gameItems.WOOD(), 50, "");
        gameItems.mint(msg.sender, gameItems.IRON(), 25, "");
        
        gasStart = gasleft();
        gameItems.craftItem(msg.sender, gameItems.LEGENDARY_SWORD());
        recordGasUsage("GameItems.craftItem", gasStart - gasleft());
    }
    
    function testVaultGasUsage() internal {
        uint256 gasStart;
        uint256 depositAmount = 100 * 10**18;
        
        // Approve vault to spend tokens
        mockToken.approve(address(vault), depositAmount * 2);
        
        // Test deposit
        gasStart = gasleft();
        vault.deposit(depositAmount, msg.sender);
        recordGasUsage("Vault.deposit", gasStart - gasleft());
        
        // Test mint
        gasStart = gasleft();
        vault.mint(50 * 10**18, msg.sender);
        recordGasUsage("Vault.mint", gasStart - gasleft());
        
        // Test withdraw
        gasStart = gasleft();
        vault.withdraw(50 * 10**18, msg.sender, msg.sender);
        recordGasUsage("Vault.withdraw", gasStart - gasleft());
        
        // Test redeem
        gasStart = gasleft();
        vault.redeem(25 * 10**18, msg.sender, msg.sender);
        recordGasUsage("Vault.redeem", gasStart - gasleft());
        
        // Test harvest
        vm.warp(block.timestamp + 2 days);
        gasStart = gasleft();
        vault.harvest();
        recordGasUsage("Vault.harvest", gasStart - gasleft());
    }
    
    function recordGasUsage(string memory operation, uint256 gasUsed) internal {
        gasUsages.push(GasUsage({
            operation: operation,
            gasUsed: gasUsed,
            timestamp: block.timestamp
        }));
        
        console.log(operation, "gas used:", gasUsed);
    }
    
    function printGasComparison() internal {
        console.log("\n=== GAS USAGE COMPARISON ===");
        console.log("Chain ID:", block.chainid);
        console.log("Network:", getNetworkName());
        console.log("Timestamp:", block.timestamp);
        console.log("");
        
        for (uint256 i = 0; i < gasUsages.length; i++) {
            console.log(
                gasUsages[i].operation,
                ":",
                gasUsages[i].gasUsed,
                "gas"
            );
        }
    }
    
    function saveGasResults() internal {
        string memory results = "Gas Usage Results\n";
        results = string(abi.encodePacked(
            results, "Chain ID: ", vm.toString(block.chainid), "\n"));
        results = string(abi.encodePacked(
            results, "Network: ", getNetworkName(), "\n"));
        results = string(abi.encodePacked(
            results, "Timestamp: ", vm.toString(block.timestamp), "\n\n"));
        
        for (uint256 i = 0; i < gasUsages.length; i++) {
            results = string(abi.encodePacked(
                results,
                gasUsages[i].operation,
                ": ",
                vm.toString(gasUsages[i].gasUsed),
                " gas\n"
            ));
        }
        
        string memory filename = string(abi.encodePacked(
            "./gas_results_", getNetworkName(), ".txt"
        ));
        vm.writeFile(filename, results);
        
        console.log("Gas results saved to:", filename);
    }
    
    function getNetworkName() internal view returns (string memory) {
        if (block.chainid == 11155111) return "ethereum_sepolia";
        if (block.chainid == 421614) return "arbitrum_sepolia";
        if (block.chainid == 11155420) return "optimism_sepolia";
        if (block.chainid == 84532) return "base_sepolia";
        return "unknown";
    }
}
