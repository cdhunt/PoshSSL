# Changelog

## v0.2.0

- The module is now a compiled C# module. Commands, aliases and parameters are unchanged.
- Feature: Windows PowerShell 5.1 support for `Get-SSLCertificate`, `Test-SSLCertificate`, `Show-SSLCertificateUI` and `ConvertTo-X509Certificate`.
- Change: `New-CertificateSigningRequest` and `Join-CertificateWithKey` need PowerShell 7.4 or later.
- Change: `Get-SSLCertificate` writes connection failures to the error stream instead of the output stream.
- Fix: `New-CertificateSigningRequest` no longer needs `-RSAKeyLength` (default 2048) or `-SubjectAlternativeNames`.
- Fix: `Join-CertificateWithKey` works without a password, and warns when an intermediary certificate does not exist.
- Fix: `Test-SSLCertificate` uses the port in a URL.
