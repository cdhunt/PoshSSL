Describe 'Get-SSLCertificate' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../publish/PoshSSL" -Force
        . "$PSScriptRoot/TestServer.ps1"

        $now = [DateTimeOffset]::UtcNow
        $expired = Start-TestServer (New-TestCertificate -Subject 'CN=expired' -NotBefore $now.AddDays(-30) -NotAfter $now.AddDays(-1))
        $selfSigned = Start-TestServer (New-TestCertificate -Subject 'CN=self-signed')
    }

    AfterAll {
        foreach ($server in $expired, $selfSigned) { if ($server) { Stop-TestServer $server } }
    }

    Context 'Valid' {
        It "Returns <expected> (<name>)" -ForEach @(
            @{name = 'google.com'; expected = 'CN=*.google.com' }
            @{name = 'https://google.com'; expected = 'CN=*.google.com' }
            @{name = 'https://google.com/'; expected = 'CN=*.google.com' }
        ) {
            $cert = Get-SSLCertificate -ComputerName $name
            $cert.Subject | Should -be $expected
        }

        It 'Uses the port and the protocol' {
            $cert = Get-SSLCertificate -ComputerName 'https://localhost' -Port $selfSigned.Port -SslProtocol Tls12 -OutSslStreamVariable tls12Stream
            $cert.Subject | Should -Be 'CN=self-signed'
            $tls12Stream.SslProtocol | Should -Be 'Tls12'
        }
    }

    Context 'OutSslStreamVariable' {
        It "Sets OutSslStreamVariable" {
            $cert = Get-SSLCertificate -ComputerName 'google.com' -OutSslStreamVariable sslStreamValue
            $sslStreamvalue | Should -Not -BeNullOrEmpty
            $sslStreamvalue.CipherAlgorithm | Should -BeOfType 'Security.Authentication.CipherAlgorithmType'
            $sslStreamvalue.CipherStrength | Should -BeIn @(0, 40, 56, 80, 128, 168, 192, 256)
            $sslStreamvalue.HashAlgorithm | Should -BeOfType 'Security.Authentication.HashAlgorithmType'
            $sslStreamvalue.HashStrength | Should -BeIn @(0, 128, 160)
            $sslStreamvalue.KeyExchangeAlgorithm | Should -BeOfType 'Security.Authentication.ExchangeAlgorithmType'
            # X25519 reports 255.
            $sslStreamvalue.KeyExchangeStrength | Should -BeIn @(0, 255, 256, 512, 768, 1024, 2048)
            $sslStreamvalue.SslProtocol | Should -BeOfType 'Security.Authentication.SslProtocols'
        }
    }

    Context 'Invalid' {
        It 'Returns an expired certificate' {
            $cert = Get-SSLCertificate -ComputerName localhost -Port $expired.Port
            $cert.Subject | Should -Be 'CN=expired'
        }

        It 'Returns a self-signed certificate' {
            $cert = Get-SSLCertificate -ComputerName "https://localhost:$($selfSigned.Port)"
            $cert.Subject | Should -Be 'CN=self-signed'
        }

        It "Errors when server and client protocols do not match" {
            { Get-SSLCertificate -ComputerName "https://localhost:$($selfSigned.Port)/" -SslProtocol Tls11 -ErrorAction Stop } | Should -Throw
        }

        It 'Writes connection failures to the error stream' {
            $cert = Get-SSLCertificate -ComputerName localhost -Port 1 -ErrorVariable failure -ErrorAction SilentlyContinue
            $cert | Should -BeNullOrEmpty
            $failure[0].FullyQualifiedErrorId | Should -BeLike 'CertificateUnavailable*'
        }
    }
}
