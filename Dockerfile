# Multi-stage Dockerfile for Nerdy Comedy Central Agent
# Uses DHI base images for Go 1.24 on Alpine 3.23

# ============================================
# Stage 1: Development and Build
# ============================================
FROM dhi.io/golang:1.24-alpine3.23-dev AS builder

# Set working directory
WORKDIR /app

# Install build dependencies
RUN apk add --no-cache \
    git \
    ca-certificates \
    tzdata

# Copy dependency files
COPY go.mod go.sum* ./

# Download dependencies
RUN go mod download && go mod verify

# Copy source code
COPY . .

# Build the application with optimizations
# CGO_ENABLED=0 for static binary
# -ldflags for reducing binary size
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build \
    -ldflags='-w -s -extldflags "-static"' \
    -a -installsuffix cgo \
    -o /app/nerdy-agent \
    main.go

# Verify the binary
RUN chmod +x /app/nerdy-agent && \
    /app/nerdy-agent -version 2>/dev/null || true

# ============================================
# Stage 2: Runtime
# ============================================
FROM dhi.io/golang:1.24-alpine3.23 AS runtime

# Add metadata labels
LABEL maintainer="Art of the Possible <[email protected]>"
LABEL description="Nerdy Comedy Central Agent - Containerized AI comedian with AWS Bedrock integration"
LABEL version="1.0.0"

# Install runtime dependencies
RUN apk add --no-cache \
    ca-certificates \
    tzdata \
    && rm -rf /var/cache/apk/*

# Create non-root user for security
RUN addgroup -g 1000 nerdyagent && \
    adduser -D -u 1000 -G nerdyagent nerdyagent

# Set working directory
WORKDIR /app

# Copy the binary from builder stage
COPY --from=builder /app/nerdy-agent /app/nerdy-agent

# Copy timezone data
COPY --from=builder /usr/share/zoneinfo /usr/share/zoneinfo

# Set ownership
RUN chown -R nerdyagent:nerdyagent /app

# Switch to non-root user
USER nerdyagent

# Expose the application port
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Set environment variables
ENV PORT=8080 \
    AI_MODEL=anthropic.claude-3-5-sonnet-20241022-v2:0 \
    AI_MAX_TOKENS=4000 \
    AI_TEMPERATURE=0.8 \
    TZ=UTC

# Run the application
ENTRYPOINT ["/app/nerdy-agent"]

# ============================================
# Stage 3: Development Environment (optional)
# ============================================
FROM dhi.io/golang:1.24-alpine3.23-dev AS development

WORKDIR /app

# Install development tools
RUN apk add --no-cache \
    git \
    make \
    vim \
    curl \
    bash \
    ca-certificates

# Install Go development tools
RUN go install github.com/cosmtrek/air@latest && \
    go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest

# Copy source
COPY . .

# Download dependencies
RUN go mod download

EXPOSE 8080

# Use air for hot reloading in development
CMD ["air", "-c", ".air.toml"]
