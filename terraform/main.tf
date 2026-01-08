terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "s3" {
    bucket         = var.terraform_state_bucket
    key            = "nerdy-agent/terraform.tfstate"
    region         = var.aws_region
    encrypt        = true
    kms_key_id     = var.terraform_state_kms_key_id
    dynamodb_table = var.terraform_lock_table
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "nerdy-comedy-central"
      ManagedBy   = "terraform"
      Environment = var.environment
      Repository  = "https://github.com/artofthepossible/nerdy-comedy-central"
    }
  }
}

# ============================================
# Data Sources
# ============================================

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# ============================================
# KMS Key for Encryption
# ============================================

resource "aws_kms_key" "nerdy_agent" {
  description             = "KMS key for Nerdy Comedy Central Agent encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Name = "${var.agent_name}-kms-key"
  }
}

resource "aws_kms_alias" "nerdy_agent" {
  name          = "alias/${var.agent_name}"
  target_key_id = aws_kms_key.nerdy_agent.key_id
}

resource "aws_kms_key_policy" "nerdy_agent" {
  key_id = aws_kms_key.nerdy_agent.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow Bedrock Agent to use the key"
        Effect = "Allow"
        Principal = {
          Service = "bedrock.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "bedrock.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      },
      {
        Sid    = "Allow agent execution role to use the key"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.nerdy_agent_execution.arn
        }
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================
# IAM Roles and Policies
# ============================================

# Bedrock Agent Execution Role
resource "aws_iam_role" "nerdy_agent_execution" {
  name               = "${var.agent_name}-execution-role"
  assume_role_policy = data.aws_iam_policy_document.bedrock_assume_role.json

  tags = {
    Name = "${var.agent_name}-execution-role"
  }
}

data "aws_iam_policy_document" "bedrock_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:bedrock:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:agent/*"]
    }
  }
}

# Policy for Bedrock model access
resource "aws_iam_role_policy" "bedrock_model_access" {
  name = "${var.agent_name}-bedrock-model-access"
  role = aws_iam_role.nerdy_agent_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ]
        Resource = [
          "arn:aws:bedrock:${data.aws_region.current.name}::foundation-model/${var.foundation_model}"
        ]
      }
    ]
  })
}

# Policy for KMS encryption
resource "aws_iam_role_policy" "kms_access" {
  name = "${var.agent_name}-kms-access"
  role = aws_iam_role.nerdy_agent_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.nerdy_agent.arn
      }
    ]
  })
}

# CloudWatch Logs policy
resource "aws_iam_role_policy" "cloudwatch_logs" {
  name = "${var.agent_name}-cloudwatch-logs"
  role = aws_iam_role.nerdy_agent_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/bedrock/agents/${var.agent_name}*"
      }
    ]
  })
}

# ============================================
# CloudWatch Log Group
# ============================================

resource "aws_cloudwatch_log_group" "nerdy_agent" {
  name              = "/aws/bedrock/agents/${var.agent_name}"
  retention_in_days = var.log_retention_days
  kms_key_id        = aws_kms_key.nerdy_agent.arn

  tags = {
    Name = "${var.agent_name}-logs"
  }
}

# ============================================
# S3 Bucket for Agent Resources
# ============================================

resource "aws_s3_bucket" "nerdy_agent_resources" {
  bucket = "${var.agent_name}-resources-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name = "${var.agent_name}-resources"
  }
}

