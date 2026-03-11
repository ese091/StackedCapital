# StackedCapital

> Bitcoin-Backed Lending Protocol on Stacks
> Lock your STX. Unlock liquidity. Stay in the game.

---

## Overview

StackedCapital is a decentralized, non-custodial lending protocol built on the Stacks blockchain. Users deposit STX as collateral and borrow against it, all governed by transparent Clarity smart contracts with Bitcoin-grade security underneath.

No middlemen. No banks. Just code.

---

## How It Works

1. User deposits STX as collateral
2. Protocol calculates borrowing power (max 66% of collateral value)
3. User borrows STX from the liquidity pool
4. Interest accrues per block at 8% APR
5. User repays principal and interest to unlock collateral
6. If collateral ratio drops below 120%, liquidators can close the position

---

## Key Parameters

| Parameter | Value |
|---|---|
| Min Collateral Ratio | 150% |
| Liquidation Threshold | 120% |
| Liquidation Bonus | 5% |
| Annual Interest Rate | 8% |
| Origination Fee | 0.5% |

---

## Contract Functions

**User**
- `deposit-collateral(amount)` — Lock STX as collateral
- `withdraw-collateral(amount)` — Withdraw STX if collateral ratio stays safe
- `borrow(amount)` — Borrow STX against your collateral
- `repay(amount)` — Repay loan partially or in full

**Liquidators**
- `liquidate(borrower)` — Liquidate an undercollateralized position

**Liquidity Providers**
- `add-liquidity(amount)` — Fund the lending pool

**Read-Only**
- `get-collateral(owner)` — View a user's collateral
- `get-loan(borrower)` — View a borrower's loan
- `get-collateral-ratio(borrower)` — Get current collateral ratio
- `calculate-interest(borrower)` — Calculate total interest owed
- `get-max-borrow-amount(collateral)` — Estimate max borrowable amount
- `is-liquidatable(borrower)` — Check if a position can be liquidated
- `get-protocol-stats()` — View global protocol metrics

**Admin**
- `update-price(new-price)` — Update STX/USD price (oracle only)
- `set-oracle(oracle)` — Set oracle address
- `set-paused(paused)` — Pause or unpause the protocol

---

## Getting Started

### Prerequisites

- Clarinet v1.7+
- Deno v1.28+

### Install Clarinet
```bash
# StackedCapital

> Bitcoin-Backed Lending Protocol on Stacks
> Lock your STX. Unlock liquidity. Stay in the game.

---

## How It Works

1. User deposits STX as collateral
2. Protocol calculates borrowing power (max 66% of collateral value)
3. User borrows STX from the liquidity pool
4. Interest accrues per block at 8% APR
5. User repays principal and interest to unlock collateral
6. If collateral ratio drops below 120%, liquidators can close the position

---

## Key Parameters

| Parameter | Value |
|---|---|
| Min Collateral Ratio | 150% |
| Liquidation Threshold | 120% |
| Liquidation Bonus | 5% |
| Annual Interest Rate | 8% |
| Origination Fee | 0.5% |

---

## Contract Functions

**User**
- `deposit-collateral(amount)` — Lock STX as collateral
- `withdraw-collateral(amount)` — Withdraw STX if collateral ratio stays safe
- `borrow(amount)` — Borrow STX against your collateral
- `repay(amount)` — Repay loan partially or in full

**Liquidators**
- `liquidate(borrower)` — Liquidate an undercollateralized position

**Liquidity Providers**
- `add-liquidity(amount)` — Fund the lending pool

**Read-Only**
- `get-collateral(owner)` — View a user's collateral
- `get-loan(borrower)` — View a borrower's loan
- `get-collateral-ratio(borrower)` — Get current collateral ratio
- `calculate-interest(borrower)` — Calculate total interest owed
- `get-max-borrow-amount(collateral)` — Estimate max borrowable amount
- `is-liquidatable(borrower)` — Check if a position can be liquidated
- `get-protocol-stats()` — View global protocol metrics

**Admin**
- `update-price(new-price)` — Update STX/USD price (oracle only)
- `set-oracle(oracle)` — Set oracle address
- `set-paused(paused)` — Pause or unpause the protocol

---

## Getting Started

### Prerequisites

- Clarinet v1.7+
- Deno v1.28+

### Install Clarinet
```bash
# macOS
brew install clarinet

# or via script
curl -L https://raw.githubusercontent.com/hirosystems/clarinet/main/install.sh | bash
```

### Run the REPL
```bash
clarinet console
```
```clarity
;; Deposit collateral
(contract-call? .stacked-capital deposit-collateral u1000000)

;; Check your deposit
(contract-call? .stacked-capital get-collateral tx-sender)

;; See how much you can borrow
(contract-call? .stacked-capital get-max-borrow-amount u1000000)
```

### Check Contract
```bash
clarinet check
```

---

## Interest Formula
```
New Interest = (Principal x Annual Rate x Blocks Elapsed) / (Blocks Per Year x 10000)

Annual Rate  = 800  (8% in basis points)
Blocks/Year  = 52560
```

---

## Error Codes

| Code | Meaning |
|---|---|
| u100 | Not authorized |
| u101 | Insufficient collateral |
| u102 | Loan not found |
| u103 | Loan already exists |
| u104 | Zero amount |
| u105 | Repay exceeds debt |
| u106 | Not liquidatable |
| u107 | Pool insufficient funds |
| u108 | Protocol paused |
| u109 | Invalid price |

---

## Roadmap

- [ ] Core deposit / borrow / repay / liquidate
- [ ] Per-block interest accrual
- [ ] Liquidation with keeper bonus
- [ ] Emergency pause
- [ ] sBTC collateral support
- [ ] Decentralized oracle (Pyth / Redstone)
- [ ] Multi-collateral vaults
- [ ] Governance token (STKD)
- [ ] Frontend dApp