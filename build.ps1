#! /usr/bin/pwsh
#Requires -Version 7.6

<#
.SYNOPSIS
    Builds, tests and publishes PoshSSL with bob.builder.
.EXAMPLE
    ./build.ps1 Build, Test
#>
[CmdletBinding()]
param (
    # Version, Changelog, Module, Clean, Build, Test, Docs or Publish
    [Parameter(Position = 0)]
    [string[]] $Target = 'Build',

    # The default comes from nbgv, if it is installed
    [version] $Version,

    [string] $Prerelease,

    # Test or publish the module in publish/, instead of assembling it
    [switch] $Prebuilt,

    # Runs the tests in another shell: powershell for Windows PowerShell 5.1
    [string] $TestShell,

    [string] $Progress = 'Auto'
)

if (!(Get-Module bob.builder -ListAvailable | Where-Object { $_.Version -ge '1.1' -and $_.Version -lt '2.0' })) {
    Install-PSResource -Name bob.builder -Version '[1.1,2.0)' -Repository PSGallery -TrustRepository
}
Import-Module bob.builder -MinimumVersion 1.1 -MaximumVersion 1.999.999

$PSBoundParameters.Remove('Target') | Out-Null
Invoke-ModuleBuild $Target @PSBoundParameters -Changelog Changelog.md -Settings @{
    Name     = 'PoshSSL'
    Docs     = 'docs'
    DotNet   = @{ Project = 'src/PoshSSL.csproj'; Framework = 'netstandard2.0', 'net8.0'; Include = 'PoshSSL.dll' }
    # Help is looked up next to the DLL
    Files    = @{ 'src/en-US' = 'netstandard2.0', 'net8.0' }
    Manifest = @{
        Author               = 'Chris Hunt'
        CompanyName          = 'Chris Hunt'
        Copyright            = '(c) Chris Hunt. All rights reserved.'
        CompatiblePSEditions = 'Desktop', 'Core'
        Description          = 'A PowerShell module for working with x509 Certificates.'
        GUID                 = 'a88725e8-91aa-4a72-92e1-5eb968fb58a7'
        PowerShellVersion    = '5.1'
        ProjectUri           = 'https://github.com/cdhunt/PoshSSL'
        Tags                 = 'ssl', 'certificates', 'x509'
        CmdletsToExport      = @(
            'ConvertTo-X509Certificate', 'Get-SSLCertificate', 'Join-CertificateWithKey',
            'New-CertificateSigningRequest', 'Show-SSLCertificateUI', 'Test-SSLCertificate'
        )
        VariablesToExport    = @()
        AliasesToExport      = 'ConvertTo-Certificate', 'New-CSR'
    }
}
