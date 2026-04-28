import {
  Deposit as DepositEvent,
  Withdraw as WithdrawEvent,
  Transfer as TransferEvent,
  Harvest as HarvestEvent
} from "../generated/Vault/Vault"
import {
  Vault,
  VaultShare,
  Deposit,
  Withdrawal,
  Harvest,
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

function getOrCreateVault(
  contractAddress: Address,
  timestamp: BigInt
): Vault {
  let vault = Vault.load(contractAddress.toHex())
  
  if (!vault) {
    vault = new Vault(contractAddress.toHex())
    vault.contract = contractAddress
    vault.name = "Vault Shares"
    vault.symbol = "VS"
    vault.asset = ZERO_ADDRESS // Would be set from contract
    vault.totalAssets = ZERO_BD
    vault.totalSupply = ZERO_BD
    vault.yieldRate = ZERO_BI
    vault.lastHarvestTime = timestamp
    vault.pricePerShare = BigDecimal.fromString("1")
    vault.depositCount = ZERO_BI
    vault.withdrawalCount = ZERO_BI
    vault.createdAt = timestamp
    vault.updatedAt = timestamp
    vault.save()
  }
  
  return vault
}

function getOrCreateVaultShare(
  vault: Vault,
  owner: Account,
  timestamp: BigInt
): VaultShare {
  let id = vault.id.concat("-").concat(owner.id)
  let vaultShare = VaultShare.load(id)
  
  if (!vaultShare) {
    vaultShare = new VaultShare(id)
    vaultShare.vault = vault
    vaultShare.owner = owner
    vaultShare.balance = ZERO_BD
    vaultShare.lastUpdated = timestamp
    vaultShare.save()
  }
  
  return vaultShare
}

function updateVaultShareBalance(
  vaultShare: VaultShare,
  newBalance: BigDecimal,
  timestamp: BigInt
): void {
  vaultShare.balance = newBalance
  vaultShare.lastUpdated = timestamp
  vaultShare.save()
}

export function handleDeposit(event: DepositEvent): void {
  let depositor = event.params.sender
  let receiver = event.params.owner
  let assets = event.params.assets
  let shares = event.params.shares
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create entities
  let vault = getOrCreateVault(event.address, timestamp)
  let receiverAccount = getOrCreateAccount(receiver, timestamp)
  let vaultShare = getOrCreateVaultShare(vault, receiverAccount, timestamp)
  
  // Update vault totals
  let assetsBD = assets.toBigDecimal()
  let sharesBD = shares.toBigDecimal()
  
  vault.totalAssets = vault.totalAssets.plus(assetsBD)
  vault.totalSupply = vault.totalSupply.plus(sharesBD)
  vault.depositCount = vault.depositCount.plus(ONE_BI)
  vault.updatedAt = timestamp
  
  // Update price per share
  if (vault.totalSupply.gt(ZERO_BD)) {
    vault.pricePerShare = vault.totalAssets.div(vault.totalSupply)
  }
  
  vault.save()
  
  // Update vault share balance
  let newBalance = vaultShare.balance.plus(sharesBD)
  updateVaultShareBalance(vaultShare, newBalance, timestamp)
  
  // Update receiver account total value
  receiverAccount.totalValue = receiverAccount.totalValue.plus(assetsBD)
  receiverAccount.updatedAt = timestamp
  receiverAccount.save()
  
  // Create deposit entity
  let deposit = new Deposit(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  deposit.vault = vault.id
  deposit.depositor = depositor
  deposit.receiver = receiver
  deposit.assets = assetsBD
  deposit.shares = sharesBD
  deposit.transactionHash = transactionHash
  deposit.blockNumber = blockNumber
  deposit.timestamp = timestamp
  deposit.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  deposit.save()
}

export function handleWithdraw(event: WithdrawEvent): void {
  let owner = event.params.owner
  let receiver = event.params.receiver
  let assets = event.params.assets
  let shares = event.params.shares
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create entities
  let vault = getOrCreateVault(event.address, timestamp)
  let ownerAccount = getOrCreateAccount(owner, timestamp)
  let vaultShare = getOrCreateVaultShare(vault, ownerAccount, timestamp)
  
  // Update vault totals
  let assetsBD = assets.toBigDecimal()
  let sharesBD = shares.toBigDecimal()
  
  vault.totalAssets = vault.totalAssets.minus(assetsBD)
  vault.totalSupply = vault.totalSupply.minus(sharesBD)
  vault.withdrawalCount = vault.withdrawalCount.plus(ONE_BI)
  vault.updatedAt = timestamp
  
  // Update price per share
  if (vault.totalSupply.gt(ZERO_BD)) {
    vault.pricePerShare = vault.totalAssets.div(vault.totalSupply)
  }
  
  vault.save()
  
  // Update vault share balance
  let newBalance = vaultShare.balance.minus(sharesBD)
  updateVaultShareBalance(vaultShare, newBalance, timestamp)
  
  // Update owner account total value
  ownerAccount.totalValue = ownerAccount.totalValue.minus(assetsBD)
  ownerAccount.updatedAt = timestamp
  ownerAccount.save()
  
  // Create withdrawal entity
  let withdrawal = new Withdrawal(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  withdrawal.vault = vault.id
  withdrawal.owner = owner
  withdrawal.receiver = receiver
  withdrawal.assets = assetsBD
  withdrawal.shares = sharesBD
  withdrawal.transactionHash = transactionHash
  withdrawal.blockNumber = blockNumber
  withdrawal.timestamp = timestamp
  withdrawal.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  withdrawal.save()
}

export function handleVaultTransfer(event: TransferEvent): void {
  let from = event.params.from
  let to = event.params.to
  let value = event.params.value
  
  let timestamp = event.block.timestamp
  
  // Skip zero address transfers
  if (from == ZERO_ADDRESS || to == ZERO_ADDRESS) {
    return
  }
  
  // Get or create entities
  let vault = getOrCreateVault(event.address, timestamp)
  let fromAccount = getOrCreateAccount(from, timestamp)
  let toAccount = getOrCreateAccount(to, timestamp)
  
  let fromVaultShare = getOrCreateVaultShare(vault, fromAccount, timestamp)
  let toVaultShare = getOrCreateVaultShare(vault, toAccount, timestamp)
  
  let valueBD = value.toBigDecimal()
  
  // Update from vault share balance
  let newFromBalance = fromVaultShare.balance.minus(valueBD)
  updateVaultShareBalance(fromVaultShare, newFromBalance, timestamp)
  
  // Update to vault share balance
  let newToBalance = toVaultShare.balance.plus(valueBD)
  updateVaultShareBalance(toVaultShare, newToBalance, timestamp)
}

export function handleHarvest(event: HarvestEvent): void {
  let yieldAmount = event.params.yieldAmount
  let newTotalAssets = event.params.newTotalAssets
  
  let timestamp = event.block.timestamp
  let blockNumber = event.block.number
  let transactionHash = event.transaction.hash
  
  // Get or create vault
  let vault = getOrCreateVault(event.address, timestamp)
  
  // Update vault totals
  let yieldAmountBD = yieldAmount.toBigDecimal()
  let totalAssetsBD = newTotalAssets.toBigDecimal()
  
  vault.totalAssets = totalAssetsBD
  vault.lastHarvestTime = timestamp
  vault.updatedAt = timestamp
  
  // Update price per share
  if (vault.totalSupply.gt(ZERO_BD)) {
    vault.pricePerShare = vault.totalAssets.div(vault.totalSupply)
  }
  
  vault.save()
  
  // Create harvest entity
  let harvest = new Harvest(transactionHash.toHex().concat("-").concat(event.logIndex.toString()))
  harvest.vault = vault.id
  harvest.yieldAmount = yieldAmountBD
  harvest.newTotalAssets = totalAssetsBD
  harvest.yieldRate = vault.yieldRate
  harvest.transactionHash = transactionHash
  harvest.blockNumber = blockNumber
  harvest.timestamp = timestamp
  harvest.gasUsed = ZERO_BI // Would need transaction receipt for actual gas
  harvest.save()
}
