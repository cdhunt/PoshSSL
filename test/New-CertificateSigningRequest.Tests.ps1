BeforeDiscovery {
    $supported = $PSVersionTable.PSVersion -ge [version]'7.4'
    $openSsl = Get-Command -Name openssl -CommandType Application -ErrorAction Ignore
}

BeforeAll {
    Import-Module "$PSScriptRoot/../publish/PoshSSL" -Force
}

Describe 'New-CertificateSigningRequest' -Skip:(!$supported) {
    Context 'All options' {
        BeforeAll {
            $result = New-CertificateSigningRequest `
                -CommonName testcsr.example.com `
                -Organization PoshSSL `
                -OrganizationalUnit Pester `
                -Locality Cloud `
                -State HI `
                -CountryCode US `
                -SubjectAlternativeNames testcsr.example.com `
                -RSAKeyLength 2048 `
                -Path "TestDrive:" `
                -PassThru -WarningAction SilentlyContinue

            $csr = Get-Content "TestDrive:/testcsr_example_com.csr" -Raw
            $key = Get-Content "TestDrive:/testcsr_example_com.key" -Raw
        }

        It 'Should PassThru PEM content' {
            $result | Should -Match '^-----BEGIN CERTIFICATE REQUEST-----'
        }

        It 'Should Generate a CSR File' {
            $csr | Should -Match '-----BEGIN CERTIFICATE REQUEST-----'
            $csr | Should -Match '-----END CERTIFICATE REQUEST-----'
        }

        It 'Should Generate an RSA Key File' {
            $key | Should -Match '-----BEGIN RSA PRIVATE KEY-----'
            $key | Should -Match '-----END RSA PRIVATE KEY-----'
        }
    }

    Context 'Verified by openssl' -Skip:($null -eq $openSsl) {
        BeforeAll {
            New-CertificateSigningRequest -CommonName testcsr.example.com -Organization PoshSSL -OrganizationalUnit Pester `
                -Locality Cloud -State HI -CountryCode US -SubjectAlternativeNames testcsr.example.com `
                -Path "TestDrive:" -WarningAction SilentlyContinue
            $verifyCSR = openssl req -text -noout -verify -in "$TestDrive/testcsr_example_com.csr" *>&1 | Out-String
            $verifyKey = openssl rsa -noout -check -in "$TestDrive/testcsr_example_com.key" *>&1 | Out-String
        }

        It 'Should have <name>' -ForEach @(
            @{ name = 'a valid signature'; pattern = 'verify OK' }
            @{ name = 'the subject'; pattern = 'Subject: C ?= ?US, ST ?= ?HI, L ?= ?Cloud, OU ?= ?Pester, O ?= ?PoshSSL, CN ?= ?testcsr\.example\.com' }
            @{ name = 'an RSA key of the default size'; pattern = 'rsaEncryption\s+(RSA )?Public-Key: \(2048 bit\)' }
            @{ name = 'the key usage'; pattern = 'Digital Signature, Key Encipherment' }
            @{ name = 'the extended key usage'; pattern = 'TLS Web Server Authentication, TLS Web Client Authentication' }
            @{ name = 'the alternative name'; pattern = 'DNS:testcsr\.example\.com' }
            @{ name = 'a SHA256 signature'; pattern = 'Signature Algorithm: sha256WithRSAEncryption' }
        ) {
            $verifyCSR | Should -Match $pattern
        }

        It 'Should generate a valid RSA Key' {
            $verifyKey | Should -Match 'RSA key ok'
        }
    }

    Context 'Minimal options' {
        It 'Should only need a common name' {
            New-CSR www.example.com -Path "TestDrive:" -PassThru -WarningAction SilentlyContinue |
            Should -Match 'BEGIN CERTIFICATE REQUEST'
        }

        It 'Should create <file> for <name>' -ForEach @(
            @{ name = '*.example.com'; file = 'WILDCARD_example_com' }
            @{ name = '*.host-name.example.com'; file = 'WILDCARD_host-name_example_com' }
            @{ name = 'host-name.example.com'; file = 'host-name_example_com' }
        ) {
            New-CertificateSigningRequest -CommonName $name -Path "TestDrive:" -WarningAction SilentlyContinue
            "TestDrive:/$file.csr" | Should -Exist
            "TestDrive:/$file.key" | Should -Exist
        }
    }
}

Describe 'Join-CertificateWithKey' -Skip:(!$supported) {
    BeforeAll {
        # A self-signed certificate stands in for one issued by a CA.
        $rsa = [Security.Cryptography.RSA]::Create(2048)
        $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=join.example.com', $rsa,
            [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $issued = $request.CreateSelfSigned([DateTimeOffset]::Now.AddDays(-1), [DateTimeOffset]::Now.AddDays(1))
        Set-Content "$TestDrive/issued.cer" $issued.ExportCertificatePem()
        Set-Content "$TestDrive/issued.key" $rsa.ExportRSAPrivateKeyPem()
        $pfx = "$TestDrive/join_example_com.pfx"
    }

    It 'Should create a password protected PFX' {
        $password = [Net.NetworkCredential]::new('', 'pester').SecurePassword
        Join-CertificateWithKey -Certificate "$TestDrive/issued.cer" -PrivateKey "$TestDrive/issued.key" -Password $password

        $result = ConvertTo-X509Certificate -Path $pfx -Password $password
        $result.Thumbprint | Should -Be $issued.Thumbprint
        $result.HasPrivateKey | Should -BeTrue
        ConvertTo-X509Certificate -Path $pfx -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'Should not need a password' {
        Join-CertificateWithKey -Certificate "$TestDrive/issued.cer" -PrivateKey "$TestDrive/issued.key"
        (ConvertTo-X509Certificate -Path $pfx).HasPrivateKey | Should -BeTrue
    }

    It 'Should include intermediary certificates and warn about missing ones' {
        $result = Join-CertificateWithKey -Certificate "$TestDrive/issued.cer" -PrivateKey "$TestDrive/issued.key" `
            -IntermediaryCertificate "$PSScriptRoot/gdg2.cer", "$TestDrive/none.cer" -PassThru `
            -WarningVariable missing -WarningAction SilentlyContinue
        $result.Count | Should -Be 2
        $missing.Count | Should -Be 1
    }

    It 'Should report a key that does not match' {
        Set-Content "$TestDrive/other.key" ([Security.Cryptography.RSA]::Create(2048).ExportRSAPrivateKeyPem())
        Join-CertificateWithKey -Certificate "$TestDrive/issued.cer" -PrivateKey "$TestDrive/other.key" `
            -ErrorVariable failure -ErrorAction SilentlyContinue
        $failure[0].FullyQualifiedErrorId | Should -BeLike 'JoinFailed*'
    }
}

Describe 'Older PowerShell versions' -Skip:$supported {
    It 'Should explain that <name> needs a newer version' -ForEach @(
        @{ name = 'New-CertificateSigningRequest'; arguments = @{ CommonName = 'a' } }
        @{ name = 'Join-CertificateWithKey'; arguments = @{ Certificate = 'a'; PrivateKey = 'b' } }
    ) {
        { & $name @arguments } | Should -Throw '*requires PowerShell 7.4 or later*'
    }
}
