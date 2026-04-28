import {
  TransferBatch as TransferBatchEvent,
  TransferSingle as TransferSingleEvent,
  ItemCrafted as ItemCraftedEvent
} from "../generated/GameItems/GameItems"
import {
  Token,
  Account,
  TokenBalance,
  Transfer,
  ItemCrafted,
  TokenType
} from "../generated/schema"
import { BigInt, Bytes, Address } from "@graphprotocol/graph-ts"

// Constants
const ZERO_BI = BigInt.fromI32(0)
const ONE_BI = BigInt.fromI32(1)
const ZERO_ADDRESS = Bytes.fromHexString("0x0000000000000000000000000000000000000000")

// Token IDs for GameItems
const GOLD_TOKEN_ID = BigInt.fromI32(0)
const WOOD_TOKEN_ID = BigInt.fromI32(1)
const IRON_TOKEN_ID = BigInt.fromI32(2)
const LEGENDARY_SWORD_TOKEN_ID = BigInt.fromI32(100)
const DRAGON_SHIELD_TOKEN_ID = BigInt.fromI32(101)

function getTokenType(tokenId: BigInt): TokenType {
  if (tokenId == GOLD_TOKEN_ID || tokenId == WOOD_TOKEN_ID || tokenId == IRON_TOKEN_ID) {
    return TokenType.FUNGIBLE
  }
  if (tokenId == LEGENDARY_SWORD_TOKEN_ID || tokenId == DRAGON_SHIELD_TOKEN_ID) {
    return TokenType.NON_FUNGIBLE
  }
  return TokenType.FUNGIBLE // Default
}

function getOrCreateAccount(address: Address, timestamp: BigInt): Account {
  let account = Account.load(address.toHex())
  if (!account) {
    account = new Account(address.toHex())
    account.address = address
    account.totalValue = BigDecimal.zero()
    account.createdAt = timestamp
    account.updatedAt = timestamp
    account.save()
  }
  return account
}

function getOrCreateToken(
  contractAddress: Address,
  tokenId: BigInt,
  timestamp: BigInt
): Token {
  let id = contractAddress.toHex().concat("-").concat(tokenId.toString())
  let token = Token.load(id)
  
  if (!token) {
    token = new Token(id)
    token.contract = contractAddress
    token.tokenId = tokenId
    token.tokenType = getTokenType(tokenId)
    token.owner = getOrCreateAccount(ZERO_ADDRESS, timestamp) // Start with zero address
    token.balance = ZERO_BI
    token.metadataURI = "https://api.example.com/metadata/".concat(tokenId.toString())
    token.totalSupply = ZERO_BI
    token.createdAt = timestamp
    token.updatedAt = timestamp
    token.save()
  }
  
  return token
}

function updateTokenBalance(
  account: Account,
  token: Token,
  newBalance: BigInt,
  timestamp: BigInt
): void {
  let balanceId = account.id.concat("-").concat(token.id)
  let tokenBalance = TokenBalance.load(balanceId)
  
  if (!tokenBalance) {
    tokenBalance = new TokenBalance(balanceId)
    tokenBalance.account = account
    tokenBalance.token = token
  }
  
  tokenBalance.balance = newBalance
  tokenBalance.lastUpdated = timestamp
  tokenBalance.save()
  
  // Update token owner and balance
  token.balance = newBalance
  token.owner = account
  token.updatedAt = timestamp
  token.save()
}

