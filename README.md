# Decentralized Maker Space Resource Sharing

## Overview

The Decentralized Maker Space Resource Sharing system is a blockchain-based platform built on the Stacks network using Clarity smart contracts. This system enables maker spaces to share resources efficiently by implementing a credit-based system for tool usage tracking and resource allocation.

## Architecture

### System Components

The platform consists of two core smart contracts:

1. **Tool Credits Contract** (`tool-credits.clar`)
   - Manages a credit-based economy for tool usage
   - Handles minting, burning, and transferring of credits
   - Provides administrative controls for credit management
   - Tracks credit balances and transaction history

2. **Usage Tracker Contract** (`usage-tracker.clar`)
   - Records and monitors tool usage across maker spaces
   - Enforces credit spending requirements for tool access
   - Maintains usage statistics and historical data
   - Provides querying capabilities for usage analytics

### Key Features

- **Credit-Based System**: Users earn and spend credits to access shared tools
- **Decentralized Management**: No central authority controls resource allocation
- **Usage Tracking**: Comprehensive logging of tool usage patterns
- **Administrative Controls**: Managed access for maker space operators
- **Event Logging**: Complete audit trail of all system activities

## Smart Contracts

### Tool Credits Contract

**Primary Functions:**
- `mint-credits`: Issue new credits to users
- `burn-credits`: Remove credits from circulation
- `transfer-credits`: Move credits between users
- `get-balance`: Query user credit balance
- `get-total-supply`: Check total credits in circulation

**Administrative Functions:**
- Contract deployment and initialization
- Admin-only credit minting capabilities
- Emergency controls for system management

### Usage Tracker Contract

**Primary Functions:**
- `record-usage`: Log tool usage and deduct credits
- `get-usage-stats`: Retrieve usage statistics
- `get-user-usage`: Query individual user usage history
- `set-tool-cost`: Configure credit cost per tool usage
- `validate-access`: Check if user has sufficient credits

**Integration Features:**
- Credit verification before tool access
- Automatic credit deduction on usage
- Usage pattern analytics
- Resource availability tracking

## Technology Stack

- **Blockchain**: Stacks Network
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Suite
- **Version Control**: Git/GitHub

## Development Setup

### Prerequisites

- Node.js (v16 or later)
- Clarinet CLI tool
- Git

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/ayodejialatishe/decentralized-maker-space-resource-sharing.git
   cd decentralized-maker-space-resource-sharing
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Verify Clarinet installation:
   ```bash
   clarinet --version
   ```

### Development Workflow

1. **Contract Development**: Create and modify `.clar` files in the `contracts/` directory
2. **Testing**: Write tests in the `tests/` directory using Clarinet test framework
3. **Validation**: Run `clarinet check` to validate contract syntax
4. **Local Testing**: Use `clarinet test` to run the test suite

## Usage Examples

### Minting Credits (Admin Only)

```clarity
(contract-call? .tool-credits mint-credits 'SP1ABCD... u1000)
```

### Recording Tool Usage

```clarity
(contract-call? .usage-tracker record-usage 'SP1ABCD... "3d-printer" u50)
```

### Checking Credit Balance

```clarity
(contract-call? .tool-credits get-balance 'SP1ABCD...)
```

## Testing

The project includes comprehensive test suites for both smart contracts:

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Run specific test file
clarinet test tests/tool-credits_test.ts
```

## Deployment

### Local Development

1. Start Clarinet console:
   ```bash
   clarinet console
   ```

2. Deploy contracts in the console environment
3. Test contract interactions

### Testnet Deployment

1. Configure network settings in `settings/Testnet.toml`
2. Deploy using Clarinet deployment tools
3. Verify contract deployment on Stacks Explorer

### Mainnet Deployment

1. Configure production settings in `settings/Mainnet.toml`
2. Perform security audit and testing
3. Deploy to Stacks mainnet
4. Monitor contract performance and usage

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes and add tests
4. Ensure all tests pass: `clarinet test`
5. Commit your changes: `git commit -m 'Add amazing feature'`
6. Push to the branch: `git push origin feature/amazing-feature`
7. Submit a pull request

## Security Considerations

- All administrative functions are protected by access controls
- Credit operations include overflow protection
- Input validation prevents malicious transactions
- Event logging provides complete audit trails
- Regular security audits recommended

## License

This project is open source and available under the [MIT License](LICENSE).

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Review the documentation
- Check existing discussions and solutions

## Roadmap

- [ ] Multi-signature admin controls
- [ ] Cross-chain compatibility
- [ ] Mobile application interface
- [ ] Integration with IoT sensors
- [ ] Advanced analytics dashboard
- [ ] Governance token implementation

---

Built with ❤️ for the maker space community using Stacks and Clarity.
