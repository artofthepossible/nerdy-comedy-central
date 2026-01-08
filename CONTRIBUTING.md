# Contributing to Nerdy Comedy Central Agent

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to the project.

## 🎯 Getting Started

1. **Fork the repository**
   ```bash
   # Click the "Fork" button on GitHub
   git clone https://github.com/YOUR_USERNAME/nerdy-comedy-central.git
   cd nerdy-comedy-central
   ```

2. **Set up your development environment**
   ```bash
   # Install dependencies
   make deps

   # Copy environment configuration
   cp .env.example .env

   # Run tests to ensure everything works
   make test
   ```

3. **Create a branch**
   ```bash
   git checkout -b feature/your-feature-name
   # or
   git checkout -b fix/your-bug-fix
   ```

## 🏗️ Development Workflow

### Local Development

```bash
# Run with hot reload
make docker-run-dev

# Or run directly
make run

# Run tests
make test

# Run linters
make lint

# Format code
make format
```

### Making Changes

1. **Write tests** for new functionality
2. **Update documentation** if needed
3. **Follow Go conventions** and project style
4. **Keep commits atomic** and well-described
5. **Test your changes** thoroughly

### Code Style

- Follow standard Go formatting (`gofmt`)
- Use meaningful variable and function names
- Add comments for complex logic
- Keep functions focused and small
- Use error handling consistently

### Commit Messages

Follow conventional commits format:

```
type(scope): subject

body (optional)

footer (optional)
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting)
- `refactor`: Code refactoring
- `test`: Test changes
- `chore`: Build/tooling changes

Examples:
```
feat(api): add joke history endpoint

fix(docker): resolve container permission issue

docs(readme): update deployment instructions
```

## 🧪 Testing

### Running Tests

```bash
# Run all tests
make test

# Run with coverage
make test-coverage

# Run specific test
go test -v -run TestSpecificFunction ./...
```

### Writing Tests

- Place tests in `*_test.go` files
- Use table-driven tests when appropriate
- Mock external dependencies
- Aim for >80% code coverage

Example:
```go
func TestJokeGeneration(t *testing.T) {
    tests := []struct {
        name    string
        topic   string
        want    string
        wantErr bool
    }{
        {
            name:    "Docker topic",
            topic:   "Docker",
            want:    "container",
            wantErr: false,
        },
    }

    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            // Test implementation
        })
    }
}
```

## 🐳 Docker Development

### Building Images

```bash
# Build production image
make docker-build

# Build development image
make docker-build-dev

# Run in sandbox mode
make docker-run-sandbox
```

### Testing Containers

```bash
# Start container
make docker-run

# Test endpoints
make test-all-endpoints

# View logs
make docker-logs

# Stop container
make docker-stop
```

## ☁️ Terraform Changes

### Testing Infrastructure Changes

```bash
# Format Terraform files
make terraform-format

# Validate configuration
make terraform-validate

# Plan changes
make terraform-plan
```

### Terraform Guidelines

- Use descriptive resource names
- Add comments for complex logic
- Follow AWS best practices
- Test in a separate AWS account first
- Document any new variables

## 📝 Documentation

### What to Document

- New features and APIs
- Configuration options
- Deployment procedures
- Troubleshooting steps
- Architecture decisions

### Where to Document

- **README.md**: Overview, quick start, main features
- **Code comments**: Complex logic, non-obvious behavior
- **Terraform**: Variable descriptions, resource purposes
- **YAML configs**: Purpose and usage of settings

## 🔒 Security

### Security Guidelines

- Never commit secrets or credentials
- Use environment variables for sensitive data
- Follow AWS security best practices
- Implement proper input validation
- Use least-privilege IAM policies

### Reporting Security Issues

**DO NOT** open a public issue for security vulnerabilities.

Instead:
1. Email security concerns to: [security email]
2. Include detailed description
3. Provide steps to reproduce
4. Allow time for patching before disclosure

## 🚀 Pull Request Process

### Before Submitting

- [ ] Tests pass locally
- [ ] Code is formatted (`make format`)
- [ ] Linters pass (`make lint`)
- [ ] Documentation is updated
- [ ] Commit messages follow conventions
- [ ] Branch is up to date with main

### Submitting

1. Push your branch to your fork
2. Open a Pull Request against `main`
3. Fill out the PR template completely
4. Link related issues
5. Request review from maintainers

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
How was this tested?

## Checklist
- [ ] Tests pass
- [ ] Documentation updated
- [ ] Follows code style
- [ ] Commits are atomic
```

### Review Process

1. Automated checks must pass
2. At least one maintainer approval required
3. Address review comments
4. Squash commits if requested
5. Maintainer will merge when ready

## 🤝 Code of Conduct

### Our Standards

- Be respectful and inclusive
- Welcome newcomers warmly
- Accept constructive criticism
- Focus on what's best for the community
- Show empathy towards others

### Unacceptable Behavior

- Harassment or discrimination
- Trolling or insulting comments
- Public or private harassment
- Publishing others' private information
- Unprofessional conduct

## 💡 Ideas and Feature Requests

### Proposing Features

1. Check existing issues first
2. Open a new issue with:
   - Clear description
   - Use cases
   - Expected behavior
   - Potential implementation approach

3. Discussion before implementation
4. Get maintainer approval
5. Submit PR when ready

## 📞 Getting Help

### Resources

- **Documentation**: README.md and code comments
- **Issues**: GitHub Issues for bugs and features
- **Discussions**: GitHub Discussions for questions
- **Examples**: See `examples/` directory

### Questions

For questions:
1. Check documentation first
2. Search existing issues
3. Open a new discussion
4. Be specific and provide context

## 🎉 Recognition

Contributors are recognized in:
- README.md contributors section
- Release notes
- Project documentation

Thank you for contributing! 🚀
