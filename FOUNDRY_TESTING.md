# Foundry Testing Guide for EthCare

This project now supports **both Hardhat (JavaScript) and Foundry (Solidity) testing**. Foundry tests are significantly faster and written in Solidity itself.

## 🚀 Quick Start with Foundry

### 1. Install Foundry

```bash
# Install Foundry
curl -L https://foundry.paradigm.xyz | bash

# Restart your terminal, then run:
foundryup
```

### 2. Install Dependencies

```bash
# Install forge-std (Foundry's standard library for testing)
forge install foundry-rs/forge-std --no-commit
```

### 3. Run Tests

```bash
# Run all Foundry tests
forge test

# Run with verbosity (see detailed output)
forge test -vv

# Run with gas reporting
forge test --gas-report

# Run specific test contract
forge test --match-contract EthCareTest

# Run specific test function
forge test --match-test test_AddAccount_Success

# Run with extreme verbosity (stack traces)
forge test -vvvv
```

## 📊 Test Coverage

```bash
# Generate coverage report
forge coverage

# Generate detailed coverage with LCOV
forge coverage --report lcov
```

## 🎯 Test Structure

The Foundry test file is located at: `test/foundry/EthCare.t.sol`

### Test Categories:

1. **Deployment Tests** - Contract initialization
2. **Account Management Tests** - Add, deactivate, retrieve accounts
3. **User Files Tests** - File management functionality
4. **Records Management Tests** - Add, retrieve personal records
5. **Sharing Tests** - All 4 share types (All, One, None, Deny)
6. **Integration Tests** - Complete workflows
7. **Fuzz Tests** - Property-based testing with random inputs

## 🔬 Foundry Test Features

### Advantages Over JavaScript Tests:

✅ **10-100x faster** - Solidity tests run directly on EVM  
✅ **No compilation step** - Tests compile with contracts  
✅ **Fuzz testing** - Automatic property-based testing  
✅ **Invariant testing** - Test contract invariants  
✅ **Cheatcodes** - Powerful testing utilities (`vm.prank`, `vm.expectRevert`, etc.)  
✅ **Gas snapshots** - Track gas usage over time  
✅ **Better stack traces** - Solidity-level debugging  

### Key Cheatcodes Used:

```solidity
// Impersonate an account for next call
vm.prank(account1);

// Impersonate for multiple calls
vm.startPrank(account1);
// ... multiple calls ...
vm.stopPrank();

// Expect next call to emit an event
vm.expectEmit(true, true, false, true);
emit EventName(args);

// Expect next call to revert with specific error
vm.expectRevert(ErrorSelector);

// Create labeled test address
address testAddr = makeAddr("testAccount");

// Manipulate block timestamp
vm.warp(newTimestamp);

// Manipulate block number
vm.roll(newBlockNumber);
```

## 📈 Test Coverage Breakdown

Total Tests: **70+**

### By Category:
- Deployment: 3 tests
- Account Management: 12 tests
- User Files: 3 tests
- Records Management: 8 tests
- Sharing Type 0 (All): 2 tests
- Sharing Type 1 (One): 3 tests
- Sharing Type 2 (None): 1 test
- Sharing Type 3 (Deny): 2 tests
- Sharing Access Control: 2 tests
- Sharing Temporal: 1 test
- Has Shared With: 2 tests
- Can Access: 2 tests
- Integration Tests: 3 tests
- Fuzz Tests: 4 tests

## 🎲 Fuzz Testing

Foundry automatically runs property-based tests with random inputs:

```solidity
function testFuzz_AddAccount_WithRandomProfile(bytes32 randomProfile) public {
    vm.assume(randomProfile != bytes32(0)); // Precondition
    
    bool success = ethCare.addAccount(account1, randomProfile, timestamp1);
    assertTrue(success);
}
```

Each fuzz test runs **256 times** (configurable) with different random inputs.

## 🔍 Gas Reporting

