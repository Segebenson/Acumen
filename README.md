# Acumen Protocol

> Decentralized Credit Scoring and Reputation-Based Lending on Stacks

Acumen is a novel DeFi protocol that brings credit scoring and uncollateralized lending to the Stacks blockchain. By building on-chain reputation through verifiable actions, users can access loans without traditional collateral requirements, democratizing access to DeFi credit markets.

## Overview

Traditional DeFi lending requires over-collateralization, which excludes many users and locks up capital inefficiently. Acumen solves this by introducing:

- **Dynamic Credit Scores**: On-chain reputation system (300-850 scale)
- **Reputation Staking**: Stake STX to boost borrowing capacity
- **Risk-Based Pricing**: Interest rates from 2.5% to 8% based on creditworthiness
- **Uncollateralized Loans**: Borrow based on reputation, not just collateral
- **Liquidity Pools**: Earn yield by providing liquidity to the protocol

## Key Features

### Credit Score System

Acumen maintains a credit profile for each user with scores ranging from 300 (poor) to 850 (excellent). Scores start at 500 for new users and adjust based on:

- **Positive Actions**: On-time loan repayments, successful loan completions
- **Negative Actions**: Late payments, defaults, missed repayments

Your credit score directly impacts:
- Maximum borrowable amount
- Interest rate on loans
- Access to protocol features

### Reputation Staking

Users can stake STX tokens to:
- Increase their borrowing capacity (2x stake amount)
- Demonstrate commitment to the protocol
- Earn higher credit limits

**Staking Mechanics:**
- Minimum stake: 1 STX
- Lock period: 30 days (4,320 blocks)
- Slashing: 50% penalty on defaults
- Voluntary unstaking after lock period

### Interest Rates

Risk-adjusted interest rates based on credit score tiers:

| Credit Score | Interest Rate | Credit Quality |
|--------------|---------------|----------------|
| 700 - 850    | 2.5%          | Excellent      |
| 600 - 699    | 4.0%          | Good           |
| 500 - 599    | 6.0%          | Fair           |
| 300 - 499    | 8.0%          | Poor           |

### Loan Terms

- **Loan Duration**: 30 days (4,320 blocks)
- **Grace Period**: 2 days (288 blocks) after due date
- **Protocol Fee**: 0.5% of loan amount
- **Repayment**: Partial or full repayments accepted anytime

### Liquidity Provision

Lenders can provide liquidity to earn yield:
- Deposit STX into the liquidity pool
- Earn interest from borrower repayments
- Withdraw liquidity anytime (subject to pool availability)
- No minimum or maximum deposit limits

## How It Works

### For Borrowers

**1. Initialize Your Profile**
```clarity
(contract-call? .acumen initialize-profile)
```
Creates your credit profile with an initial score of 500.

**2. Stake Reputation (Optional)**
```clarity
(contract-call? .acumen stake-reputation u5000000) ;; Stake 5 STX
```
Increase your borrowing capacity by staking STX.

**3. Check Your Borrowing Limits**
```clarity
(contract-call? .acumen get-max-borrowable tx-sender)
(contract-call? .acumen get-interest-rate tx-sender)
```

**4. Request a Loan**
```clarity
(contract-call? .acumen request-loan u2000000) ;; Borrow 2 STX
```

**5. Repay Your Loan**
```clarity
(contract-call? .acumen repay-loan u1 u2100000) ;; Repay loan #1
```

### For Lenders

**1. Provide Liquidity**
```clarity
(contract-call? .acumen provide-liquidity u10000000) ;; Deposit 10 STX
```

**2. Monitor Your Position**
```clarity
(contract-call? .acumen get-liquidity-provider tx-sender)
```

**3. Withdraw Liquidity**
```clarity
(contract-call? .acumen withdraw-liquidity u5000000) ;; Withdraw 5 STX
```

## Protocol Parameters

### Credit Score Constants
- **MIN_CREDIT_SCORE**: 300
- **MAX_CREDIT_SCORE**: 850
- **INITIAL_CREDIT_SCORE**: 500

### Loan Parameters
- **BASE_INTEREST_RATE**: 500 basis points (5%)
- **LOAN_TERM_DAYS**: 30 days
- **GRACE_PERIOD_BLOCKS**: 288 blocks (~2 days)
- **BLOCKS_PER_DAY**: 144 blocks

