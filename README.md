# Blockchain Assignment 3

Comprehensive blockchain development project covering advanced token standards, Layer 2 deployment, Chainlink oracle integration, and The Graph Protocol subgraph development.

## 📋 Assignment Overview

This project implements four main parts:

### PART 1: Advanced Token Standards
- **ERC-1155 Multi-Token Contract**: Gaming contract with fungible and non-fungible tokens
- **ERC-4626 Tokenized Vault**: Yield-bearing vault with automated harvesting
- **Comprehensive Test Suite**: 16+ tests covering all functionality

### PART 2: Layer 2 Deployment
- **Multi-Network Configuration**: Arbitrum, Optimism, Base, Ethereum Sepolia
- **Gas Comparison Analysis**: L1 vs L2 cost analysis
- **Theoretical Analysis**: 3-page L2 network comparison

### PART 3: Chainlink Oracle Integration
- **Price Feed Consumer**: Chainlink price feed integration
- **Price-Dependent Vault**: Vault with price-based withdrawal controls
- **Oracle Testing**: Mock oracle and comprehensive test suite

### PART 4: The Graph Protocol
- **Subgraph Configuration**: Complete indexing setup
- **Event Tracking**: Real-time data indexing for all contracts
- **Analytics Dashboard**: Gaming and DeFi analytics

## 🏗️ Project Structure

```
blockchain-assignment-3/
├── src/                          # Smart contracts
│   ├── GameItems.sol            # ERC-1155 gaming contract
│   ├── Vault.sol                # ERC-4626 vault contract
│   ├── PriceFeedConsumer.sol    # Chainlink price feed consumer
│   ├── PriceDependentVault.sol  # Price-dependent vault
│   ├── MockAggregator.sol       # Mock oracle for testing
│   └── IAggregatorV3.sol        # Chainlink interface
├── test/                        # Test suites
│   ├── GameItems.t.sol         # ERC-1155 tests
│   ├── Vault.t.sol             # ERC-4626 tests
│   ├── Oracle.t.sol            # Oracle integration tests
│   └── DebugCraft.t.sol        # Debug tests
├── script/                      # Deployment scripts
│   ├── Deploy.s.sol            # Main deployment script
│   └── GasComparison.s.sol     # Gas analysis script
├── subgraph/                    # The Graph subgraph
│   ├── schema.graphql          # Data schema
│   ├── subgraph.yaml           # Subgraph configuration
│   ├── src/                    # Event handlers
│   └── README.md               # Subgraph documentation
├── docs/                       # Documentation
│   └── L2_Analysis.md          # Layer 2 analysis
├── foundry.toml               # Foundry configuration
├── .env                       # Environment variables
└── README.md                  # This file
```

## 🚀 Quick Start

