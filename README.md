![GitHub forks][github-forks]
![GitHub Repo stars][github-stars]
![GitHub contributors][github-contributors]
![GitHub][github-license]
[![NuGet][nuget-badge]][nuget-package]

## About

VSWhereTool is a repackaging of the [vswhere][vswhere] utility as a [Dotnet tool][dotnet-tools].

VSWhere is already available in numerous formats for [installation][vswhere-install].
Packaging it as a Dotnet tool allows for multiple versions to be installed and cached on a system
simultaneously, and users can control which version is used through a
[Dotnet tool manifest file][dotnet-manifest].

## Installation & Usage

The following will add VSWhereTool to a Dotnet tool manifest file:

```bash
dotnet new tool-manifest # if you are setting up this repo
dotnet tool install --local DemaConsulting.VSWhereTool
```

The tool can then be executed by:

```bash
dotnet vswhere <arguments>
```

## Contributing

Contributions are welcome! Please see our [Contributing Guide][contributing] for details.

## Code of Conduct

This project has adopted a [Code of Conduct][code-of-conduct] that we expect participants to adhere to.

## Security

For information about reporting security vulnerabilities, please see our [Security Policy][security].

## License

The package is licensed under the MIT License, the license of the vswhere that it bundles unmodified: vswhere is
Copyright (C) Microsoft Corporation, and its [license][vswhere-license] ships in the package as `docs/LICENSE.txt`.
The packaging files of this repository are licensed under the MIT License by DEMA Consulting - see the
[LICENSE][license] file for details.

[github-forks]: https://img.shields.io/github/forks/demaconsulting/VSWhereTool?style=plastic
[github-stars]: https://img.shields.io/github/stars/demaconsulting/VSWhereTool?style=plastic
[github-contributors]: https://img.shields.io/github/contributors/demaconsulting/VSWhereTool?style=plastic
[github-license]: https://img.shields.io/github/license/demaconsulting/VSWhereTool?style=plastic
[nuget-badge]: https://img.shields.io/nuget/v/DemaConsulting.VSWhereTool?style=plastic&logo=nuget
[nuget-package]: https://www.nuget.org/packages/DemaConsulting.VSWhereTool
[vswhere]: https://github.com/microsoft/vswhere
[vswhere-install]: https://github.com/microsoft/vswhere/wiki/Installing
[vswhere-license]: https://github.com/microsoft/vswhere/blob/main/LICENSE.txt
[dotnet-tools]: https://learn.microsoft.com/en-us/dotnet/core/tools/global-tools
[dotnet-manifest]: https://learn.microsoft.com/en-us/dotnet/core/tools/global-tools#install-a-local-tool
[contributing]: https://github.com/demaconsulting/VSWhereTool/blob/main/CONTRIBUTING.md
[code-of-conduct]: https://github.com/demaconsulting/VSWhereTool/blob/main/CODE_OF_CONDUCT.md
[security]: https://github.com/demaconsulting/VSWhereTool/blob/main/SECURITY.md
[license]: https://github.com/demaconsulting/VSWhereTool/blob/main/LICENSE
