# The net8.0 build adds New-CertificateSigningRequest and Join-CertificateWithKey.
$framework = if ($PSVersionTable.PSVersion -ge [version]'7.4') { 'net8.0' } else { 'netstandard2.0' }
Import-Module ([System.IO.Path]::Combine($PSScriptRoot, $framework, 'PoshSSL.dll')) -ErrorAction Stop
