# DigitalCasino

A blockchain-based gambling platform with automated revenue sharing built on the Stacks blockchain using Clarity smart contracts.

## Overview

DigitalCasino is a decentralized casino platform that enables transparent, trustless gambling operations with multiple gaming zones, automated payouts, and fair revenue distribution. The contract implements provably fair gaming mechanics using blockchain-based randomness and maintains complete transparency through on-chain game history.

## Features

- **Multiple Gambling Zones**: Support for multiple games with configurable payout multipliers
- **Automated Revenue Sharing**: Transparent distribution of house earnings to stakeholders
- **Provably Fair Gaming**: Blockchain-based randomness using block hashes for verifiable outcomes
- **Comprehensive Statistics**: Track player performance, game metrics, and house earnings
- **Game History**: Complete on-chain record of all bets and outcomes for transparency
- **Configurable Limits**: Minimum and maximum bet amounts with house edge controls
- **Casino Management**: Owner controls for activating/deactivating games and the entire casino
- **Liquidity Management**: Functions to fund the casino and ensure payout capability

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity 1.0.0
- **Token**: STX (Stacks)

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| House Edge | 5% (500 basis points) | Percentage taken by the house from each bet |
| Minimum Bet | 1 STX (1,000,000 microSTX) | Smallest allowed bet amount |
| Maximum Bet | 100 STX (100,000,000 microSTX) | Largest allowed bet amount |
| Basis Points | 10,000 | Denominator for percentage calculations |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-insufficient-funds | Insufficient balance for operation |
| u102 | err-invalid-bet | Bet amount outside allowed range |
| u103 | err-game-not-found | Game ID does not exist or is inactive |
| u104 | err-already-exists | Game ID already registered |
| u105 | err-invalid-parameters | Invalid function parameters |
| u106 | err-transfer-failed | STX transfer operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts
- Node.js (v14 or higher) - For additional tooling

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/DigitalCasino.git
cd DigitalCasino
```

2. Install Clarinet (if not already installed):
```bash
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/
```

3. Initialize and check the project:
```bash
cd DigitalCasino_contract
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a New Game

As the contract owner, create a new gambling zone:

```clarity
;; Create a coin flip game with 2x multiplier
(contract-call? .DigitalCasino create-game u1 "Coin Flip" u20000)

;; Create a dice roll game with 3x multiplier
(contract-call? .DigitalCasino create-game u2 "Dice Roll" u30000)
```

### Placing a Bet

Players can place bets on active games:

```clarity
;; Place a 5 STX bet on game ID 1
(contract-call? .DigitalCasino place-bet u1 u5000000)

;; Returns: { won: bool, payout: uint, random-value: uint }
```

### Checking Game Information

Query game details and statistics:

```clarity
;; Get details for game ID 1
(contract-call? .DigitalCasino get-game u1)

;; Get player statistics
(contract-call? .DigitalCasino get-player-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get overall casino status
(contract-call? .DigitalCasino get-casino-status)
```

### Withdrawing Revenue

Stakeholders can withdraw their earned revenue shares:

```clarity
;; Withdraw available revenue share
(contract-call? .DigitalCasino withdraw-revenue)
```

### Managing the Casino

Owner functions for casino operations:

```clarity
;; Toggle casino active/inactive
(contract-call? .DigitalCasino set-casino-active true)

;; Enable/disable specific game
(contract-call? .DigitalCasino toggle-game u1 false)

;; Fund casino for payouts (add liquidity)
(contract-call? .DigitalCasino fund-casino u1000000000)
```

## Contract Functions Documentation

### Public Functions

#### create-game
```clarity
(define-public (create-game (game-id uint) (name (string-ascii 50)) (multiplier uint)))
```
Creates a new gambling game/zone. Owner only.

**Parameters:**
- `game-id`: Unique identifier for the game
- `name`: Game name (max 50 ASCII characters)
- `multiplier`: Payout multiplier in basis points (e.g., 20000 = 2x)

**Returns:** `(ok bool)` on success

#### toggle-game
```clarity
(define-public (toggle-game (game-id uint) (active bool)))
```
Activates or deactivates a specific game. Owner only.

**Parameters:**
- `game-id`: Game to modify
- `active`: true to activate, false to deactivate

**Returns:** `(ok bool)` on success

#### place-bet
```clarity
(define-public (place-bet (game-id uint) (bet-amount uint)))
```
Places a bet on a specified game.

**Parameters:**
- `game-id`: Game to play
- `bet-amount`: Bet amount in microSTX (must be between min-bet and max-bet)

**Returns:** `(ok { won: bool, payout: uint, random-value: uint })`

**Behavior:**
- Transfers bet amount to contract
- Deducts 5% house edge
- Generates random outcome (50% win probability)
- Pays out winnings based on game multiplier
- Records game history and updates statistics

#### withdraw-revenue
```clarity
(define-public (withdraw-revenue))
```
Withdraws accumulated revenue share for the caller.

**Returns:** `(ok uint)` - amount withdrawn

