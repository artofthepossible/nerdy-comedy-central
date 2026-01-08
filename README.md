# 🤓 Nerdy Comedy Central Agent

Your containerized AI comedian bringing nerdy humor to the world of technology, with enterprise-grade security and AWS Bedrock integration.

## 🎭 Overview

The Nerdy Comedy Central Agent is a specialized AI comedian that combines:
- Deep technical knowledge across programming, DevOps, and cloud computing
- Clever wordplay and puns based on technical concepts
- Self-aware humor about the challenges developers face
- Enterprise-grade security with AWS KMS encryption
- Docker sandbox execution for isolated runtime
- Terraform-managed infrastructure deployment

## ✨ Features

- **AWS Bedrock Integration**: Powered by Claude 3.5 Sonnet for intelligent humor generation
- **KMS Encryption**: End-to-end encryption for secure joke delivery
- **Docker Sandbox**: Isolated container execution with security constraints
- **Terraform Deployment**: Infrastructure as Code for AWS deployment
- **IAM Access Controls**: Fine-grained permissions and role-based access
- **Go 1.24 Alpine**: Lightweight, secure base images from dhi.io
- **Multi-stage Builds**: Optimized Docker images for dev and production
- **Health Monitoring**: Built-in health checks and CloudWatch integration
- **Hot Reloading**: Development environment with automatic code reload

## 🏗️ Architecture

```
┌─────────────────┐
│   User/Client   │
└────────┬────────┘
         │
         ▼
┌─────────────────────────────────────┐
│   Docker Container (Sandbox)        │
│  ┌──────────────────────────────┐   │
│  │   Go Application (Port 8080) │   │
│  │   - HTTP Server              │   │
│  │   - Health Checks            │   │
│  │   - Joke Generation          │   │
│  └──────────┬───────────────────┘   │
└─────────────┼───────────────────────┘
              │
              ▼
    ┌─────────────────┐
    │   AWS Services  │
    ├─────────────────┤
    │ • Bedrock Agent │
    │ • KMS Encryption│
    │ • CloudWatch    │
    │ • IAM Roles     │
    │ • S3 Storage    │
    └─────────────────┘
```

## 🚀 Quick Start

### Prerequisites

- Go 1.24+
- Docker & Docker Compose
- AWS Account with Bedrock access
- Terraform 1.6+
- AWS CLI configured

### Local Development

1. **Clone the repository**
   ```bash
   git clone https://github.com/artofthepossible/nerdy-comedy-central.git
   cd nerdy-comedy-central
   ```

2. **Configure environment**
   ```bash
   cp .env.example .env
   # Edit .env with your configuration
   ```

3. **Run with Docker Compose (without AWS)**
   ```bash
   # Build and start the agent
   docker compose up --build

   # Or in detached mode
   docker compose up -d --build

   # View logs
   docker compose logs -f nerdy-agent
   ```

4. **Run in development mode with hot reload**
   ```bash
   docker compose --profile development up nerdy-agent-dev
   ```

5. **Test the agent**
   ```bash
   # Health check
   curl http://localhost:8080/health

   # Get agent info
   curl http://localhost:8080/

   # Generate a joke
   curl -X POST http://localhost:8080/joke \
     -H "Content-Type: application/json" \
     -d '{
       "topic": "Docker containers",
       "context": "My container keeps crashing in production"
     }'
   ```

### Running in Sandbox Mode

For enhanced security with additional constraints:

```bash
docker compose -f docker-compose.sandbox.yml up --build
```

The sandbox configuration includes:
- Read-only root filesystem
- Dropped capabilities
- Resource limits (1 CPU, 512MB RAM)
- PID limits
- Network isolation

## ☁️ AWS Deployment

### 1. Deploy Infrastructure with Terraform

```bash
cd terraform

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply

# Save the outputs
terraform output -json > outputs.json
```

### 2. Configure Environment

After Terraform deployment, update your `.env` file with the outputs:

```bash
# Extract values from Terraform outputs
export BEDROCK_AGENT_ID=$(terraform output -raw bedrock_agent_id)
export BEDROCK_AGENT_ALIAS_ID=$(terraform output -raw bedrock_agent_alias_id)
export KMS_KEY_ID=$(terraform output -raw kms_key_id)
export AWS_REGION=$(terraform output -raw aws_region)

# Update .env file
cat >> .env << EOF
BEDROCK_AGENT_ID=${BEDROCK_AGENT_ID}
BEDROCK_AGENT_ALIAS_ID=${BEDROCK_AGENT_ALIAS_ID}
KMS_KEY_ID=${KMS_KEY_ID}
AWS_REGION=${AWS_REGION}
EOF
```

### 3. Deploy Container (Optional)

If you enabled ECS deployment in Terraform:

