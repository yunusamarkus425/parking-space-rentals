
A blockchain-based parking space rental platform built on the Stacks blockchain using Clarity smart contracts. This system enables property owners to tokenize their parking spots and allows drivers to discover, reserve, and pay for parking spaces in a decentralized manner.

## Overview

The parking space rental system transforms traditional parking management by leveraging blockchain technology. Property owners can list their parking spaces as tokenized assets, set hourly or daily rates, and manage availability. Drivers can browse available spaces, make reservations, and complete transactions transparently on-chain.

## Core Features

### For Space Owners
- Register parking spaces with detailed location and amenity information
- Set flexible pricing structures (hourly/daily rates)
- Control space availability and access permissions
- Receive automatic payments upon reservation completion
- Track rental history and revenue metrics

### For Drivers
- Browse available parking spaces by location
- Reserve spaces for specific time periods
- Make secure on-chain payments
- Cancel reservations with appropriate refund policies
- Rate and review parking spaces

### System Management
- Automated escrow for reservation funds
- Time-based validation for active reservations
- Dispute resolution mechanism
- Revenue distribution tracking
- Access control management

## Technical Architecture

The smart contract maintains several key data structures:
- **Space Registry**: Stores parking space metadata and ownership
- **Reservation Ledger**: Tracks all active and historical bookings
- **Payment Escrow**: Holds funds during reservation periods
- **Rating System**: Records user feedback and space quality metrics

## Usage Flow

1. **Space Registration**: Owner registers parking space with location, capacity, and pricing
2. **Space Discovery**: Driver searches available spaces by criteria
3. **Reservation**: Driver books space for specified time period with payment
4. **Access**: Driver receives confirmation and access details
5. **Completion**: Reservation ends, payment released to owner
6. **Review**: Both parties can rate the transaction experience

## Contract Functions

The system provides comprehensive functions for:
- Space lifecycle management (register, update, deactivate)
- Reservation processing (create, modify, cancel)
- Payment handling (deposit, release, refund)
- Access control (verify, grant, revoke)
- Analytics (query history, calculate revenue)

## Security Features

- Owner-only access controls for space management
- Time-locked reservations to prevent conflicts
- Escrow protection for payment security
- Validation checks for all state transitions
- Emergency pause functionality for system maintenance

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for transactions

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Configuration

The project includes standard Clarinet configuration files:
- `Clarinet.toml`: Project and contract settings
- `settings/Devnet.toml`: Local development network configuration
- `settings/Testnet.toml`: Testnet deployment settings
- `settings/Mainnet.toml`: Production deployment settings

## Development

The contract is written in pure Clarity with no external dependencies or trait implementations. All logic is self-contained within a single contract file for simplicity and security.

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome. Please submit pull requests with detailed descriptions of changes.
