using System.Management.Automation;
using System.Security;
using System.Security.Cryptography.X509Certificates;
#if NET
using System;
using System.IO;
using System.Net;
using System.Security.Cryptography;
#endif

namespace PoshSSL.Commands
{
    [Cmdlet(VerbsCommon.Join, "CertificateWithKey")]
    [OutputType(typeof(X509Certificate2))]
    public class JoinCertificateWithKeyCommand : KeyFileCommand
    {
        [Parameter(Mandatory = true, Position = 0, ValueFromPipeline = true, ValueFromPipelineByPropertyName = true)]
        [Alias("PSPath")]
        public string Certificate { get; set; }

        [Parameter(Mandatory = true, Position = 1, ValueFromPipelineByPropertyName = true)]
        public string PrivateKey { get; set; }

        [Parameter(Position = 2)]
        [ValidateNotNullOrEmpty]
        public string[] IntermediaryCertificate { get; set; }

        [Parameter(Position = 3)]
        public SecureString Password { get; set; }

        [Parameter]
        public SwitchParameter PassThru { get; set; }

#if NET
        protected override void ProcessRecord()
        {
            try
            {
                var certificateFile = GetUnresolvedProviderPathFromPSPath(Certificate);
                using var issued = new X509Certificate2(certificateFile);
                using var key = RSA.Create();
                key.ImportFromPem(File.ReadAllText(GetUnresolvedProviderPathFromPSPath(PrivateKey)));

                var collection = new X509Certificate2Collection(issued.CopyWithPrivateKey(key));
                foreach (var path in IntermediaryCertificate ?? Array.Empty<string>())
                {
                    var file = GetUnresolvedProviderPathFromPSPath(path);
                    if (!File.Exists(file))
                    {
                        WriteWarning($"Intermediary certificate '{file}' does not exist and is not included.");
                        continue;
                    }
                    var intermediary = new X509Certificate2(file);
                    collection.Add(intermediary);
                    WriteVerbose($"Including '{intermediary.Subject}'. Collection now contains {collection.Count} certs.");
                }

                var name = ToFileName(issued.GetNameInfo(X509NameType.SimpleName, false));
                var pfxFile = Path.Combine(Path.GetDirectoryName(certificateFile), name + ".pfx");
                var password = Password == null ? null : new NetworkCredential(string.Empty, Password).Password;
                File.WriteAllBytes(pfxFile, collection.Export(X509ContentType.Pkcs12, password));
                WriteVerbose($"Saved PFX file as {pfxFile}.");

                if (PassThru) { WriteObject(collection, true); }
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException ||
                e is CryptographicException || e is ArgumentException)
            {
                WriteError(new ErrorRecord(e, "JoinFailed", ErrorCategory.InvalidData, Certificate));
            }
        }
#endif
    }
}