```bash
# Build and tag the image
docker build -t nerdy-agent:latest .

# Tag for ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com

docker tag nerdy-agent:latest \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com/nerdy-agent:latest

# Push to ECR
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/nerdy-agent:latest

# Deploy to ECS (Terraform handles this if enable_container_deployment=true)
```

## 🛠️ Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `PORT` | HTTP server port | `8080` |
| `AI_MODEL` | Bedrock model identifier | `anthropic.claude-3-5-sonnet-20241022-v2:0` |
| `AI_MAX_TOKENS` | Maximum response tokens | `4000` |
| `AI_TEMPERATURE` | Response randomness (0.0-1.0) | `0.8` |
| `AWS_REGION` | AWS region | `us-east-1` |
| `BEDROCK_AGENT_ID` | Bedrock agent ID | (from Terraform) |
| `BEDROCK_AGENT_ALIAS_ID` | Bedrock agent alias ID | (from Terraform) |
| `KMS_KEY_ID` | KMS key for encryption | (from Terraform) |

### Terraform Variables

Key variables in `terraform/variables.tf`:

- `aws_region`: AWS deployment region
- `environment`: Environment name (dev, staging, production)
- `agent_name`: Bedrock agent name
- `foundation_model`: AI model to use
- `enable_container_deployment`: Enable ECS/Fargate deployment
- `log_retention_days`: CloudWatch log retention period

## 📡 API Endpoints

### `GET /`
Returns agent information and available endpoints.

**Response:**
```json
{
  "name": "Nerdy Comedy Central Agent",
  "description": "Your containerized comedian...",
  "version": "1.0.0",
  "endpoints": {...},
  "features": [...]
}
```

### `GET /health`
Health check endpoint for monitoring.

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2026-01-08T12:00:00Z",
  "service": "nerdy-agent"
}
```

### `POST /joke`
Generate a nerdy joke based on topic and context.

**Request:**
```json
{
  "topic": "Docker containers",
  "context": "deployment challenges"
}
```

**Response:**
```json
{
  "joke": "Why do Docker containers never argue? They always containerize their differences!",
  "timestamp": "2026-01-08T12:00:00Z",
  "model": "anthropic.claude-3-5-sonnet-20241022-v2:0",
  "encrypted": true
}
```

## 🔒 Security Features

### Docker Sandbox
- Non-root user execution
- Read-only root filesystem
- Dropped Linux capabilities
- Resource limits (CPU, memory, PIDs)
- Network isolation options

### AWS Security
- **KMS Encryption**: All responses encrypted at rest
- **IAM Roles**: Least-privilege access controls
- **VPC Isolation**: Private subnet deployment
- **CloudWatch**: Comprehensive logging and monitoring
- **S3 Encryption**: Server-side encryption for resources

### Access Controls
- IAM role-based access
- KMS key policies
- Service-specific permissions
- Audit logging via CloudTrail

## 🧪 Development

### Local Development with Hot Reload

```bash
# Start development container
docker compose --profile development up

# Or run directly with Go
go mod download
go run main.go
```

### Building

```bash
# Build binary
go build -o nerdy-agent main.go

# Build Docker image
docker build -t nerdy-agent:latest .

# Build specific stage
docker build --target development -t nerdy-agent:dev .
```

### Testing

```bash
# Run tests
go test ./...

# With coverage
go test -cover ./...

# Generate coverage report
go test -coverprofile=coverage.out ./...
go tool cover -html=coverage.out
```

## 📊 Monitoring

### CloudWatch Logs
All agent activity is logged to CloudWatch:
```bash
aws logs tail /aws/bedrock/agents/nerdy-comedy-central --follow
```

### Metrics
Monitor via CloudWatch:
- Agent invocations
- Response times
- Error rates
- Resource utilization

### Health Checks
Docker health checks run every 30 seconds:
```bash
docker inspect --format='{{.State.Health.Status}}' nerdy-agent
```

## 🎨 Joke Categories

The agent specializes in:
- **Docker & Containers**: Image pulls, registries, orchestration
- **Kubernetes**: Pods, deployments, configuration complexity
- **Cloud Providers**: AWS, Azure, GCP peculiarities
- **CI/CD**: Pipeline failures, deployment drama
- **Programming**: Language quirks, debugging humor
- **DevOps**: Infrastructure as Code, automation
- **Databases**: Data persistence, query optimization
- **Networking**: Protocols, security, connectivity

## 🤝 Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📝 License

MIT License - see LICENSE file for details

## 🙏 Acknowledgments

- Based on the [container-nerdy-central](https://github.com/artofthepossible/cagent-comedy-central) agent
- Powered by AWS Bedrock and Claude
- Built with Go 1.24 and Alpine Linux
- DHI base images for security and performance

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/artofthepossible/nerdy-comedy-central/issues)
- **Documentation**: This README and inline code comments
- **Community**: Contributions and feedback welcome!

---

**Remember**: Good nerdy humor is specific, technically grounded, and relatable! 🎭🤓