### Staking Parameters
- **MIN_STAKE_AMOUNT**: 1,000,000 micro-STX (1 STX)
- **STAKE_LOCK_PERIOD**: 4,320 blocks (~30 days)
- **SLASH_PERCENTAGE**: 50% on default

### Protocol Fees
- **PROTOCOL_FEE**: 50 basis points (0.5%)

## Smart Contract Functions

### Read-Only Functions

#### `get-credit-profile`
Returns complete credit profile for a user.
```clarity
(get-credit-profile principal)
```

#### `get-credit-score`
Returns current credit score for a user.
```clarity
(get-credit-score principal)
```

#### `get-active-loan`
Retrieves details of an active loan.
```clarity
(get-active-loan principal uint)
```

#### `get-max-borrowable`
Calculates maximum borrowable amount for a user.
```clarity
(get-max-borrowable principal)
```

#### `get-interest-rate`
Returns applicable interest rate for a user.
```clarity
(get-interest-rate principal)
```

#### `get-protocol-stats`
Returns overall protocol statistics.
```clarity
(get-protocol-stats)
```

#### `get-liquidity-provider`
Returns liquidity provider information.
```clarity
(get-liquidity-provider principal)
```

#### `is-loan-overdue`
Checks if a loan has exceeded grace period.
```clarity
(is-loan-overdue principal uint)
```

### Public Functions

#### Profile Management

**`initialize-profile`**
Creates a new credit profile for the caller.
```clarity
(initialize-profile)
```

**`stake-reputation`**
Stakes STX to increase borrowing capacity.
```clarity
(stake-reputation uint)
```

**`unstake-reputation`**
Withdraws staked STX after lock period.
```clarity
(unstake-reputation uint)
```

#### Lending Operations

**`request-loan`**
Requests a loan from the protocol.
```clarity
(request-loan uint)
```

**`repay-loan`**
Makes a payment toward an active loan.
```clarity
(repay-loan uint uint)
```

**`mark-default`**
Marks an overdue loan as defaulted (callable by anyone).
```clarity
(mark-default principal uint)
```

#### Liquidity Pool

**`provide-liquidity`**
Deposits STX into the liquidity pool.
```clarity
(provide-liquidity uint)
```

**`withdraw-liquidity`**
Withdraws STX from the liquidity pool.
```clarity
(withdraw-liquidity uint)
```

### Admin Functions

**`set-protocol-active`**
Enables or disables the protocol (owner only).
```clarity
(set-protocol-active bool)
```

**`set-protocol-fee`**
Updates the protocol fee (owner only, max 5%).
```clarity
(set-protocol-fee uint)
```

