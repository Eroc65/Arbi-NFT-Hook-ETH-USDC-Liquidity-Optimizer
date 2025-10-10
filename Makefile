.PHONY: build test clean deploy-testnet deploy-mainnet help

help: ## Display this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

install: ## Install dependencies
	forge install foundry-rs/forge-std --no-commit
	forge install OpenZeppelin/openzeppelin-contracts --no-commit

build: ## Build contracts
	forge build

test: ## Run tests
	forge test -vv

test-gas: ## Run tests with gas reporting
	forge test --gas-report

coverage: ## Generate coverage report
	forge coverage

clean: ## Clean build artifacts
	forge clean
	rm -rf out cache

deploy-testnet: ## Deploy to Arbitrum Goerli
	@echo "Deploying to Arbitrum Goerli..."
	forge script script/Deploy.s.sol:DeployScript \
		--rpc-url $(ARBITRUM_GOERLI_RPC_URL) \
		--broadcast

deploy-mainnet: ## Deploy to Arbitrum Mainnet
	@echo "WARNING: Deploying to Arbitrum Mainnet"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		forge script script/Deploy.s.sol:DeployScript \
			--rpc-url $(ARBITRUM_RPC_URL) \
			--broadcast \
			--verify; \
	fi

verify: ## Verify contracts on Arbiscan
	forge verify-contract --chain-id 42161 $(CONTRACT_ADDRESS) $(CONTRACT_NAME) \
		--etherscan-api-key $(ARBISCAN_API_KEY)

snapshot: ## Generate gas snapshot
	forge snapshot

fmt: ## Format code
	forge fmt

lint: ## Lint code
	forge fmt --check

slither: ## Run Slither static analysis
	slither .

audit: ## Run security audit tools
	@echo "Running security checks..."
	slither . || true
	@echo "Manual audit recommended before production deployment"

docs: ## Generate documentation
	forge doc

update: ## Update dependencies
	forge update
