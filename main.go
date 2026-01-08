package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/service/bedrockagentruntime"
	"github.com/aws/aws-sdk-go-v2/service/kms"
	"github.com/joho/godotenv"
)

type NerdyAgent struct {
	bedrockClient *bedrockagentruntime.Client
	kmsClient     *kms.Client
	agentID       string
	agentAliasID  string
	kmsKeyID      string
	model         string
	maxTokens     int
	temperature   float64
}

type JokeRequest struct {
	Topic   string `json:"topic"`
	Context string `json:"context"`
}

type JokeResponse struct {
	Joke      string    `json:"joke"`
	Timestamp time.Time `json:"timestamp"`
	Model     string    `json:"model"`
	Encrypted bool      `json:"encrypted"`
}

func main() {
	// Load environment variables
	if err := godotenv.Load(); err != nil {
		log.Printf("Warning: .env file not found, using system environment variables")
	}

	// Initialize AWS configuration
	ctx := context.Background()
	cfg, err := config.LoadDefaultConfig(ctx,
		config.WithRegion(getEnv("AWS_REGION", "us-east-1")),
	)
	if err != nil {
		log.Fatalf("Failed to load AWS configuration: %v", err)
	}

	// Create the nerdy agent
	agent := &NerdyAgent{
		bedrockClient: bedrockagentruntime.NewFromConfig(cfg),
		kmsClient:     kms.NewFromConfig(cfg),
		agentID:       getEnv("BEDROCK_AGENT_ID", ""),
		agentAliasID:  getEnv("BEDROCK_AGENT_ALIAS_ID", ""),
		kmsKeyID:      getEnv("KMS_KEY_ID", ""),
		model:         getEnv("AI_MODEL", "anthropic.claude-3-5-sonnet-20241022-v2:0"),
		maxTokens:     getEnvInt("AI_MAX_TOKENS", 4000),
		temperature:   getEnvFloat("AI_TEMPERATURE", 0.8),
	}

	// Setup HTTP server
	mux := http.NewServeMux()
	mux.HandleFunc("/health", healthHandler)
	mux.HandleFunc("/joke", agent.jokeHandler)
	mux.HandleFunc("/", agent.rootHandler)

	port := getEnv("PORT", "8080")
	log.Printf("🤓 Nerdy Agent starting on port %s...", port)
	log.Printf("Model: %s | Max Tokens: %d | Temperature: %.2f", agent.model, agent.maxTokens, agent.temperature)

	if err := http.ListenAndServe(":"+port, mux); err != nil {
		log.Fatalf("Server failed to start: %v", err)
	}
}

