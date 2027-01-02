# Contributing to VSWhereTool

Thank you for your interest in contributing to VSWhereTool! This document provides guidelines and instructions for
contributing to this project.

## Code of Conduct

This project adheres to a [Code of Conduct][code-of-conduct]. By participating, you are expected to uphold this code.

## How to Contribute

### Reporting Bugs

If you find a bug, please create an issue using the bug report template. Include:

- A clear and descriptive title
- Steps to reproduce the issue
- Expected behavior
- Actual behavior
- Your environment (OS, .NET version, VSWhereTool version)

### Suggesting Features

Feature requests are welcome! Please create an issue using the feature request template. Include:

- A clear and descriptive title
- The problem you're trying to solve
- Your proposed solution
- Any alternatives you've considered

### Pull Requests

1. Fork the repository and create your branch from `main`
2. Make your changes following the guidelines below
3. Test your changes thoroughly
4. Ensure all quality checks pass (YAML, spelling, and Markdown linting)
5. Submit a pull request

## Development Guidelines

### Documentation

- All Markdown files must pass spelling and linting checks
- The README.md file should only contain absolute URL links as it is distributed in the NuGet package
- Use Markdown link reference format for all links

### Quality Checks

The quality checks use .NET tools (YamlLint, TextLint, and LintMark) from the local tool manifest, so only the
.NET SDK and PowerShell are needed. Before submitting a pull request, ensure your changes pass quality checks:

```pwsh
# Restore the local .NET tools
dotnet tool restore

# Apply the auto-fixers (YAML and Markdown formatting)
pwsh ./fix.ps1 -All

# Run every check (YAML, spelling, and Markdown), as CI does
pwsh ./lint.ps1 -All
```

### Testing

When making changes to the tool wrapper or build process:

1. Test the build process locally
2. Verify the generated NuGet package
3. Test the tool installation and execution

#### Automated CI Testing

Every push to a branch of this repository, including the branch of a pull request, triggers automated testing via
GitHub Actions (the workflow runs `on: push`, so a pull request from a fork is not built here automatically):

- **Quality Checks**: YAML, spelling, and Markdown linting (`pwsh ./lint.ps1 -All`)
- **Probe**: Runs the upstream vswhere on windows-latest and captures its version facts for the SBOM
- **Build**: Creates the NuGet package, with its embedded and checked SBOM, on ubuntu-24.04
- **Package Testing**: Matrix tests on windows-latest (vswhere is a Windows program) across .NET Versions 8.x, 9.x
  and 10.x

The package tests install the tool from the build artifact and run `vswhere -help`, which must exit 0 and name the
vswhere version, and `vswhere -bogus`, which must exit 87.

### Commit Messages

- Use clear and descriptive commit messages
- Reference relevant issues in commit messages

## Project Structure

- `.github/` - GitHub workflows and issue templates
- `pack/` - Package source files and build configuration
- `lint.ps1` and `fix.ps1` - Lint checks and auto-fixers (run `pwsh ./lint.ps1 -Help` for the options)
- `.textlint.yaml` - Spelling configuration (TextLint)
- `.lintmark.yaml` - Markdown linting configuration (LintMark)
- `.yamllint.yaml` - YAML linting configuration (YamlLint)

## Questions?

If you have questions, please open a discussion on GitHub.

[code-of-conduct]: https://github.com/demaconsulting/VSWhereTool/blob/main/CODE_OF_CONDUCT.md
