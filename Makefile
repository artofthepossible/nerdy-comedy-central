.PHONY: help build run test clean docker-build docker-run docker-stop terraform-init terraform-plan terraform-apply terraform-destroy

# Default target
.DEFAULT_GOAL := help

# Variables
APP_NAME := nerdy-agent
DOCKER_IMAGE := nerdy-agent:latest
DOCKER_IMAGE_DEV := nerdy-agent:dev
GO_FILES := $(shell find . -name '*.go' -not -path './vendor/*')

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# ============================================
# Local Development
# ============================================

build: ## Build the Go binary
	@echo "Building $(APP_NAME)..."
	go build -o $(APP_NAME) main.go
	@echo "Build complete: ./$(APP_NAME)"

run: ## Run the application locally
	@echo "Running $(APP_NAME)..."
	go run main.go

test: ## Run tests
	@echo "Running tests..."
	go test -v ./...

test-coverage: ## Run tests with coverage
	@echo "Running tests with coverage..."
	go test -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out -o coverage.html
	@echo "Coverage report generated: coverage.html"

clean: ## Clean build artifacts
	@echo "Cleaning..."
	rm -f $(APP_NAME)
	rm -f coverage.out coverage.html
	rm -rf tmp/
	@echo "Clean complete"

lint: ## Run linters
	@echo "Running linters..."
	golangci-lint run

format: ## Format Go code
	@echo "Formatting code..."
	go fmt ./...
	gofmt -s -w $(GO_FILES)

# ============================================
# Docker Operations
# ============================================

docker-build: ## Build Docker image
	@echo "Building Docker image..."
	docker build -t $(DOCKER_IMAGE) .
	@echo "Docker image built: $(DOCKER_IMAGE)"

docker-build-dev: ## Build development Docker image
	@echo "Building development Docker image..."
	docker build --target development -t $(DOCKER_IMAGE_DEV) .
	@echo "Docker image built: $(DOCKER_IMAGE_DEV)"

docker-run: ## Run Docker container
	@echo "Starting Docker container..."
	docker compose up -d
	@echo "Container started. View logs: make docker-logs"

docker-run-dev: ## Run development Docker container
	@echo "Starting development Docker container..."
	docker compose --profile development up nerdy-agent-dev
	@echo "Development container started with hot reload"

docker-run-sandbox: ## Run Docker container in sandbox mode
	@echo "Starting Docker container in sandbox mode..."
	docker compose -f docker-compose.sandbox.yml up -d
	@echo "Sandbox container started. View logs: make docker-logs-sandbox"

docker-stop: ## Stop Docker container
	@echo "Stopping Docker container..."
	docker compose down
	@echo "Container stopped"

docker-stop-sandbox: ## Stop sandbox Docker container
	@echo "Stopping sandbox Docker container..."
	docker compose -f docker-compose.sandbox.yml down
	@echo "Sandbox container stopped"

docker-logs: ## View Docker container logs
	docker compose logs -f nerdy-agent

docker-logs-sandbox: ## View sandbox Docker container logs
	docker compose -f docker-compose.sandbox.yml logs -f nerdy-agent-sandbox

docker-shell: ## Open shell in running container
	docker compose exec nerdy-agent sh

docker-clean: ## Remove Docker images and containers
	@echo "Cleaning Docker resources..."
	docker compose down -v
	docker compose -f docker-compose.sandbox.yml down -v
	docker rmi $(DOCKER_IMAGE) $(DOCKER_IMAGE_DEV) 2>/dev/null || true
	@echo "Docker cleanup complete"

# ============================================
# Terraform Operations
# ============================================

terraform-init: ## Initialize Terraform
	@echo "Initializing Terraform..."
	cd terraform && terraform init
	@echo "Terraform initialized"

terraform-validate: ## Validate Terraform configuration
	@echo "Validating Terraform configuration..."
	cd terraform && terraform validate
	@echo "Terraform configuration is valid"

terraform-plan: ## Plan Terraform changes
	@echo "Planning Terraform changes..."
	cd terraform && terraform plan
	@echo "Terraform plan complete"

terraform-apply: ## Apply Terraform changes
	@echo "Applying Terraform changes..."
	cd terraform && terraform apply
	@echo "Terraform apply complete"

terraform-destroy: ## Destroy Terraform resources
	@echo "Destroying Terraform resources..."
	cd terraform && terraform destroy
	@echo "Terraform destroy complete"

terraform-output: ## Show Terraform outputs
	@echo "Terraform outputs:"
	cd terraform && terraform output

terraform-format: ## Format Terraform files
	@echo "Formatting Terraform files..."
	cd terraform && terraform fmt -recursive
	@echo "Terraform formatting complete"

# ============================================
# Testing & Verification
# ============================================

test-health: ## Test health endpoint
	@echo "Testing health endpoint..."
	curl -s http://localhost:8080/health | jq .

test-joke: ## Test joke endpoint
	@echo "Testing joke endpoint..."
	curl -s -X POST http://localhost:8080/joke \
		-H "Content-Type: application/json" \
		-d '{"topic":"Docker","context":"containers"}' | jq .

test-all-endpoints: ## Test all endpoints
	@echo "Testing all endpoints..."
	@echo "\n=== Root Endpoint ==="
	curl -s http://localhost:8080/ | jq .
	@echo "\n=== Health Endpoint ==="
	curl -s http://localhost:8080/health | jq .
	@echo "\n=== Joke Endpoint ==="
	curl -s -X POST http://localhost:8080/joke \
		-H "Content-Type: application/json" \
		-d '{"topic":"Kubernetes","context":"pod failures"}' | jq .

# ============================================
# Dependencies
# ============================================

deps: ## Download Go dependencies
	@echo "Downloading dependencies..."
	go mod download
	go mod verify
	@echo "Dependencies downloaded"

deps-update: ## Update Go dependencies
	@echo "Updating dependencies..."
	go get -u ./...
	go mod tidy
	@echo "Dependencies updated"

deps-vendor: ## Vendor dependencies
	@echo "Vendoring dependencies..."
	go mod vendor
	@echo "Dependencies vendored"

# ============================================
# Complete Workflows
# ============================================

local-setup: deps ## Setup local development environment
	@echo "Setting up local development environment..."
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo "Created .env from .env.example - please update with your values"; \
	fi
	@echo "Local setup complete"

deploy-local: docker-build docker-run ## Build and run locally with Docker
	@echo "Local deployment complete"
	@echo "Test with: make test-all-endpoints"

deploy-sandbox: docker-build docker-run-sandbox ## Build and run in sandbox mode
	@echo "Sandbox deployment complete"
	@echo "Test with: make test-all-endpoints"

deploy-aws: terraform-init terraform-apply ## Deploy to AWS with Terraform
	@echo "AWS deployment complete"
	@echo "Run 'make terraform-output' to see deployment details"

all: clean build test docker-build ## Run all build steps
	@echo "All build steps complete"