**`withdraw-treasury`**
Withdraws accumulated fees from treasury (owner only).
```clarity
(withdraw-treasury uint principal)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_ALREADY_EXISTS | Profile or resource already exists |
| u102 | ERR_NOT_FOUND | Requested resource not found |
| u103 | ERR_INVALID_AMOUNT | Amount is invalid or out of range |
| u104 | ERR_INSUFFICIENT_SCORE | Credit score too low for action |
| u105 | ERR_LOAN_ACTIVE | Loan is already active |
| u106 | ERR_LOAN_NOT_ACTIVE | Loan is not in active status |
| u107 | ERR_PAYMENT_OVERDUE | Payment is past due date |
| u108 | ERR_INSUFFICIENT_BALANCE | Insufficient balance for operation |
| u109 | ERR_INVALID_PARAMETER | Invalid parameter value |
| u110 | ERR_COOLDOWN_ACTIVE | Action is in cooldown period |
| u111 | ERR_STAKE_LOCKED | Stake is still locked |

## Credit Score Algorithm

### Score Adjustments

**Positive Actions:**
- On-time loan repayment: +20 points
- Late but completed repayment: +5 points

**Negative Actions:**
- Default on loan: -100 points

### Loan Limits by Score

| Credit Score | Base Limit | With 5 STX Stake |
|--------------|------------|------------------|
| 700+         | 10 STX     | 20 STX           |
| 600-699      | 5 STX      | 15 STX           |
| 500-599      | 2 STX      | 12 STX           |
| 300-499      | 1 STX      | 11 STX           |

Formula: `base_limit + (stake_amount × 2)`

## Security Features

### Access Control
- Owner-only administrative functions
- User-specific profile management
- Public default marking for transparency

### Financial Safety
- Balance validation before transfers
- Liquidity pool solvency checks
- Maximum parameter bounds
- Protocol fee caps (max 5%)

### State Management
- Loan status tracking (active, completed, defaulted)
- Stake lock enforcement
- Grace period implementation
- Immutable loan terms

### Anti-Gaming Measures
- Reputation slashing on defaults
- Time-based stake locking
- Credit score boundaries (300-850)
- Graduated interest rates

## Economic Model

### Revenue Streams
1. **Protocol Fees**: 0.5% of each loan
2. **Slashed Stakes**: 50% of defaulted borrower stakes

### Risk Mitigation
1. **Reputation Staking**: Borrowers have skin in the game
2. **Dynamic Pricing**: Higher risk = higher rates
3. **Grace Periods**: Allow temporary payment delays
4. **Credit Score Impact**: Long-term consequences for defaults

### Liquidity Incentives
- Direct interest earnings from borrowers
- Low protocol overhead (0.5% fee)
- Flexible deposit/withdrawal terms
- Transparent yield calculations

## Use Cases

### Individual Borrowers
- Access credit without selling crypto holdings
- Build on-chain credit history
- Lower rates through good behavior
- Emergency liquidity access

### Liquidity Providers
- Earn yield on idle STX
- Support ecosystem growth
- Diversified lending exposure
- Risk-adjusted returns

### DeFi Protocols
- Integrate credit scores for enhanced features
- Cross-protocol reputation system
- Risk assessment tooling
- Credit-gated services

### DAOs and Organizations
- Member credit profiles
- Treasury management
- Contributor compensation
- Project funding

## Architecture Highlights

### Modularity
The contract is organized into logical sections:
- **Constants**: Immutable protocol parameters
- **Data Storage**: Maps and variables for state
- **Helper Functions**: Private calculation utilities
- **Read Functions**: Public query interfaces
- **Public Functions**: Core protocol operations
- **Admin Functions**: Governance and management

### Gas Optimization
- Efficient data structures
- Minimal storage updates
- Batch operations where possible
- Optimized calculations using basis points

### Upgradeability Considerations
While the current contract is immutable, future versions could include:
- Modular components for feature additions
- Parameter governance systems
- Oracle integrations for off-chain data
- Cross-chain credit score portability

## Integration Guide

### For dApp Developers

**1. Check User Credit Score**
```javascript
const creditScore = await callReadOnly({
  contractAddress: 'SP...',
  contractName: 'acumen',
  functionName: 'get-credit-score',
  functionArgs: [principalCV(userAddress)],
});
```

**2. Display Borrowing Capacity**
```javascript
const maxLoan = await callReadOnly({
  contractAddress: 'SP...',
  contractName: 'acumen',
  functionName: 'get-max-borrowable',
  functionArgs: [principalCV(userAddress)],
});
```

**3. Initiate Loan Request**
```javascript
const txOptions = {
  contractAddress: 'SP...',
  contractName: 'acumen',
  functionName: 'request-loan',
  functionArgs: [uintCV(loanAmount)],
  network: mainnet,
  postConditions: [...],
};
await openContractCall(txOptions);
```

### For Protocol Integrations

Acumen's credit scores can be used by other protocols for:
- Collateral requirement adjustments
- Governance voting weight
- Access to premium features
- Risk-based parameter customization

## Roadmap

### Phase 1: Core Protocol (Current)
- ✅ Credit scoring system
- ✅ Reputation staking
- ✅ Uncollateralized lending
- ✅ Liquidity pools

### Phase 2: Enhanced Features
- Credit score NFTs (SIP-009)
- Multi-asset lending support
- Advanced credit score factors
- Referral and social graph integration

### Phase 3: Ecosystem Growth
- Partner protocol integrations
- Oracle-based credit data
- Cross-chain reputation bridging
- Governance token launch

### Phase 4: Advanced Finance
- Credit default swaps
- Securitized loan tranches
- Institutional liquidity pools
- Regulatory compliance tools
