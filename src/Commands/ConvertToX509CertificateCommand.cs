using System;
using System.Collections.Generic;
using System.Management.Automation;
using System.Security;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace PoshSSL.Commands
{
    [Cmdlet(VerbsData.ConvertTo, "X509Certificate")]
    [Alias("ConvertTo-Certificate")]
    [OutputType(typeof(X509Certificate2))]
    public class ConvertToX509CertificateCommand : PSCmdlet
    {
        [Parameter(Mandatory = true, Position = 0, ValueFromPipeline = true, ValueFromPipelineByPropertyName = true)]
        [Alias("PSPath")]
        public string Path { get; set; }

        [Parameter(Position = 1)]
        public SecureString Password { get; set; }

        protected override void ProcessRecord()
        {
            IEnumerable<string> files;
            try
            {
                files = GetResolvedProviderPathFromPSPath(Path, out _);
            }
            catch (Exception e) when (e is ItemNotFoundException || e is DriveNotFoundException)
            {
                WriteError(new ErrorRecord(e, "CertificateNotFound", ErrorCategory.ObjectNotFound, Path));
                return;
            }

            foreach (var file in files)
            {
                try
                {
                    WriteObject(Password == null ? new X509Certificate2(file) : new X509Certificate2(file, Password));
                }
                catch (CryptographicException e)
                {
                    var message = $"Could not convert file at '{file}' to a x509Certificate2 object. {e.Message}";
                    WriteError(new ErrorRecord(new CryptographicException(message, e), "InvalidCertificate",
                        ErrorCategory.InvalidData, file));
                }
            }
        }
    }
}
