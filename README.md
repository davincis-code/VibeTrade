# VibeTrade

A decentralized social sentiment oracle that converts real-time sentiment data into tradeable synthetic instruments, enabling traders to capitalize on market-moving social signals on the Stacks blockchain.

## Overview

VibeTrade is a Clarity smart contract that bridges social sentiment analysis with financial markets. The platform allows authorized oracles to submit sentiment data for various topics (stocks, cryptocurrencies, trends, etc.), which is then transformed into tradeable synthetic instruments. Users can open positions based on sentiment scores and profit from sentiment shifts over time.

## Features

- **Decentralized Oracle Network**: Authorized oracles submit verified sentiment data from social media and other sources
- **Sentiment-Based Synthetic Instruments**: Create tradeable instruments linked to real-time sentiment scores for any topic
- **Position Management**: Open and close positions to profit from sentiment changes
- **Historical Tracking**: Complete sentiment history stored on-chain for transparency and analysis
- **Internal Balance System**: Simplified deposit/withdrawal mechanism with STX collateral
- **Multi-Topic Support**: Track sentiment across unlimited topics simultaneously (tickers, trends, events)
- **Transparent Calculations**: All position values and returns calculated on-chain with verifiable formulas

## Technical Specifications

### Blockchain Details
- **Platform**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Contract Name**: VibeTrade
- **Version**: 1.0.0

### Sentiment Scoring System
- **Score Range**: 0 - 10,000
  - 0: Extremely negative sentiment
  - 5,000: Neutral sentiment
  - 10,000: Extremely positive sentiment
- **Return Calculation**: 1% gain per 100 sentiment point increase
- **Sample Size Tracking**: Each sentiment submission includes sample size for data quality assessment

### Data Structures

#### Sentiment Data
Maps topics to current sentiment metrics:
- Score (uint): Current sentiment value (0-10,000)
- Sample Size (uint): Number of data points analyzed
- Last Updated (uint): Block height of last update
- Oracle (principal): Address of submitting oracle

#### Instruments
Synthetic trading instruments based on sentiment:
- Topic (string-ascii 50): Associated topic/ticker
- Created At (uint): Block height of creation
- Base Sentiment (uint): Initial sentiment at creation
- Total Volume (uint): Total position size across all users
- Active (bool): Whether new positions can be opened

#### Positions
User positions in sentiment instruments:
- Amount (uint): Position size in microSTX
- Entry Sentiment (uint): Sentiment score at position entry
- Entry Block (uint): Block height when position opened

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VibeTrade
```

2. Navigate to the contract directory:
```bash
cd VibeTrade_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### For Contract Owner

