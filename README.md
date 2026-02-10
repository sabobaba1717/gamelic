## Overview

GameLic is a decentralized smart contract system that enables fair revenue distribution for game asset creators through blockchain-based licensing. Built on the Stacks blockchain using Clarity, this platform allows creators to register their game assets, set licensing terms, and automatically receive royalties when their assets are used.

## Key Features

### Asset Registration
- Register game assets with unique identifiers
- Store asset metadata including name, description, and asset type
- Track creator ownership on-chain
- Set initial pricing and licensing parameters

### Flexible Licensing Models
- Single-use licenses for one-time usage
- Time-based licenses with expiration dates
- Perpetual licenses for unlimited usage
- Revenue share agreements for ongoing projects
- Commercial and non-commercial license types

### Revenue Management
- Automatic royalty distribution to creators
- Platform fee handling
- License fee tracking and payment verification
- Withdrawal system for accumulated earnings
- Transparent revenue history

### License Verification
- On-chain proof of license ownership
- Expiration tracking for time-based licenses
- Usage rights validation
- Transfer capabilities for perpetual licenses
- License status queries

## How It Works

1. **Asset Creation**: Creators register their game assets (3D models, textures, audio, animations) with pricing and license terms
2. **License Purchase**: Game developers browse and purchase licenses for assets they want to use
3. **Automatic Payment**: License fees are automatically split between creator and platform
4. **Usage Rights**: Buyers receive on-chain proof of license with specified usage rights
5. **Revenue Collection**: Creators can withdraw accumulated earnings at any time

## Technical Architecture

- **Smart Contract**: Single Clarity contract managing all operations
- **Data Storage**: On-chain storage for assets, licenses, and revenue tracking
- **Security**: Owner-only functions and validation checks
- **Transparency**: All transactions and licenses publicly verifiable

## Use Cases

- Indie game developers licensing assets for their projects
- 3D artists monetizing character models and environments
- Sound designers distributing audio effects and music tracks
- Animation studios offering rigged characters and motion capture data
- Texture artists providing material libraries

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- STX tokens for contract deployment and operations

### Installation
```bash
git clone <repository-url>
cd gamelic
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## License Types

- **SINGLE_USE**: One-time usage rights, non-transferable
- **TIME_BASED**: Usage rights for specified duration
- **PERPETUAL**: Unlimited usage rights, transferable
- **REVENUE_SHARE**: Ongoing revenue split with creator

## Revenue Model

- Platform fee: Configurable percentage (default 5%)
- Creator earnings: Remaining percentage after platform fee
- All fees transparent and tracked on-chain

## Smart Contract Functions

### Public Functions
- `register-asset`: Register new game asset
- `purchase-license`: Buy license for an asset
- `transfer-license`: Transfer perpetual license to another user
- `withdraw-earnings`: Withdraw accumulated creator earnings
- `update-asset-price`: Modify asset pricing
- `deactivate-asset`: Remove asset from marketplace

### Read-Only Functions
- `get-asset-details`: Retrieve asset information
- `get-license-info`: Check license status and details
- `get-creator-earnings`: View creator balance
- `verify-license-active`: Validate license status
- `get-platform-stats`: View platform metrics

## Security Features

- Creator ownership verification
- License expiration enforcement
- Payment validation before license issuance
- Protected withdrawal functions
- Immutable license records

## Future Enhancements

- Multi-asset bundle licensing
- Subscription-based access models
- Creator reputation system
- Automated DMCA protection
- Cross-chain asset compatibility

## Contributing

Contributions are welcome. Please ensure all code passes `clarinet check` before submitting.

## Support

For questions or support, please open an issue in the repository.

---

Built with Clarity on Stacks blockchain for transparent and fair game asset licensing.