export function handleTransferBatch(event: TransferBatchEvent): void {
  let fromAddress = event.params.from
  let toAddress = event.params.to
  let operator = event.params.operator
  let tokenIds = event.params.ids
  let values = event.params.values
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create accounts
  let fromAccount = fromAddress != ZERO_ADDRESS ? getOrCreateAccount(fromAddress, timestamp) : null
  let toAccount = toAddress != ZERO_ADDRESS ? getOrCreateAccount(toAddress, timestamp) : null
  
  // Process each token transfer
  for (let i = 0; i < tokenIds.length; i++) {
    let tokenId = tokenIds[i]
    let value = values[i]
    let token = getOrCreateToken(event.address, tokenId, timestamp)
    
    // Update from account balance
    if (fromAccount) {
      let currentFromBalance = token.balance
      let newFromBalance = currentFromBalance.minus(value)
      updateTokenBalance(fromAccount, token, newFromBalance, timestamp)
    }
    
    // Update to account balance
    if (toAccount) {
      let currentToBalance = token.balance
      let newToBalance = currentToBalance.plus(value)
      updateTokenBalance(toAccount, token, newToBalance, timestamp)
    }
    
    // Update total supply for mint/burn
    if (fromAddress == ZERO_ADDRESS) {
      // Mint
      token.totalSupply = token.totalSupply.plus(value)
    } else if (toAddress == ZERO_ADDRESS) {
      // Burn
      token.totalSupply = token.totalSupply.minus(value)
    }
    token.save()
  }
  
  // Create transfer entity
  let transfer = new Transfer(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  transfer.from = fromAddress
  transfer.to = toAddress
  transfer.operator = operator
  transfer.tokenIds = tokenIds
  transfer.values = values
  transfer.transactionHash = transactionHash
  transfer.blockNumber = blockNumber
  transfer.timestamp = timestamp
  transfer.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  transfer.save()
}

export function handleTransferSingle(event: TransferSingleEvent): void {
  let fromAddress = event.params.from
  let toAddress = event.params.to
  let operator = event.params.operator
  let tokenId = event.params.id
  let value = event.params.value
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create accounts
  let fromAccount = fromAddress != ZERO_ADDRESS ? getOrCreateAccount(fromAddress, timestamp) : null
  let toAccount = toAddress != ZERO_ADDRESS ? getOrCreateAccount(toAddress, timestamp) : null
  
  // Get or create token
  let token = getOrCreateToken(event.address, tokenId, timestamp)
  
  // Update from account balance
  if (fromAccount) {
    let currentFromBalance = token.balance
    let newFromBalance = currentFromBalance.minus(value)
    updateTokenBalance(fromAccount, token, newFromBalance, timestamp)
  }
  
  // Update to account balance
  if (toAccount) {
    let currentToBalance = token.balance
    let newToBalance = currentToBalance.plus(value)
    updateTokenBalance(toAccount, token, newToBalance, timestamp)
  }
  
  // Update total supply for mint/burn
  if (fromAddress == ZERO_ADDRESS) {
    // Mint
    token.totalSupply = token.totalSupply.plus(value)
  } else if (toAddress == ZERO_ADDRESS) {
    // Burn
    token.totalSupply = token.totalSupply.minus(value)
  }
  token.save()
  
  // Create transfer entity
  let transfer = new Transfer(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  transfer.from = fromAddress
  transfer.to = toAddress
  transfer.operator = operator
  transfer.tokenIds = [tokenId]
  transfer.values = [value]
  transfer.transactionHash = transactionHash
  transfer.blockNumber = blockNumber
  transfer.timestamp = timestamp
  transfer.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  transfer.save()
}

export function handleItemCrafted(event: ItemCraftedEvent): void {
  let crafter = event.params.to
  let recipient = event.params.to
  let itemId = event.params.itemId
  let burnedResources = event.params.burnedResources
  let burnedAmounts = event.params.burnedAmounts
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create recipient account
  let recipientAccount = getOrCreateAccount(recipient, timestamp)
  
  // Get or create the crafted item token
  let craftedToken = getOrCreateToken(event.address, itemId, timestamp)
  
  // Update crafted token balance (NFTs have balance of 1)
  updateTokenBalance(recipientAccount, craftedToken, ONE_BI, timestamp)
  craftedToken.totalSupply = craftedToken.totalSupply.plus(ONE_BI)
  craftedToken.save()
  
  // Update burned resource tokens
  for (let i = 0; i < burnedResources.length; i++) {
    let resourceId = burnedResources[i]
    let burnedAmount = burnedAmounts[i]
    let resourceToken = getOrCreateToken(event.address, resourceId, timestamp)
    
    // Decrease resource token total supply (burning)
    resourceToken.totalSupply = resourceToken.totalSupply.minus(burnedAmount)
    resourceToken.save()
  }
  
  // Create item crafted entity
  let itemCrafted = new ItemCrafted(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  itemCrafted.crafter = crafter
  itemCrafted.recipient = recipient
  itemCrafted.itemId = itemId
  itemCrafted.burnedResources = burnedResources
  itemCrafted.burnedAmounts = burnedAmounts
  itemCrafted.transactionHash = transactionHash
  itemCrafted.blockNumber = blockNumber
  itemCrafted.timestamp = timestamp
  itemCrafted.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  itemCrafted.save()
}
