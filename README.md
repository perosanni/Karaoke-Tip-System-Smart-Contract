# Karaoke Tip System Smart Contract

A decentralized tipping platform built on Stacks blockchain for karaoke performers to receive tips with ratings and messages.

## Overview

This smart contract enables a trustless tipping system where audiences can tip karaoke performers in STX tokens, rate their performances, and leave optional messages. The platform charges a 5% fee (adjustable by owner) and maintains comprehensive performance statistics.

## Features

### Core Functionality
- **Performer Registration**: Artists register with a unique name and profile
- **Tipping System**: Send tips with ratings (1-5 stars) and optional messages
- **Withdrawal System**: Performers can withdraw accumulated tips at any time
- **Rating System**: Automatic calculation of average ratings per performer
- **Platform Fees**: 5% platform fee with separate earnings tracking

### Advanced Features
- **Batch Tipping**: Tip multiple performers in a single transaction (up to 10)
- **Performance Analytics**: Track total tips, tip count, and ratings
- **Active/Inactive Status**: Performers can toggle their availability
- **Complete History**: Full tip history for both tippers and performers
- **Leaderboard Ready**: Comprehensive stats for building leaderboards

## Constants

- **Minimum Tip**: 0.1 STX (100,000 micro-STX)
- **Default Platform Fee**: 5%
- **Maximum Platform Fee**: 20%
- **Rating Range**: 1-5 stars
- **Message Length**: Up to 200 UTF-8 characters

## Functions

### Public Functions

#### `register-performer`
```clarity
(register-performer (name (string-ascii 50)))
```
Register as a performer with a display name.

#### `send-tip`
```clarity
(send-tip (performer principal) (amount uint) (rating uint) (message (optional (string-utf8 200))))
```
Send a tip to a performer with rating and optional message.
- **amount**: Must be ≥ 0.1 STX
- **rating**: Must be 1-5 stars
- **Returns**: Tip ID

#### `withdraw-tips`
```clarity
(withdraw-tips)
```
Withdraw accumulated tips (performer only).

#### `update-performer-status`
```clarity
(update-performer-status (active bool))
```
Toggle performer active/inactive status.

#### `send-batch-tips`
```clarity
(send-batch-tips (performers-list (list 10 principal)) (amounts-list (list 10 uint)) (ratings-list (list 10 uint)))
```
Send tips to multiple performers in one transaction.

#### `withdraw-platform-earnings`
```clarity
(withdraw-platform-earnings)
```
Withdraw platform fees (owner only).

#### `update-platform-fee`
```clarity
(update-platform-fee (new-fee uint))
```
Update platform fee percentage (owner only, max 20%).

### Read-Only Functions

#### `get-performer`
Get complete performer profile and statistics.

#### `get-performer-rating`
Get rating data (total, count, average).

#### `get-tip`
Get details of a specific tip by ID.

#### `get-withdrawable-balance`
Check performer's withdrawable balance.

#### `get-platform-stats`
Get platform-wide statistics.

#### `get-performer-stats`
Get comprehensive performer data including ratings and balance.

#### `is-performer-active`
Check if a performer is currently active.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Performer or tip not found |
| u102 | err-already-exists | Performer already registered |
| u103 | err-insufficient-balance | Insufficient balance for withdrawal |
| u104 | err-invalid-amount | Amount below minimum or invalid |
| u105 | err-unauthorized | Unauthorized action |
| u106 | err-performer-inactive | Performer is not active |
| u107 | err-self-tip | Cannot tip yourself |
| u108 | err-invalid-percentage | Invalid percentage value |

## Usage Example

### 1. Register as Performer
```clarity
(contract-call? .karaoke-tip-system register-performer "Mike the Singer")
```

### 2. Send a Tip
```clarity
(contract-call? .karaoke-tip-system send-tip 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u500000  ;; 0.5 STX
  u5       ;; 5 stars
  (some u"Amazing performance!"))
```

### 3. Withdraw Tips
```clarity
(contract-call? .karaoke-tip-system withdraw-tips)
```

### 4. Check Stats
```clarity
(contract-call? .karaoke-tip-system get-performer-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Data Structures

### Performer Profile
```clarity
{
  name: (string-ascii 50),
  total-tips-received: uint,
  tip-count: uint,
  active: bool,
  registered-at: uint
}
```

### Tip Record
```clarity
{
  tipper: principal,
  performer: principal,
  amount: uint,
  message: (optional (string-utf8 200)),
  timestamp: uint,
  rating: uint
}
```

### Rating Data
```clarity
{
  total-rating: uint,
  rating-count: uint,
  average-rating: uint
}
```

## Security Features

- **Self-tip Prevention**: Users cannot tip themselves
- **Balance Isolation**: Each performer's balance is tracked separately
- **Active Status Check**: Only active performers can receive tips
- **Input Validation**: All inputs are validated before processing
- **Owner Controls**: Critical functions restricted to contract owner
- **Safe Withdrawals**: Balances reset before transfers to prevent reentrancy

## Fee Distribution

For each tip:
- **95%** goes to performer's withdrawable balance
- **5%** goes to platform earnings (adjustable)

Example: 1 STX tip = 0.95 STX to performer + 0.05 STX platform fee

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract deployer becomes the owner
3. Performers can immediately start registering
4. Owner can adjust platform fee as needed

## Integration

This contract can be integrated with:
- Web frontends for karaoke venues
- Mobile apps for live performances
- Leaderboard systems
- Analytics dashboards
- NFT ticketing systems

