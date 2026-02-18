# Hardhat Smart Contract Project

A professional Hardhat development environment for Solidity smart contracts with comprehensive testing infrastructure.

## 📁 Project Structure

```
hardhat-project/
├── contracts/          # Solidity smart contracts
│   └── SampleContract.sol
├── test/              # Test files (unit & functional tests)
│   └── SampleContract.test.js
├── scripts/           # Deployment and utility scripts
│   └── deploy.js
├── hardhat.config.js  # Hardhat configuration
├── package.json       # Dependencies and scripts
└── README.md         # This file
```

## 🚀 Getting Started

### Prerequisites

- Node.js >= 16.0.0
- npm or yarn

### Installation

```bash
# Install dependencies
npm install

# Copy environment variables
cp .env.example .env
# Edit .env with your values
```

### Configuration

Edit `hardhat.config.js` to configure:
- Solidity compiler version and optimization settings
- Network configurations (mainnet, testnets, etc.)
- Gas reporter settings
- Etherscan API key for contract verification

## 🛠️ Development Commands

### Compile Contracts
```bash
npm run compile
```

### Run Tests
```bash
# Run all tests
npm test

# Run tests with gas reporting
REPORT_GAS=true npm test

# Run tests with coverage
npm run test:coverage
```

### Deploy Contracts

```bash
# Deploy to local Hardhat network
npm run node              # Start local node in one terminal
npm run deploy:localhost  # Deploy in another terminal

# Deploy to testnet/mainnet
npx hardhat run scripts/deploy.js --network sepolia
```

### Other Useful Commands

```bash
# Clean artifacts
npx hardhat clean

# List accounts
npx hardhat accounts

# Get help
npx hardhat help
```

## 📝 Testing Structure

The test suite includes:

### Unit Tests
- Test individual functions in isolation
- Verify expected behavior and edge cases
- Check access control and permissions

### Functional Tests
- Test complete workflows
- Verify contract interactions
- Ensure state transitions are correct

### Security Tests
- Access control validation
- Input validation
- Edge cases and boundary conditions

## 🔐 Security Best Practices

This project follows modern Solidity security patterns:

- ✅ Custom errors instead of revert strings (gas efficient)
- ✅ Access control modifiers
- ✅ Input validation
- ✅ Event emission for state changes
- ✅ NatSpec documentation
- ✅ Solidity 0.8.x built-in overflow protection

## 📊 Gas Optimization

- Compiler optimizer enabled (200 runs)
- Gas reporter available (set `REPORT_GAS=true`)
- Custom errors for gas savings
- Efficient storage patterns

## 🔍 Contract Verification

Contracts can be verified on Etherscan:

```bash
npx hardhat verify --network sepolia DEPLOYED_CONTRACT_ADDRESS "constructor_arg_1"
```

## 📚 Resources

- [Hardhat Documentation](https://hardhat.org/docs)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts)
- [Solidity Documentation](https://docs.soliditylang.org)
- [Ethers.js Documentation](https://docs.ethers.org)

## 🤝 Contributing

When adding new contracts:

1. Place contract files in `contracts/`
2. Add comprehensive tests in `test/`
3. Create deployment script in `scripts/`
4. Update this README with new information

## 📄 License

MIT