#### Add an Oracle
```clarity
(contract-call? .VibeTrade add-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove an Oracle
```clarity
(contract-call? .VibeTrade remove-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Deactivate an Instrument
```clarity
(contract-call? .VibeTrade deactivate-instrument u0)
```

### For Oracles

#### Submit Sentiment Data
```clarity
;; Submit sentiment for Bitcoin with score 7500 (positive) based on 10000 samples
(contract-call? .VibeTrade submit-sentiment "BTC" u7500 u10000)
```

#### Submit Multiple Topics
```clarity
(contract-call? .VibeTrade submit-sentiment "AAPL" u6200 u5000)
(contract-call? .VibeTrade submit-sentiment "TSLA" u4800 u8000)
(contract-call? .VibeTrade submit-sentiment "ETH" u7800 u12000)
```

### For Traders

#### Deposit Funds
```clarity
;; Deposit 1000 STX (1000000000 microSTX)
(contract-call? .VibeTrade deposit u1000000000)
```

#### Create a Synthetic Instrument
```clarity
;; Create instrument for Bitcoin sentiment (requires existing sentiment data)
(contract-call? .VibeTrade create-instrument "BTC")
;; Returns: (ok u0) - instrument ID 0
```

#### Open a Position
```clarity
;; Open 500 STX position on instrument 0
(contract-call? .VibeTrade open-position u0 u500000000)
```

#### Close a Position
```clarity
;; Close position on instrument 0 and receive payout based on sentiment change
(contract-call? .VibeTrade close-position u0)
;; Returns: (ok <payout-amount>)
```

#### Withdraw Funds
```clarity
;; Withdraw 500 STX
(contract-call? .VibeTrade withdraw u500000000)
```

### Read-Only Queries

#### Check Oracle Status
```clarity
(contract-call? .VibeTrade is-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Get Current Sentiment
```clarity
(contract-call? .VibeTrade get-sentiment "BTC")
```

#### Get Instrument Details
```clarity
(contract-call? .VibeTrade get-instrument u0)
```

#### Get User Balance
```clarity
(contract-call? .VibeTrade get-balance tx-sender)
```

#### Calculate Current Position Value
```clarity
(contract-call? .VibeTrade calculate-position-value tx-sender u0)
```

#### Get Historical Sentiment
```clarity
;; Get sentiment for BTC at block height 50000
(contract-call? .VibeTrade get-sentiment-history "BTC" u50000)
```

## Contract Functions Documentation

### Public Functions

#### Oracle Management (Owner Only)

**add-oracle**
- Parameters: `(oracle principal)`
- Returns: `(response bool uint)`
- Description: Authorizes a new oracle to submit sentiment data
- Access: Contract owner only
- Error Codes:
  - u100: Not contract owner
  - u105: Oracle already exists

**remove-oracle**
- Parameters: `(oracle principal)`
- Returns: `(response bool uint)`
- Description: Revokes oracle authorization
- Access: Contract owner only
- Error Codes:
  - u100: Not contract owner
  - u101: Not an authorized oracle

#### Sentiment Data Submission (Oracle Only)

**submit-sentiment**
- Parameters: `(topic (string-ascii 50)) (score uint) (sample-size uint)`
- Returns: `(response bool uint)`
- Description: Submits new sentiment data for a topic
- Access: Authorized oracles only
- Constraints: Score must be between 0 and 10,000
- Error Codes:
  - u101: Not an authorized oracle
  - u102: Invalid sentiment score

#### Instrument Management

**create-instrument**
- Parameters: `(topic (string-ascii 50))`
- Returns: `(response uint uint)`
- Description: Creates a new tradeable synthetic instrument based on existing sentiment data
- Access: Public
- Returns: Instrument ID on success
- Error Codes:
  - u103: Topic has no sentiment data

**deactivate-instrument**
- Parameters: `(instrument-id uint)`
- Returns: `(response bool uint)`
- Description: Deactivates an instrument, preventing new positions
- Access: Contract owner only
- Error Codes:
  - u100: Not contract owner
  - u103: Instrument not found

#### Trading Functions

**open-position**
- Parameters: `(instrument-id uint) (amount uint)`
- Returns: `(response bool uint)`
- Description: Opens or adds to a position in a sentiment instrument
- Requirements: Sufficient balance, active instrument
- Effect: Locks funds and records entry sentiment
- Error Codes:
  - u103: Instrument not found or inactive
  - u104: Insufficient balance
  - u106: Invalid amount (must be > 0)

**close-position**
- Parameters: `(instrument-id uint)`
- Returns: `(response uint uint)`
- Description: Closes a position and calculates returns based on sentiment change
- Returns: Payout amount
- Calculation: Payout = Amount × (100 + SentimentChange/100) / 100
- Error Codes:
  - u103: Instrument not found
  - u107: Position not found

#### Balance Management

**deposit**
- Parameters: `(amount uint)`
- Returns: `(response bool uint)`
- Description: Deposits STX into the contract for trading
- Effect: Transfers STX to contract and credits internal balance
- Error Codes:
  - u106: Invalid amount (must be > 0)

**withdraw**
- Parameters: `(amount uint)`
- Returns: `(response bool uint)`
- Description: Withdraws STX from internal balance
- Requirements: Sufficient internal balance
- Error Codes:
  - u104: Insufficient balance
  - u106: Invalid amount (must be > 0)

### Read-Only Functions

**is-oracle**
- Parameters: `(address principal)`
- Returns: `bool`
- Description: Checks if an address is an authorized oracle

**get-sentiment**
- Parameters: `(topic (string-ascii 50))`
- Returns: `(optional {...})`
- Description: Retrieves current sentiment data for a topic

**get-instrument**
- Parameters: `(instrument-id uint)`
- Returns: `(optional {...})`
- Description: Retrieves instrument details

**get-position**
- Parameters: `(user principal) (instrument-id uint)`
- Returns: `(optional {...})`
- Description: Retrieves user's position information

**get-balance**
- Parameters: `(user principal)`
- Returns: `uint`
- Description: Returns user's internal balance

**get-sentiment-history**
- Parameters: `(topic (string-ascii 50)) (height uint)`
- Returns: `(optional {...})`
- Description: Retrieves historical sentiment snapshot at specific block height

**calculate-position-value**
- Parameters: `(user principal) (instrument-id uint)`
- Returns: `(response uint uint)`
- Description: Calculates current value of a position based on sentiment changes
- Error Codes:
  - u103: Instrument not found
  - u107: Position not found

**get-oracle-count**
- Parameters: None
- Returns: `uint`
- Description: Returns total number of authorized oracles

**get-instrument-count**
- Parameters: None
- Returns: `uint`
- Description: Returns total number of instruments created

## Deployment Guide

### Local Deployment (Testnet)

1. Start Clarinet console:
```bash
cd VibeTrade_contract
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .VibeTrade add-oracle tx-sender)
```

### Testnet Deployment

1. Configure deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for frontend integration

### Mainnet Deployment

1. Ensure comprehensive testing is complete:
```bash
npm run test:report
```

2. Audit contract security (recommended: professional audit)

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize contract:
   - Add initial oracles
   - Verify ownership transfer (if applicable)
   - Test core functions with small amounts

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract deployer can add/remove oracles and deactivate instruments
- **Oracle Privileges**: Only authorized oracles can submit sentiment data
- **Public Functions**: Anyone can create instruments, trade positions, and manage their own balances

### Security Considerations

1. **Oracle Trust**: The system relies on authorized oracles providing accurate sentiment data. Implement oracle reputation systems and multi-source validation in production.

2. **Sentiment Manipulation**: Consider implementing:
   - Multiple oracle requirements per sentiment update
   - Weighted averages based on oracle reputation
   - Outlier detection and rejection

3. **Economic Risks**:
   - Position returns are based purely on sentiment increases (no downside protection)
   - Large sentiment swings can create significant imbalances
   - Consider implementing maximum position sizes and circuit breakers

4. **STX Liquidity**: The contract must maintain sufficient STX reserves to cover withdrawals. Monitor contract balance relative to total positions.

5. **Integer Overflow**: Clarity's uint type prevents overflow, but large multiplications in return calculations should be monitored.

6. **Reentrancy**: Clarity's design prevents reentrancy attacks, but always verify state changes occur before external calls.

### Recommended Security Practices

- **Start Conservative**: Begin with small position limits and test thoroughly
- **Oracle Diversity**: Use multiple independent oracle sources
- **Regular Audits**: Monitor contract state and oracle submissions for anomalies
- **Gradual Scaling**: Increase limits slowly as system proves stable
- **Emergency Controls**: Owner can deactivate instruments if issues arise
- **External Audit**: Consider professional security audit before mainnet deployment with significant value

### Known Limitations

- Position returns only account for positive sentiment changes; negative sentiment changes return principal only
- No built-in slippage protection
- Historical data stored indefinitely (consider storage costs for high-frequency updates)
- Maximum topic name length: 50 ASCII characters
- No automatic position liquidation mechanism

## Error Codes Reference

- `u100`: Operation restricted to contract owner
- `u101`: Caller is not an authorized oracle
- `u102`: Sentiment score outside valid range (0-10,000)
- `u103`: Instrument not found or inactive
- `u104`: Insufficient balance for operation
- `u105`: Oracle already authorized
- `u106`: Invalid amount (must be greater than 0)
- `u107`: Position not found for user

## Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Contributing

Contributions are welcome! Please consider the following:

1. Ensure all tests pass before submitting pull requests
2. Add tests for new functionality
3. Follow existing code style and documentation patterns
4. Update README.md for significant changes

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.
