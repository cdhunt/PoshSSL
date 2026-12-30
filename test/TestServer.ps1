# A small TLS 1.2 server on the loopback interface, for tests that need no network access.
# Dot-source this file in BeforeAll.

function New-TestCertificate {
    <# .SYNOPSIS Creates a self-signed server certificate for localhost. Nothing is added to a certificate store. #>
    param(
        [string]$Subject = 'CN=localhost',
        [DateTimeOffset]$NotBefore = [DateTimeOffset]::UtcNow.AddDays(-1),
        [DateTimeOffset]$NotAfter = [DateTimeOffset]::UtcNow.AddDays(1)
    )

    $key = [Security.Cryptography.RSA]::Create(2048)
    try {
        $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
            $Subject, $key, [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $names = [Security.Cryptography.X509Certificates.SubjectAlternativeNameBuilder]::new()
        $names.AddDnsName('localhost')
        $request.CertificateExtensions.Add($names.Build())
        $certificate = $request.CreateSelfSigned($NotBefore, $NotAfter)
        try {
            # Windows cannot serve TLS with an in-memory key, so load the certificate again from a PFX.
            $pfx = $certificate.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, 'test')
            [Security.Cryptography.X509Certificates.X509Certificate2]::new($pfx, 'test')
        } finally {
            $certificate.Dispose()
        }
    } finally {
        $key.Dispose()
    }
}

function Start-TestServer {
    <# .SYNOPSIS Starts a server on a free port. It completes the TLS handshake, then waits for the client to disconnect. #>
    param(
        [Parameter(Mandatory)]
        [Security.Cryptography.X509Certificates.X509Certificate2]$Certificate
    )

    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $listener.Start()

    $worker = [powershell]::Create()
    $null = $worker.AddScript({
            param($listener, $certificate)
            while ($true) {
                try { $client = $listener.AcceptTcpClient() } catch { return }
                $stream = $null
                try {
                    $client.ReceiveTimeout = 5000
                    $stream = [Net.Security.SslStream]::new($client.GetStream())
                    $stream.AuthenticateAsServer($certificate, $false, [Security.Authentication.SslProtocols]::Tls12, $false)
                    $null = $stream.ReadByte()
                } catch {
                    # The client went away, or does not support TLS 1.2. Some tests do that on purpose.
                } finally {
                    if ($stream) { $stream.Dispose() }
                    $client.Close()
                }
            }
        }).AddArgument($listener).AddArgument($Certificate)
    $null = $worker.BeginInvoke()

    [PSCustomObject]@{
        Port        = $listener.LocalEndpoint.Port
        Certificate = $Certificate
        Listener    = $listener
        Worker      = $worker
    }
}

function Stop-TestServer {
    <# .SYNOPSIS Stops a server and disposes of its certificate. #>
    param([Parameter(Mandatory)]$Server)

    $Server.Listener.Stop()
    $Server.Worker.Dispose()
    $Server.Certificate.Dispose()
}