resource "aws_s3_bucket_versioning" "nerdy_agent_resources" {
  bucket = aws_s3_bucket.nerdy_agent_resources.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "nerdy_agent_resources" {
  bucket = aws_s3_bucket.nerdy_agent_resources.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.nerdy_agent.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "nerdy_agent_resources" {
  bucket = aws_s3_bucket.nerdy_agent_resources.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ============================================
# Bedrock Agent
# ============================================

resource "aws_bedrockagent_agent" "nerdy_comedian" {
  agent_name              = var.agent_name
  agent_resource_role_arn = aws_iam_role.nerdy_agent_execution.arn
  foundation_model        = var.foundation_model
  description             = "Nerdy Comedy Central Agent - AI comedian specializing in technical humor"

  instruction = var.agent_instruction

  customer_encryption_key_arn = aws_kms_key.nerdy_agent.arn

  idle_session_ttl_in_seconds = 600

  tags = {
    Name = var.agent_name
  }

  depends_on = [
    aws_iam_role_policy.bedrock_model_access,
    aws_iam_role_policy.kms_access,
    aws_iam_role_policy.cloudwatch_logs
  ]
}

# Prepare the agent
resource "aws_bedrockagent_agent_alias" "nerdy_comedian" {
  agent_alias_name = var.agent_alias_name
  agent_id         = aws_bedrockagent_agent.nerdy_comedian.agent_id
  description      = "Production alias for Nerdy Comedy Central Agent"

  tags = {
    Name = "${var.agent_name}-alias"
  }
}

# ============================================
# ECS/Fargate Configuration (Optional)
# ============================================

# VPC for container deployment
resource "aws_vpc" "nerdy_agent" {
  count = var.enable_container_deployment ? 1 : 0

  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.agent_name}-vpc"
  }
}

resource "aws_subnet" "nerdy_agent_private" {
  count = var.enable_container_deployment ? 2 : 0

  vpc_id            = aws_vpc.nerdy_agent[0].id
  cidr_block        = "10.0.${count.index + 1}.0/24"
  availability_zone = data.aws_availability_zones.available[0].names[count.index]

  tags = {
    Name = "${var.agent_name}-private-subnet-${count.index + 1}"
  }
}

data "aws_availability_zones" "available" {
  count = var.enable_container_deployment ? 1 : 0
  state = "available"
}

# ECS Cluster
resource "aws_ecs_cluster" "nerdy_agent" {
  count = var.enable_container_deployment ? 1 : 0

  name = "${var.agent_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    Name = "${var.agent_name}-cluster"
  }
}

# ECS Task Definition
resource "aws_ecs_task_definition" "nerdy_agent" {
  count = var.enable_container_deployment ? 1 : 0

  family                   = var.agent_name
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_execution[0].arn
  task_role_arn            = aws_iam_role.ecs_task[0].arn

  container_definitions = jsonencode([
    {
      name  = var.agent_name
      image = "${var.container_image}:${var.container_tag}"

      portMappings = [
        {
          containerPort = 8080
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "PORT"
          value = "8080"
        },
        {
          name  = "AI_MODEL"
          value = var.foundation_model
        },
        {
          name  = "AWS_REGION"
          value = data.aws_region.current.name
        },
        {
          name  = "BEDROCK_AGENT_ID"
          value = aws_bedrockagent_agent.nerdy_comedian.agent_id
        },
        {
          name  = "BEDROCK_AGENT_ALIAS_ID"
          value = aws_bedrockagent_agent_alias.nerdy_comedian.agent_alias_id
        },
        {
          name  = "KMS_KEY_ID"
          value = aws_kms_key.nerdy_agent.key_id
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.nerdy_agent.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = {
    Name = "${var.agent_name}-task"
  }
}

# ECS Execution Role
resource "aws_iam_role" "ecs_execution" {
  count = var.enable_container_deployment ? 1 : 0

  name = "${var.agent_name}-ecs-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.agent_name}-ecs-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "ecs_execution" {
  count = var.enable_container_deployment ? 1 : 0

  role       = aws_iam_role.ecs_execution[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# ECS Task Role
resource "aws_iam_role" "ecs_task" {
  count = var.enable_container_deployment ? 1 : 0

  name = "${var.agent_name}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.agent_name}-ecs-task-role"
  }
}

resource "aws_iam_role_policy" "ecs_task_bedrock" {
  count = var.enable_container_deployment ? 1 : 0

  name = "${var.agent_name}-ecs-task-bedrock"
  role = aws_iam_role.ecs_task[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeAgent"
        ]
        Resource = aws_bedrockagent_agent.nerdy_comedian.agent_arn
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey"
        ]
        Resource = aws_kms_key.nerdy_agent.arn
      }
    ]
  })
}
