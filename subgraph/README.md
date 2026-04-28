# Blockchain Assignment Subgraph

This subgraph tracks all events from the blockchain assignment contracts including:
- GameItems (ERC-1155) gaming contract
- Vault (ERC-4626) tokenized vault contract  
- PriceDependentVault with Chainlink oracle integration

## Setup

1. Install dependencies:
```bash
cd subgraph
npm install
```

2. Generate contract ABIs:
```bash
# Copy ABI files from the compiled contracts
mkdir -p abis
cp ../out/GameItems.sol/GameItems.json abis/
cp ../out/Vault.sol/Vault.json abis/
cp ../out/PriceDependentVault.sol/PriceDependentVault.json abis/
```

3. Generate types:
```bash
npm run codegen
```

4. Build the subgraph:
```bash
npm run build
```

## Deployment

### Local Development
```bash
# Start local Graph Node
npm run deploy-local
```

### Hosted Service
```bash
# Deploy to Graph Protocol hosted service
npm run deploy
```

## Schema Overview

### GameItems Tracking
- **Token**: Individual tokens with balances and metadata
- **Account**: User accounts with token holdings
- **Transfer**: All transfer events (single and batch)
- **ItemCrafted**: Crafting events with burned resources

### Vault Tracking  
- **Vault**: Vault contract state and statistics
- **VaultShare**: User vault share balances
- **Deposit/Withdrawal**: All deposit and withdrawal events
- **Harvest**: Yield harvesting events

### PriceDependentVault Tracking
- **PriceDependentVault**: Enhanced vault with price-dependent controls
- **PriceThreshold**: Threshold update events
- **WithdrawalBlocked**: Blocked withdrawal attempts
- **PriceThresholdBreached**: Price threshold breach events

### Aggregations
- **DailyVaultStats**: Daily vault performance metrics
- **DailyGameItemsStats**: Daily gaming activity metrics
- **GlobalStats**: Network-wide statistics

## Query Examples

### Get Token Balances for Account
```graphql
query GetAccountTokens($account: String!) {
  account(id: $account) {
    id
    address
    tokens {
      id
      tokenId
      tokenType
      balance
      metadataURI
    }
    totalValue
  }
}
```

### Get Vault Statistics
```graphql
query GetVaultStats($vault: String!) {
  vault(id: $vault) {
    id
    name
    totalAssets
    totalSupply
    pricePerShare
    depositCount
    withdrawalCount
    yieldRate
    lastHarvestTime
  }
}
```

### Get Recent Crafting Activity
```graphql
query GetRecentCrafting($limit: Int!) {
  itemCrafteds(first: $limit, orderBy: timestamp, orderDirection: desc) {
    id
    crafter
    recipient
    itemId
    burnedResources
    burnedAmounts
    timestamp
    transactionHash
  }
}
```

### Get Daily Vault Performance
```graphql
query GetDailyVaultStats($vault: String!, $date: String!) {
  dailyVaultStats(id: $vault + "-" + $date) {
    id
    vault
    date
    dailyDeposits
    dailyWithdrawals
    dailyYield
    depositCount
    withdrawalCount
    totalAssets
    pricePerShare
  }
}
```

## Features

### Real-time Updates
- All contract events are indexed in real-time
- Support for multiple contract deployments via templates

### Price Oracle Integration
- Chainlink price feed tracking
- Price threshold monitoring
- Withdrawal blocking events

### Gaming Analytics
- Resource tracking and crafting analytics
- NFT ownership and transfer history
- Token supply and circulation metrics

### DeFi Analytics
- Vault performance metrics
- Yield farming statistics
- Deposit/withdrawal patterns

### Data Aggregations
- Daily performance summaries
- User activity metrics
- Cross-contract analytics

## Architecture

### Event Handlers
- **gameItems.ts**: Handles ERC-1155 gaming contract events
- **vault.ts**: Handles ERC-4626 vault contract events  
- **priceDependentVault.ts**: Handles price-dependent vault events

### Data Models
- Comprehensive entity relationships
- Efficient indexing strategies
- Optimized query patterns

### Templates
- Dynamic contract deployment support
- Scalable multi-contract architecture

## Development Notes

### Performance Considerations
- Indexed fields for efficient queries
- Pagination support for large datasets
- Optimized entity relationships

### Data Integrity
- Event-based consistency
- Atomic state updates
- Error handling for malformed events

### Extensibility
- Template-based architecture
- Modular event handlers
- Configurable schema extensions