#### set-casino-active
```clarity
(define-public (set-casino-active (active bool)))
```
Enables or disables the entire casino. Owner only.

**Parameters:**
- `active`: Casino operational status

**Returns:** `(ok bool)` on success

#### fund-casino
```clarity
(define-public (fund-casino (amount uint)))
```
Adds liquidity to the casino contract for payouts.

**Parameters:**
- `amount`: STX amount to deposit (in microSTX)

**Returns:** `(ok uint)` - amount deposited

### Read-Only Functions

#### get-game
```clarity
(define-read-only (get-game (game-id uint)))
```
Returns game configuration and statistics.

**Returns:** `(optional { name, multiplier, active, total-bets, total-payout })`

#### get-player-stats
```clarity
(define-read-only (get-player-stats (player principal)))
```
Returns player gambling statistics.

**Returns:** `(optional { total-wagered, total-won, total-lost, games-played })`

#### get-revenue-share
```clarity
(define-read-only (get-revenue-share (recipient principal)))
```
Returns available revenue share balance for a recipient.

**Returns:** `(optional { balance: uint })`

#### get-game-history
```clarity
(define-read-only (get-game-history (game-number uint)))
```
Returns details of a specific game outcome.

**Returns:** `(optional { player, game-id, bet-amount, won, payout, block-height })`

#### get-casino-status
```clarity
(define-read-only (get-casino-status))
```
Returns overall casino statistics and status.

**Returns:** `{ active, total-house-earnings, total-player-winnings, total-games-played, contract-balance }`

#### get-owner
```clarity
(define-read-only (get-owner))
```
Returns the contract owner principal.

#### is-casino-active
```clarity
(define-read-only (is-casino-active))
```
Returns current casino active status.

## Deployment Guide

### Local Deployment (Testnet)

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[project]
name = "DigitalCasino"
requirements = []
```

2. Deploy to local devnet:
```bash
clarinet integrate
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Verify contract with static analysis:
```bash
clarinet check
clarinet test
```

2. Prepare deployment account:
   - Ensure sufficient STX for deployment fees
   - Fund the casino contract after deployment for initial liquidity

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Post-deployment setup:
```clarity
;; Fund the casino with initial liquidity
(contract-call? .DigitalCasino fund-casino u10000000000) ;; 10,000 STX

;; Create initial games
(contract-call? .DigitalCasino create-game u1 "Coin Flip" u20000)
(contract-call? .DigitalCasino create-game u2 "High Stakes" u30000)
```

### Deployment Checklist

- [ ] Contract passes all Clarinet checks
- [ ] All tests passing
- [ ] Security audit completed
- [ ] Deployment wallet funded
- [ ] Initial liquidity prepared
- [ ] Game configurations planned
- [ ] Emergency pause procedure documented
- [ ] Monitoring system in place

## Security Notes

### Randomness Implementation

The contract uses a pseudo-random number generator based on:
- Current burn block height
- Transaction sender principal
- SHA256 hashing

**Important:** While this provides unpredictability for casual gaming, it is NOT cryptographically secure. For high-stakes gambling, consider integrating with a verifiable random function (VRF) oracle.

### Security Considerations

1. **Randomness Predictability**: The current RNG implementation can potentially be predicted by miners or analyzed through block data. This is acceptable for small-stakes entertainment but not suitable for high-value gambling.

2. **Liquidity Risk**: The contract must maintain sufficient STX balance to pay out winnings. Monitor the contract balance regularly.

3. **House Edge**: The 5% house edge is hardcoded. Any changes require contract redeployment.

4. **Owner Privileges**: The contract owner has significant control:
   - Can pause the entire casino
   - Can disable individual games
   - Cannot access player funds directly
   - Cannot modify game outcomes retroactively

5. **Front-Running**: Players should be aware that transaction ordering by miners could theoretically be used to advantage, though this is mitigated by the block-height-based randomness.

### Best Practices

- **Start Small**: Begin with lower bet limits until the system is proven
- **Monitor Liquidity**: Regularly check contract balance vs. potential payouts
- **Audit Game Multipliers**: Ensure multipliers and house edge maintain profitability
- **Review Game History**: Periodically audit game outcomes for anomalies
- **Emergency Controls**: Use `set-casino-active` to pause operations if issues arise

### Recommendations for Production

1. **Implement VRF**: Integrate Chainlink VRF or similar for provably fair randomness
2. **Add Withdrawal Limits**: Implement time-locks or limits on large withdrawals
3. **Multi-sig Owner**: Use multi-signature wallet for owner functions
4. **Circuit Breakers**: Add automatic pause triggers for unusual activity
5. **Third-Party Audit**: Have contract professionally audited before mainnet deployment
6. **Insurance Fund**: Maintain reserve funds separate from operating liquidity

## License

MIT License - see LICENSE file for details

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support:
- Open an issue on GitHub
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Join the Stacks Discord: https://discord.gg/stacks

## Disclaimer

This software is provided as-is for educational and entertainment purposes. Gambling involves risk of financial loss. Users should comply with all applicable laws and regulations in their jurisdiction. The developers assume no liability for any losses incurred through use of this software.