func (agent *NerdyAgent) rootHandler(w http.ResponseWriter, r *http.Request) {
	welcome := map[string]interface{}{
		"name":        "Nerdy Comedy Central Agent",
		"description": "Your containerized comedian bringing nerdy humor with enterprise-grade security",
		"version":     "1.0.0",
		"endpoints": map[string]string{
			"/health": "Health check endpoint",
			"/joke":   "POST - Generate a nerdy joke",
		},
		"features": []string{
			"AWS Bedrock integration",
			"KMS encryption",
			"Docker sandbox execution",
			"Terraform deployment",
			"Go 1.24 Alpine base",
		},
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(welcome)
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	health := map[string]interface{}{
		"status":    "healthy",
		"timestamp": time.Now().UTC(),
		"service":   "nerdy-agent",
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(health)
}

func (agent *NerdyAgent) jokeHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req JokeRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}

	if req.Topic == "" {
		req.Topic = "Docker containers"
	}

	// Generate joke using the agent's personality
	joke, err := agent.generateJoke(r.Context(), req.Topic, req.Context)
	if err != nil {
		log.Printf("Error generating joke: %v", err)
		http.Error(w, "Failed to generate joke", http.StatusInternalServerError)
		return
	}

	// Encrypt the joke if KMS is configured
	encrypted := false
	if agent.kmsKeyID != "" {
		encryptedJoke, err := agent.encryptData(r.Context(), joke)
		if err != nil {
			log.Printf("Warning: Encryption failed: %v", err)
		} else {
			joke = encryptedJoke
			encrypted = true
		}
	}

	response := JokeResponse{
		Joke:      joke,
		Timestamp: time.Now().UTC(),
		Model:     agent.model,
		Encrypted: encrypted,
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

func (agent *NerdyAgent) generateJoke(ctx context.Context, topic, context string) (string, error) {
	// Build the prompt for the nerdy comedian
	prompt := fmt.Sprintf(`You are a nerdy comedian specializing in technology and infrastructure humor.
Topic: %s
Context: %s

Create a clever, nerdy joke about this topic. Be specific and witty. Focus on:
- Programming and development humor
- Infrastructure and DevOps scenarios
- Container and cloud computing jokes
- Technical puns and wordplay

Keep it concise and funny!`, topic, context)

	// If Bedrock is configured, use it; otherwise, use backup comedian logic
	if agent.agentID != "" && agent.agentAliasID != "" {
		return agent.invokeBedrockAgent(ctx, prompt)
	}

	// Fallback to built-in nerdy jokes
	return agent.generateBackupJoke(topic, context), nil
}

func (agent *NerdyAgent) invokeBedrockAgent(ctx context.Context, prompt string) (string, error) {
	sessionID := fmt.Sprintf("session-%d", time.Now().Unix())

	input := &bedrockagentruntime.InvokeAgentInput{
		AgentId:      aws.String(agent.agentID),
		AgentAliasId: aws.String(agent.agentAliasID),
		SessionId:    aws.String(sessionID),
		InputText:    aws.String(prompt),
	}

	output, err := agent.bedrockClient.InvokeAgent(ctx, input)
	if err != nil {
		return "", fmt.Errorf("bedrock invocation failed: %w", err)
	}

	// Process the streaming response
	var result string
	for event := range output.GetStream().Events() {
		switch e := event.(type) {
		case *bedrockagentruntime.ResponseStreamMemberChunk:
			if e.Value.Bytes != nil {
				result += string(e.Value.Bytes)
			}
		}
	}

	if result == "" {
		return agent.generateBackupJoke("technology", ""), nil
	}

	return result, nil
}

func (agent *NerdyAgent) generateBackupJoke(topic, context string) string {
	jokes := map[string][]string{
		"Docker": {
			"Why do Docker containers never get lost? Because they always have their own namespace!",
			"Docker containers are like comedians – they work great on my machine, but production is a tough crowd!",
			"What's a Docker container's favorite exercise? Image pulls!",
		},
		"Kubernetes": {
			"Why did the Kubernetes pod go to therapy? Too many container issues!",
			"Kubernetes: Where 'it works on my cluster' is the new 'it works on my machine'!",
			"How many Kubernetes engineers does it take to change a light bulb? None, they just declare the desired state!",
		},
		"DevOps": {
			"DevOps: Because 'it worked in dev' isn't a deployment strategy!",
			"Why do DevOps engineers prefer dark mode? Because the light attracts bugs!",
			"Infrastructure as Code: Where you can version control your mistakes!",
		},
		"default": {
			"Why do programmers prefer dark mode? Because light attracts bugs!",
			"There are 10 types of people: those who understand binary and those who don't!",
			"Why do nerds love encryption? Because they like to keep their secrets crypto-graphic!",
		},
	}

	// Select appropriate joke set
	jokeSet := jokes["default"]
	for key := range jokes {
		if contains(topic, key) || contains(context, key) {
			jokeSet = jokes[key]
			break
		}
	}

	// Return a random joke from the set
	idx := time.Now().Unix() % int64(len(jokeSet))
	return jokeSet[idx]
}

func (agent *NerdyAgent) encryptData(ctx context.Context, data string) (string, error) {
	if agent.kmsKeyID == "" {
		return data, nil
	}

	input := &kms.EncryptInput{
		KeyId:     aws.String(agent.kmsKeyID),
		Plaintext: []byte(data),
	}

	result, err := agent.kmsClient.Encrypt(ctx, input)
	if err != nil {
		return "", fmt.Errorf("KMS encryption failed: %w", err)
	}

	return fmt.Sprintf("encrypted:%x", result.CiphertextBlob), nil
}

func contains(str, substr string) bool {
	return len(str) >= len(substr) && (str == substr ||
		(len(str) > len(substr) && (str[:len(substr)] == substr || str[len(str)-len(substr):] == substr)))
}

func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

func getEnvInt(key string, defaultValue int) int {
	if value := os.Getenv(key); value != "" {
		var result int
		if _, err := fmt.Sscanf(value, "%d", &result); err == nil {
			return result
		}
	}
	return defaultValue
}

func getEnvFloat(key string, defaultValue float64) float64 {
	if value := os.Getenv(key); value != "" {
		var result float64
		if _, err := fmt.Sscanf(value, "%f", &result); err == nil {
			return result
		}
	}
	return defaultValue
}
