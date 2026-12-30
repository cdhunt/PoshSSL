Describe 'Test-SSLCertificate' {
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

    Context 'Valid (Certificate)' {
        It "Returns True (<name>)" -ForEach @(
            @{name = 'google.com' }
            @{name = 'https://google.com' }
            @{name = 'https://google.com/' }
        ) {
            $result = Get-SSLCertificate -ComputerName $name | Test-SSLCertificate
            $result | Should -BeTrue
        }
    }

    Context 'Valid (Hostname)' {
        It "Returns True (<name>)" -ForEach @(
            @{name = 'google.com' }
            @{name = 'https://google.com' }
            @{name = 'https://google.com/' }
        ) {
            $result = Test-SSLCertificate -ComputerName $name
            $result | Should -BeTrue
        }

    }

    Context 'Invalid' {
        # A self-signed certificate is never trusted, so the chain of the expired one has both errors.
        It 'Returns False for an expired certificate' {
            $result = Get-SSLCertificate -ComputerName localhost -Port $expired.Port | Test-SSLCertificate -ErrorAction SilentlyContinue
            $result | Should -BeFalse
            $error[0].TargetObject.ChainElements.Certificate.Subject | Should -Contain 'CN=expired'
            $error[0].TargetObject.ChainStatus.Status | Should -Contain 'NotTimeValid'
        }

        It 'Returns False for a self-signed certificate' {
            $result = Get-SSLCertificate -ComputerName localhost -Port $selfSigned.Port | Test-SSLCertificate -ErrorAction SilentlyContinue
            $result | Should -BeFalse
            $error[0].TargetObject.ChainElements.Certificate.Subject | Should -Contain 'CN=self-signed'
            $error[0].TargetObject.ChainStatus.Status | Should -Contain 'UntrustedRoot'
            $error[0].TargetObject.ChainStatus.Status | Should -Not -Contain 'NotTimeValid'
        }

        It 'Uses the port from <Source>' -ForEach @(
            @{ Source = 'the parameter' }
            @{ Source = 'the URL' }
        ) {
            $target = if ($Source -eq 'the URL') { @{ ComputerName = "https://localhost:$($selfSigned.Port)/" } } else { @{ ComputerName = 'https://localhost'; Port = $selfSigned.Port } }
            $result = Test-SSLCertificate @target -ErrorAction SilentlyContinue
            $result | Should -BeFalse
            $error[0].TargetObject.ChainElements.Certificate.Subject | Should -Contain 'CN=self-signed'
        }
    }
}
