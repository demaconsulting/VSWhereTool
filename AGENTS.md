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
- The README must link the upstream [vswhere repository](https://github.com/microsoft/vswhere), which is the
  reference for the source code of the packaged binary

### License Policy

- The package license (the nuspec `<license>` and the README) is the license of the bundled tool: vswhere's MIT. It
  is not a union of the licenses of everything vswhere links or compiles in.
- The SBOM records every bundled component with its own license, including exceptions (for example
  `Apache-2.0 WITH LLVM-exception`); today vswhere and the DotnetToolWrapper are both MIT.
- Trust what upstream states, and record what it does not state as a gap (`dependencies-complete: false`, or a
  recorded waiver with its reason). Do not deduce or reconstruct information that upstream does not provide. For
  vswhere, what upstream states is the release (its executable, the version resource and the `-help` logo of the
  executable, and its PE import table) and the repository at the release tag (the tag's commit and `LICENSE.txt`);
  what vswhere links or compiles in beyond its imports is not stated, so it is a gap.
- DEMA Consulting redistributes the unmodified upstream release and makes no source offer of its own: the upstream
  repository linked from the README is the reference for the source.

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

1. **Probe Job**: Runs `vswhere -help` of the upstream release natively on windows-latest, and captures the version
   and commit in its logo, its version resource and its SHA-256 with VersionMark (`.versionmark.yaml`)
2. **Build Job**: Builds the NuGet package, with its embedded SBOM, on ubuntu-24.04
3. **Test Job**: Matrix tests the built package, on windows-latest only (vswhere is a Windows program), across
   .NET Versions 8.x, 9.x and 10.x

The test job verifies that the packaged vswhere tool can be installed and executed correctly by:

- Installing the tool as a local .NET tool, from the build artifact only
- Running `vswhere -help`, which must exit 0 and name the vswhere version
- Running `vswhere -bogus`, which must exit 87 (vswhere's exit code passes through the wrapper)

## Build Process

The project uses a multi-stage build process:

1. Probes the vswhere binary for the facts that only running it can tell (the probe job)
2. Checks that the probe reports the requested version, in the logo and the version resource, with one commit
3. Downloads the DotnetToolWrapper binaries and their SBOM (`DotnetToolWrapper.spdx.json`)
4. Downloads `vswhere.exe` (which must be the executable that the probe ran) and vswhere's `LICENSE.txt` at the
   release tag, checks that the commit of the tag is the one that vswhere reports, and reads the DLLs that the
   executable imports (`pack/Get-VSWhereFacts.ps1`)
5. Creates the NuGet package; SbomMark embeds its CycloneDX and SPDX SBOMs from `pack/vswhere.decoration.yaml`,
   the captures, and the wrapper SBOM
6. Verifies the SBOMs (`sbommark verify`, `sbommark check --profile ntia-2021`) and extracts them for the release

The SBOM facts are never typed per release: when a vswhere update changes how it is built (another architecture, an
import outside the reviewed Windows system DLLs, another version or commit in its logo or version resource), the
harvest or the checks of the build fail, and the decoration or `pack/Get-VSWhereFacts.ps1` needs updating.

## File Structure

- `.github/` - CI/CD workflows, issue templates, and dependabot config
- `pack/` - NuGet package source and build files, including the SBOM decoration (`vswhere.decoration.yaml`) and
  the harvest of the imports of the executable (`Get-VSWhereFacts.ps1`)
- `.versionmark.yaml` - The `vswhere -help` and version resource facts and build tools that VersionMark captures for
  the SBOM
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
