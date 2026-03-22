# Contributing to CivicVoice

First off, thank you for considering contributing to CivicVoice! 🎉

## Code of Conduct

This project and everyone participating in it is governed by our Code of Conduct. By participating, you are expected to uphold this code.

## How Can I Contribute?

### Reporting Bugs 🐛

Before creating bug reports, please check the existing issues as you might find that you don't need to create one. When creating a bug report, include as many details as possible:

- Use a clear and descriptive title
- Describe the exact steps to reproduce the problem
- Provide specific examples to demonstrate the steps
- Describe the behavior you observed and what behavior you expected
- Include screenshots if possible

### Suggesting Enhancements 💡

Enhancement suggestions are welcome! Please provide:

- A clear and descriptive title
- A detailed description of the suggested enhancement
- Explain why this enhancement would be useful
- Include mockups or examples if applicable

### Pull Requests 🔄

1. Fork the repo and create your branch from `main`
2. If you've added code that should be tested, add tests
3. Ensure the test suite passes
4. Make sure your code follows the existing style
5. Issue that pull request!

## Development Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/civic_voice.git
   cd civic_voice
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Setup environment variables**
   - Copy `.env.example` to `.env`
   - Fill in your Supabase and other API credentials

4. **Run the app**
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── models/          # Data models
├── screens/         # UI screens
├── services/        # Business logic & API calls
├── widgets/         # Reusable UI components
├── utils/           # Utilities and constants
└── main.dart        # App entry point
```

## Coding Standards

### Dart/Flutter Guidelines

- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Use meaningful variable and function names
- Add comments for complex logic
- Keep functions small and focused
- Use const constructors where possible

### Commit Messages

Use conventional commits format:
- `feat: add new feature`
- `fix: fix bug description`
- `docs: update documentation`
- `style: formatting changes`
- `refactor: code refactoring`
- `test: add or update tests`

### Code Review Process

1. All submissions require review
2. Reviewers will check for:
   - Code quality and standards
   - Test coverage
   - Documentation updates
   - Breaking changes

## Feature Development Workflow

1. **Plan**: Discuss feature in GitHub Issues
2. **Design**: Create UI mockups if needed
3. **Implement**: Write code following standards
4. **Test**: Add comprehensive tests
5. **Document**: Update README and code comments
6. **Review**: Submit PR for review

## Getting Help 🤝

- Check existing [Issues](https://github.com/yourusername/civic_voice/issues)
- Join our discussions in the Issues section
- Contact the maintainers

## Recognition

Contributors will be added to our README.md file. Thank you for making CivicVoice better! 🚀

---

Happy coding! 💻✨