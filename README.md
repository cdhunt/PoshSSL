# PoshSSL

A PowerShell module for working with X.509 certificates. It needs no other tools.

[![Build](https://github.com/cdhunt/PoshSSL/actions/workflows/powershell.yml/badge.svg?branch=main)](https://github.com/cdhunt/PoshSSL/actions/workflows/powershell.yml)
[![Tests](https://img.shields.io/testspace/pass-ratio/cdhunt/cdhunt%3APoshSSL/main?label=tests)](https://cdhunt.testspace.com/projects/68108/spaces)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/PoshSSL)](https://www.powershellgallery.com/packages/PoshSSL)
[![Downloads](https://img.shields.io/powershellgallery/dt/PoshSSL)](https://www.powershellgallery.com/packages/PoshSSL)

## Install

```powershell
Install-PSResource PoshSSL
```

Works in Windows PowerShell 5.1 and in PowerShell 7. In Windows PowerShell, use `Install-Module PoshSSL` if `Install-PSResource` is not available.

## Documentation

The [documentation](docs/README.md) has a page for every command.

## Usage

This module has two sets of functionality.

### Inspect

The `Get|Show|Test-SSLCertificate` cmdlets help you inspect an HTTPS endpoint and examine the presented certificate.

### Create

The [New-CertificateSigningRequest](docs/New-CertificateSigningRequest.md) and [Join-CertificateWithKey](docs/Join-CertificateWithKey.md) cmdlets can be used for a typical new certificate request process.
Only RSA keys are currently supported, and the certificate extensions are hardcoded.
These two cmdlets need PowerShell 7.4 or later. The rest of the module also works in Windows PowerShell 5.1.

## Build

```powershell
./build.ps1 Build, Test
```

The module is in `publish/PoshSSL`. The build needs PowerShell 7.6 or later and the [.NET SDK](https://dotnet.microsoft.com/download) 8.0 or later. `./build.ps1 Test -TestShell powershell` runs the tests in Windows PowerShell 5.1. The build uses [bob.builder](https://github.com/cdhunt/bob/blob/main/builder/readme.md), and installs it if it is missing.

## Changelog and license

See the [changelog](Changelog.md) for the changes in each version. Licensed under the [Apache License 2.0](LICENSE).
