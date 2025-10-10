# Contributing to Arbi NFT Hook

Thank you for your interest in contributing! This document provides guidelines for contributing to the project.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer.git`
3. Create a branch: `git checkout -b feature/your-feature-name`
4. Make your changes
5. Test thoroughly
6. Submit a pull request

## Development Setup

### Prerequisites
- Foundry (latest version)
- Git
- Node.js 18+ (optional, for scripts)

### Installation
```bash
# Install Foundry
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Clone repository
git clone <repo-url>
cd Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer

# Build contracts
forge build

# Run tests
forge test
```

## Code Style

### Solidity
- Follow [Solidity Style Guide](https://docs.soliditylang.org/en/latest/style-guide.html)
- Use 4 spaces for indentation
- Maximum line length: 120 characters
- Use NatSpec comments for all public/external functions
- Order: pragma, imports, interfaces, libraries, contracts

### Naming Conventions
- Contracts: PascalCase (e.g., `ArbiNFTHook`)
- Functions: camelCase (e.g., `collectFees`)
- Variables: camelCase (e.g., `currentTick`)
- Constants: UPPER_SNAKE_CASE (e.g., `MAX_SNAPSHOTS`)
- Internal functions: prefix with `_` (e.g., `_calculateVolatility`)

### Comments
```solidity
/// @notice User-facing description of function
/// @dev Technical implementation details
/// @param paramName Description of parameter
/// @return returnValue Description of return value
function exampleFunction(uint256 paramName) external returns (uint256 returnValue) {
    // Implementation comments for complex logic
}
```

## Testing

### Test Coverage
- All new features must include tests
- Aim for >80% test coverage
- Test both success and failure cases
- Include edge cases

### Writing Tests
```solidity
contract MyTest is Test {
    function setUp() public {
        // Setup test environment
    }
    
    function testFeatureName() public {
        // Arrange
        // Act
        // Assert
    }
    
    function testRevertCondition() public {
        vm.expectRevert("Error message");
        // Call function that should revert
    }
}
```

### Running Tests
```bash
# All tests
forge test

# Specific test
forge test --match-test testFeatureName

# With gas reporting
forge test --gas-report

# With coverage
forge coverage
```

## Pull Request Process

### Before Submitting
- [ ] Code compiles without errors
- [ ] All tests pass
- [ ] New tests added for new features
- [ ] Code follows style guide
- [ ] Documentation updated
- [ ] Gas optimization considered
- [ ] Security implications reviewed

### PR Template
```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Testing
Description of tests added/modified

## Checklist
- [ ] Code compiles
- [ ] Tests pass
- [ ] Documentation updated
- [ ] No security issues introduced
```

### Review Process
1. Submit PR with clear description
2. Automated tests run
3. Code review by maintainers
4. Address feedback
5. Approval and merge

## Feature Requests

### Proposing Features
1. Check existing issues/discussions
2. Open new issue with:
   - Clear description
   - Use case
   - Proposed solution
   - Alternatives considered
3. Discuss with maintainers
4. Get approval before implementing

### Feature Priorities
- Security improvements: High
- Gas optimizations: High
- New features: Medium
- Code refactoring: Medium
- Documentation: Medium
- Examples: Low

## Bug Reports

### Reporting Bugs
1. Check if bug already reported
2. Create issue with:
   - Clear title
   - Steps to reproduce
   - Expected vs actual behavior
   - Environment details
   - Code snippets/logs

### Bug Template
```markdown
**Description**
Clear description of bug

**To Reproduce**
1. Step 1
2. Step 2
3. ...

**Expected Behavior**
What should happen

**Actual Behavior**
What actually happens

**Environment**
- Solidity version:
- Network:
- Transaction hash (if applicable):

**Additional Context**
Any other relevant information
```

## Security Issues

**DO NOT open public issues for security vulnerabilities!**

Instead:
1. Email maintainers privately
2. Or use GitHub Security Advisories
3. Include detailed description
4. Wait for response before disclosure

See [SECURITY.md](SECURITY.md) for more details.

## Code Review Guidelines

### For Reviewers
- Be respectful and constructive
- Focus on code, not the person
- Explain reasoning for suggestions
- Approve if no major issues
- Request changes if needed

### Review Checklist
- [ ] Code is clear and maintainable
- [ ] Tests are comprehensive
- [ ] No obvious security issues
- [ ] Gas optimization reasonable
- [ ] Documentation adequate
- [ ] Follows project style

## Git Commit Messages

### Format
```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation
- `style`: Formatting
- `refactor`: Code restructuring
- `test`: Adding tests
- `chore`: Maintenance

### Examples
```
feat(hook): add automated fee collection

Implements automatic fee collection after swaps to maximize returns.
Hook now collects fees without user intervention.

Closes #123
```

```
fix(oracle): prevent overflow in volatility calculation

Cap volatility calculation to prevent overflow with extreme prices.

Fixes #456
```

## Documentation

### What to Document
- Public APIs
- Configuration options
- Architecture decisions
- Security considerations
- Usage examples
- Migration guides

### Documentation Standards
- Clear and concise
- Include code examples
- Link to related docs
- Keep up to date
- Use proper markdown formatting

## Performance Considerations

### Gas Optimization
- Minimize storage operations
- Use view functions when possible
- Batch operations
- Optimize loops
- Consider storage packing

### Best Practices
```solidity
// Good: Cache storage reads
uint256 cachedValue = storageVar;
for (uint256 i = 0; i < cachedValue; i++) {
    // Use cachedValue
}

// Bad: Multiple storage reads
for (uint256 i = 0; i < storageVar; i++) {
    // Reads storageVar each iteration
}
```

## Community

### Communication Channels
- GitHub Issues: Bug reports, features
- GitHub Discussions: Questions, ideas
- Pull Requests: Code contributions

### Code of Conduct
- Be respectful and professional
- Welcome newcomers
- Accept constructive criticism
- Focus on what's best for the project
- No harassment or discrimination

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

## Questions?

If you have questions about contributing:
1. Check existing documentation
2. Search closed issues
3. Open a discussion
4. Ask in pull request comments

Thank you for contributing to Arbi NFT Hook! 🚀
