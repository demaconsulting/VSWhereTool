# Instructions for AI Agents

This document provides guidance for AI agents contributing to the VSWhereTool project.

## Project Overview

VSWhereTool is a .NET tool wrapper for vswhere, the Visual Studio Locator. The project repackages the Windows vswhere
binary as a .NET global/local tool, allowing version control through .NET tool manifests.

## Important Guidelines

### README.md Special Requirements

**CRITICAL**: The README.md file is distributed in the NuGet package and must only contain absolute URLs. This is
because:

- The README.md is included in the NuGet package
- Relative links will not work when viewed from NuGet.org
- Relative links will not work when the package is installed locally

When editing README.md:

- Use only absolute URLs (e.g., `https://github.com/demaconsulting/VSWhereTool/blob/main/...`)
- Do not use relative paths (e.g., `./file.md` or `../file.md`)
- Use Markdown link reference format for better maintainability
- All links should point to stable references (main branch or specific tags)

### Quality Standards

All contributions must pass quality checks, run by the DEMA .NET tools in `.config/dotnet-tools.json`:

1. **YAML**: YamlLint (`dotnet yamllint`), configured by `.yamllint.yaml`
2. **Spelling**: TextLint (`dotnet textlint`), configured by `.textlint.yaml`
3. **Markdown**: LintMark (`dotnet lintmark`), configured by `.lintmark.yaml`

Run them through the scripts, which require a scope (see `pwsh ./<script> -Help`):

- `pwsh ./fix.ps1 -Changed` applies the auto-fixers (YAML and Markdown formatting) and always exits 0
- `pwsh ./lint.ps1 -Changed` runs the checks whose inputs changed while iterating
- `pwsh ./lint.ps1 -All` runs every check once before the pull request

`lint.ps1 -All` is the merge gate run by the Quality Checks job in `.github/workflows/build_on_push.yaml`.
`scripts/ProjectScripts.psm1` holds the scoping logic the scripts share; it is copied verbatim from the Agents
repository, so never edit it here. There is no `build.ps1`: packaging runs only in CI (see Build Process).

### Testing Changes

When making changes:

1. Run `pwsh ./fix.ps1 -Changed`, then follow the YAML, spelling, and Markdown rules
2. Test changes locally before committing
3. Verify quality checks pass as part of testing
4. For build-related changes, test the full build process
5. For documentation changes, verify all links are absolute URLs (especially in README.md)

### CI Testing

The project uses automated CI in `.github/workflows/build.yaml`:

1. **Build Job**: Builds the NuGet package on ubuntu-24.04
2. **Test Job**: Matrix tests the built package, on windows-latest only (vswhere is a Windows program), across
   .NET Versions 8.x, 9.x and 10.x

The test job verifies that the packaged vswhere tool can be installed and executed correctly by:

- Installing the tool as a local .NET tool, from the build artifact only
- Running `vswhere -help`, which must exit 0 and name the vswhere version
- Running `vswhere -bogus`, which must exit 87 (vswhere's exit code passes through the wrapper)

## Build Process

The project uses a multi-stage build process:

1. Downloads DotnetToolWrapper binaries
2. Downloads the vswhere binary for Windows
3. Generates SBOM (Software Bill of Materials)
4. Creates the NuGet package

## File Structure

- `.github/` - CI/CD workflows, issue templates, and dependabot config
- `pack/` - NuGet package source and build files
- `scripts/ProjectScripts.psm1` - Shared scoping logic for the scripts (never edit it here)
- `lint.ps1` - Lint checks (`-All` is the CI merge gate)
- `fix.ps1` - Auto-fixers for YAML and Markdown formatting
- `.textlint.yaml` - Spelling dictionary and configuration (TextLint)
- `.lintmark.yaml` - Markdown linting rules (LintMark)
- `.yamllint.yaml` - YAML linting rules (YamlLint)
- `README.md` - Project documentation (must use absolute URLs only)
- `CONTRIBUTING.md` - Contribution guidelines
- `SECURITY.md` - Security policy
- `CODE_OF_CONDUCT.md` - Community code of conduct

## Common Tasks

### Adding Dependencies

Dependencies are managed through:

- `.github/dependabot.yml` - Automated dependency updates
- `.config/dotnet-tools.json` - .NET tool dependencies

### Updating Documentation

1. Edit the relevant Markdown file
2. Ensure README.md uses absolute URLs only
3. Run `pwsh ./fix.ps1 -Changed` and `pwsh ./lint.ps1 -Changed`
4. Verify all links work correctly

### Modifying Build Process

1. Edit the appropriate workflow file in `.github/workflows/`
2. Test changes in a feature branch
3. Monitor the CI/CD pipeline for issues

## References

- [vswhere Repository][vswhere]
- [.NET Tools Documentation][dotnet-tools]
- [NuGet Package Documentation][nuget]

[vswhere]: https://github.com/microsoft/vswhere
[dotnet-tools]: https://learn.microsoft.com/en-us/dotnet/core/tools/global-tools
[nuget]: https://learn.microsoft.com/en-us/nuget/
