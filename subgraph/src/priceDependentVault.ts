import {
  WithdrawalBlocked as WithdrawalBlockedEvent,
  PriceThresholdUpdated as PriceThresholdUpdatedEvent,
  WithdrawalEnabled as WithdrawalEnabledEvent,
  PriceThresholdBreached as PriceThresholdBreachedEvent
} from "../generated/PriceDependentVault/PriceDependentVault"
import {
  PriceDependentVault,
  PriceThreshold,
  WithdrawalBlocked,
  PriceThresholdBreached,
  Account
} from "../generated/schema"
import { BigInt, Bytes, Address, BigDecimal } from "@graphprotocol/graph-ts"

// Constants
const ZERO_BI = BigInt.fromI32(0)
const ONE_BI = BigInt.fromI32(1)
const ZERO_ADDRESS = Bytes.fromHexString("0x0000000000000000000000000000000000000000")
const ZERO_BD = BigDecimal.zero()

function getOrCreateAccount(address: Address, timestamp: BigInt): Account {
  let account = Account.load(address.toHex())
  if (!account) {
    account = new Account(address.toHex())
    account.address = address
    account.totalValue = ZERO_BD
    account.createdAt = timestamp
    account.updatedAt = timestamp
    account.save()
  }
  return account
}

function getOrCreatePriceDependentVault(
  contractAddress: Address,
  timestamp: BigInt
): PriceDependentVault {
  let vault = PriceDependentVault.load(contractAddress.toHex())
  
  if (!vault) {
    vault = new PriceDependentVault(contractAddress.toHex())
    vault.contract = contractAddress
    vault.name = "Price-Dependent Vault Shares"
    vault.symbol = "PDVS"
    vault.asset = ZERO_ADDRESS // Would be set from contract
    vault.priceFeed = ZERO_ADDRESS // Would be set from contract
    vault.priceThreshold = ZERO_BI
    vault.currentPrice = ZERO_BI
    vault.withdrawalsEnabled = true
    vault.totalAssets = ZERO_BD
    vault.totalSupply = ZERO_BD
    vault.pricePerShare = BigDecimal.fromString("1")
    vault.lastPriceUpdate = timestamp
    vault.withdrawalBlockedCount = ZERO_BI
    vault.priceThresholdBreachedCount = ZERO_BI
    vault.createdAt = timestamp
    vault.updatedAt = timestamp
    vault.save()
  }
  
  return vault
}

export function handleWithdrawalBlocked(event: WithdrawalBlockedEvent): void {
  let currentPrice = event.params.currentPrice
  let threshold = event.params.threshold
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create vault
  let vault = getOrCreatePriceDependentVault(event.address, timestamp)
  
  // Update vault stats
  vault.withdrawalBlockedCount = vault.withdrawalBlockedCount.plus(ONE_BI)
  vault.currentPrice = currentPrice
  vault.updatedAt = timestamp
  vault.save()
  
  // Create withdrawal blocked entity
  let withdrawalBlocked = new WithdrawalBlocked(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  withdrawalBlocked.vault = vault.id
  withdrawalBlocked.owner = ZERO_ADDRESS // Would be extracted from transaction
  withdrawalBlocked.currentPrice = currentPrice
  withdrawalBlocked.threshold = threshold
  withdrawalBlocked.attemptedAssets = ZERO_BD // Would be extracted from transaction
  withdrawalBlocked.attemptedShares = ZERO_BD // Would be extracted from transaction
  withdrawalBlocked.transactionHash = transactionHash
  withdrawalBlocked.blockNumber = blockNumber
  withdrawalBlocked.timestamp = timestamp
  withdrawalBlocked.save()
}

export function handlePriceThresholdUpdated(event: PriceThresholdUpdatedEvent): void {
  let oldThreshold = event.params.oldThreshold
  let newThreshold = event.params.newThreshold
  
  let timestamp = event.block.timestamp
  let transactionHash = event.transaction.hash
  
  // Get or create vault
  let vault = getOrCreatePriceDependentVault(event.address, timestamp)
  
  // Update vault
  vault.priceThreshold = newThreshold
  vault.updatedAt = timestamp
  vault.save()
  
  // Create price threshold entity
  let priceThreshold = new PriceThreshold(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  priceThreshold.vault = vault.id
  priceThreshold.threshold = newThreshold
  priceThreshold.oldThreshold = oldThreshold
  priceThreshold.updatedAt = timestamp
  priceThreshold.transactionHash = transactionHash
  priceThreshold.blockNumber = event.block.number
  priceThreshold.save()
}

export function handleWithdrawalEnabled(event: WithdrawalEnabledEvent): void {
  let enabled = event.params.enabled
  
  let timestamp = event.block.timestamp
  
  // Get or create vault
  let vault = getOrCreatePriceDependentVault(event.address, timestamp)
  
  // Update vault
  vault.withdrawalsEnabled = enabled
  vault.updatedAt = timestamp
  vault.save()
}

export function handlePriceThresholdBreached(event: PriceThresholdBreachedEvent): void {
  let currentPrice = event.params.currentPrice
  let threshold = event.params.threshold
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  
  // Get or create vault
  let vault = getOrCreatePriceDependentVault(event.address, timestamp)
  
  // Update vault stats
  vault.priceThresholdBreachedCount = vault.priceThresholdBreachedCount.plus(ONE_BI)
  vault.currentPrice = currentPrice
  vault.updatedAt = timestamp
  vault.save()
  
  // Create price threshold breached entity
  let priceThresholdBreached = new PriceThresholdBreached(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  priceThresholdBreached.vault = vault.id
  priceThresholdBreached.currentPrice = currentPrice
  priceThresholdBreached.threshold = threshold
  priceThresholdBreached.timestamp = timestamp
  priceThresholdBreached.blockNumber = blockNumber
  priceThresholdBreached.save()
}