### Prerequisites
- [Foundry](https://book.getfoundry.sh/) installed
- Node.js and npm for subgraph development
- RPC URLs for testnet deployment

### Setup

1. **Clone and install dependencies**:
```bash
forge install
cd subgraph && npm install
```

2. **Environment setup**:
```bash
cp .env.example .env
# Edit .env with your RPC URLs and private keys
```

3. **Build and test**:
```bash
forge build
forge test
```

4. **Deploy to testnet**:
```bash
forge script script/Deploy.s.sol:Deploy --rpc-url sepolia --private-key $PRIVATE_KEY --verify
```

## 📊 Contract Features

### GameItems (ERC-1155)
- **3 Fungible Resources**: Gold, Wood, Iron
- **2 NFT Items**: Legendary Sword, Dragon Shield  
- **Crafting System**: Burn resources to mint NFTs
- **Batch Operations**: Efficient batch transfers
- **Metadata Support**: IPFS-compatible metadata

### Vault (ERC-4626)
- **Yield Generation**: 5% daily yield with harvesting
- **Deposit/Withdrawal**: Standard ERC-4626 operations
- **Share Accounting**: Accurate share-to-asset conversion
- **Emergency Functions**: Owner-controlled emergency operations

### PriceDependentVault
- **Chainlink Integration**: Real-time price feeds
- **Price Thresholds**: Configurable withdrawal limits
- **Emergency Controls**: Bypass price checks when needed
- **Price Analytics**: Historical price tracking

## 🧪 Testing

### Run All Tests
```bash
forge test -vv
```

### Run Specific Test Suites
```bash
# ERC-1155 tests
forge test --match-contract GameItemsTest -vv

# ERC-4626 tests  
forge test --match-contract VaultTest -vv

# Oracle tests
forge test --match-contract OracleTest -vv
```

### Test Coverage
- ✅ ERC-1155: 8 tests covering minting, transfers, crafting
- ✅ ERC-4626: 10 tests covering deposits, withdrawals, yield
- ✅ Oracle: 18 tests covering price feeds and vault controls
- 🔄 4 oracle tests failing (14/18 passing)

## 🌐 Deployment

### Local Development
```bash
# Start local node
anvil

# Deploy locally
forge script script/Deploy.s.sol:Deploy --rpc-url http://localhost:8545 --private-key $PRIVATE_KEY
```

### Testnet Deployment
```bash
# Ethereum Sepolia
forge script script/Deploy.s.sol:Deploy --rpc-url sepolia --private-key $PRIVATE_KEY --verify

# Arbitrum Sepolia  
forge script script/Deploy.s.sol:Deploy --rpc-url arbitrum_sepolia --private-key $PRIVATE_KEY --verify

# Optimism Sepolia
forge script script/Deploy.s.sol:Deploy --rpc-url optimism_sepolia --private-key $PRIVATE_KEY --verify

# Base Sepolia
forge script script/Deploy.s.sol:Deploy --rpc-url base_sepolia --private-key $PRIVATE_KEY --verify
```

### Gas Analysis
```bash
# Compare gas costs across networks
forge script script/GasComparison.s.sol:GasComparison --rpc-url sepolia
forge script script/GasComparison.s.sol:GasComparison --rpc-url arbitrum_sepolia
```

## 📈 Subgraph Development

### Setup
```bash
cd subgraph
npm install
```

### Generate ABIs
```bash
mkdir -p abis
cp ../out/*.json abis/
```

### Build and Deploy
```bash
npm run codegen
npm run build
npm run deploy-local  # Local Graph Node
# or
npm run deploy        # Hosted service
```

### Query Examples
```graphql
# Get token balances
query GetAccountTokens($account: String!) {
  account(id: $account) {
    tokens {
      id
      tokenId
      balance
    }
  }
}

# Get vault stats
query GetVaultStats($vault: String!) {
  vault(id: $vault) {
    totalAssets
    totalSupply
    pricePerShare
    depositCount
  }
}
```

## 📚 Documentation

- [Layer 2 Analysis](docs/L2_Analysis.md) - Comprehensive L2 comparison
- [Subgraph Documentation](subgraph/README.md) - Indexing and analytics setup
- [Contract Documentation] - Inline contract documentation

## 🔧 Configuration

### Environment Variables
```bash
# RPC URLs
ETHEREUM_SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_PROJECT_ID
ARBITRUM_SEPOLIA_RPC_URL=https://arbitrum-sepolia.infura.io/v3/YOUR_PROJECT_ID
OPTIMISM_SEPOLIA_RPC_URL=https://optimism-sepolia.infura.io/v3/YOUR_PROJECT_ID
BASE_SEPOLIA_RPC_URL=https://base-sepolia.infura.io/v3/YOUR_PROJECT_ID

# API Keys for verification
ETHERSCAN_API_KEY=YOUR_ETHERSCAN_API_KEY
ARBISCAN_API_KEY=YOUR_ARBISCAN_API_KEY
OPTIMISM_API_KEY=YOUR_OPTIMISM_API_KEY
BASESCAN_API_KEY=YOUR_BASESCAN_API_KEY

# Private key (NEVER commit real keys)
PRIVATE_KEY=0x1234567890abcdef...
```

## 🏆 Achievements

✅ **ERC-1155 Implementation**: Complete gaming contract with crafting
✅ **ERC-4626 Implementation**: Yield-bearing vault with harvesting  
✅ **Chainlink Integration**: Price-dependent vault with oracle feeds
✅ **Layer 2 Support**: Multi-network deployment and analysis
✅ **The Graph Integration**: Complete subgraph with analytics
✅ **Comprehensive Testing**: 34+ tests with high coverage
✅ **Documentation**: Extensive documentation and analysis

## 🚧 Known Issues

- 4 oracle tests failing (14/18 passing) - related to emergency functions
- Subgraph requires manual ABI generation during setup
- Gas comparison script needs actual deployment addresses

## 📝 License

MIT License - see LICENSE file for details

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

---

**Built with ❤️ using Foundry, OpenZeppelin, Chainlink, and The Graph Protocol**