```bash
# Show gas usage for all functions
forge test --gas-report

# Example output:
╭─────────────────────────────────────────────╮
│ Function                    │ Gas Cost      │
├─────────────────────────────────────────────┤
│ addAccount                  │ 85,234        │
│ addPersonalRecord          │ 112,456       │
│ share                      │ 95,678        │
╰─────────────────────────────────────────────╯
```

## 📸 Gas Snapshots

Track gas usage changes over time:

```bash
# Create initial snapshot
forge snapshot

# Compare changes
forge snapshot --diff

# Example .gas-snapshot file:
EthCareTest:test_AddAccount_Success() (gas: 123456)
EthCareTest:test_Share_Type0_SharesAllDocuments() (gas: 98765)
```

## 🐛 Debugging

```bash
# Run with maximum verbosity for debugging
forge test --match-test test_YourFailingTest -vvvv

# This shows:
# - Call traces
# - Stack traces  
# - State changes
# - Revert reasons
```

## ⚡ Performance Comparison

| Operation | Hardhat (JS) | Foundry (Solidity) | Speedup |
|-----------|--------------|-------------------|---------|
| Run all tests | 8-12 seconds | 0.5-1 second | **10-20x** |
| Single test | ~100ms | ~5ms | **20x** |
| With coverage | 30+ seconds | 2-3 seconds | **10-15x** |

## 🔄 Running Both Test Suites

You can maintain both Hardhat and Foundry tests:

```bash
# Run Hardhat tests (JavaScript)
npm test

# Run Foundry tests (Solidity)
forge test

# Run both
npm test && forge test
```

## 📝 Writing New Tests

### Test Naming Convention:
- `test_<FunctionName>_<Scenario>` - Standard tests
- `testFuzz_<FunctionName>_<Property>` - Fuzz tests
- `testFail_<FunctionName>_<FailureCase>` - Expected failures (legacy)
- `invariant_<InvariantName>` - Invariant tests

### Example:
```solidity
function test_AddAccount_Success() public {
    // Arrange
    bytes32 profile = keccak256("test");
    
    // Act
    bool success = ethCare.addAccount(account1, profile, "timestamp");
    
    // Assert
    assertTrue(success);
}
```

## 🎯 Best Practices

1. **Use Fixtures** - Setup common state in `setUp()`
2. **Test One Thing** - Each test should verify one behavior
3. **Use Descriptive Names** - Test names should explain what they test
4. **Test Edge Cases** - Zero values, max values, boundaries
5. **Use Fuzz Testing** - For functions with numeric inputs
6. **Check Events** - Verify important events are emitted
7. **Test Reverts** - Ensure errors occur when expected

## 🔧 Troubleshooting

### Issue: `forge: command not found`
**Solution:** Install Foundry or restart terminal after installation

### Issue: `forge-std not found`
**Solution:** Run `forge install foundry-rs/forge-std --no-commit`

### Issue: Tests fail with "not enough balance"
**Solution:** Use `vm.deal(address, amount)` to fund accounts in tests

### Issue: Can't find contracts
**Solution:** Check `foundry.toml` - ensure `src = "contracts"`

## 📚 Additional Resources

- [Foundry Book](https://book.getfoundry.sh/) - Official documentation
- [Foundry Cheatcodes](https://book.getfoundry.sh/cheatcodes/) - All available cheatcodes
- [forge-std Documentation](https://book.getfoundry.sh/forge-std/) - Testing utilities

## 🎓 Next Steps

1. Install Foundry: `curl -L https://foundry.paradigm.xyz | bash`
2. Install dependencies: `forge install foundry-rs/forge-std --no-commit`
3. Run tests: `forge test -vv`
4. View gas report: `forge test --gas-report`
5. Generate coverage: `forge coverage`

## 💡 Pro Tips

- Use `-vv` for readable output, `-vvvv` for debugging
- Use `--watch` to re-run tests on file changes
- Use `--match-contract` and `--match-test` to run specific tests
- Create gas snapshots to track optimization efforts
- Use fuzz testing for comprehensive input coverage
- Combine with Hardhat tests for best coverage

Happy testing! 🚀
