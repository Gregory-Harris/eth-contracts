#!/bin/bash

# EthCare Foundry Setup Script
# This script initializes Foundry for the project

set -e

echo "=================================================="
echo "   EthCare - Foundry Setup Script"
echo "=================================================="
echo ""

# Check if Foundry is installed
if ! command -v forge &> /dev/null; then
    echo "❌ Foundry is not installed."
    echo ""
    echo "To install Foundry, run:"
    echo "  curl -L https://foundry.paradigm.xyz | bash"
    echo "  foundryup"
    echo ""
    exit 1
fi

echo "✅ Foundry is installed"
echo "   Version: $(forge --version)"
echo ""

# Install forge-std library
echo "📦 Installing forge-std library..."
if [ ! -d "lib/forge-std" ]; then
    forge install foundry-rs/forge-std --no-commit
    echo "✅ forge-std installed"
else
    echo "✅ forge-std already installed"
fi
echo ""

# Create remappings if needed
if [ ! -f "remappings.txt" ]; then
    echo "📝 Creating remappings.txt..."
    echo "forge-std/=lib/forge-std/src/" > remappings.txt
    echo "@openzeppelin/=lib/openzeppelin-contracts/" >> remappings.txt
    echo "✅ remappings.txt created"
else
    echo "✅ remappings.txt already exists"
fi
echo ""

# Create .gitignore entries for Foundry
if ! grep -q "cache_foundry" .gitignore 2>/dev/null; then
    echo "📝 Updating .gitignore for Foundry..."
    echo "" >> .gitignore
    echo "# Foundry" >> .gitignore
    echo "cache_foundry/" >> .gitignore
    echo "out/" >> .gitignore
    echo "lib/" >> .gitignore
    echo "*.gas-snapshot" >> .gitignore
    echo "✅ .gitignore updated"
else
    echo "✅ .gitignore already configured for Foundry"
fi
echo ""

# Build contracts
echo "🔨 Building contracts with Foundry..."
forge build
echo "✅ Contracts built successfully"
echo ""

# Run tests
echo "🧪 Running Foundry tests..."
forge test -vv
echo ""

# Show test summary
echo "=================================================="
echo "   Setup Complete! 🎉"
echo "=================================================="
echo ""
echo "Available commands:"
echo "  forge test              - Run all tests"
echo "  forge test -vv          - Run tests with output"
echo "  forge test --gas-report - Show gas usage"
echo "  forge coverage          - Generate coverage report"
echo "  forge snapshot          - Create gas snapshot"
echo ""
echo "See FOUNDRY_TESTING.md for detailed documentation"
echo ""
