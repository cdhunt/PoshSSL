using System.Management.Automation;
#if NET
using System;
using System.IO;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
#endif

namespace PoshSSL.Commands
{
    [Cmdlet(VerbsCommon.New, "CertificateSigningRequest", DefaultParameterSetName = "RSA")]
    [Alias("New-CSR")]
    [OutputType(typeof(string))]
    public class NewCertificateSigningRequestCommand : KeyFileCommand
    {
        [Parameter(Mandatory = true, Position = 0)]
        [Alias("CN")]
        public string CommonName { get; set; }

        [Parameter(Position = 1)]
        public string Organization { get; set; }

        [Parameter(Position = 2)]
        [Alias("OU")]
        public string OrganizationalUnit { get; set; }

        [Parameter]
        [Alias("L")]
        public string Locality { get; set; }

        [Parameter]
        [Alias("S", "ProvinceName")]
        public string State { get; set; }

        [Parameter]
        [Alias("C", "Region")]
        public string CountryCode { get; set; }

        [Parameter]
        [Alias("SAN")]
        public string[] SubjectAlternativeNames { get; set; }

        [Parameter(ParameterSetName = "RSA")]
        [ValidateSet("1024", "2048", "3072", "4096", "5120", "6144", "7168", "8192", "9216", "10240", "11264", "12288",
            "13312", "14336", "15360")]
        public int RSAKeyLength { get; set; } = 2048;

        [Parameter(ParameterSetName = "ECDSA")]
        public SwitchParameter ECDSAKey { get; set; }

        [Parameter]
        public string Path { get; set; }

        [Parameter]
        public SwitchParameter PassThru { get; set; }

#if NET
        private const string ServerAuthentication = "1.3.6.1.5.5.7.3.1";
        private const string ClientAuthentication = "1.3.6.1.5.5.7.3.2";

        protected override void ProcessRecord()
        {
            if (ECDSAKey)
            {
                ThrowTerminatingError(new ErrorRecord(
                    new NotImplementedException("ECDSA Key support is not yet implemented"),
                    "ECDSANotImplemented", ErrorCategory.NotImplemented, null));
            }

            using var key = RSA.Create(RSAKeyLength);
            var subject = Subject();
            WriteVerbose(subject.Name);

            var request = new CertificateRequest(subject, key, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
            request.CertificateExtensions.Add(new X509KeyUsageExtension(
                X509KeyUsageFlags.DigitalSignature | X509KeyUsageFlags.KeyEncipherment, true));
            request.CertificateExtensions.Add(new X509EnhancedKeyUsageExtension(
                new OidCollection { new Oid(ServerAuthentication), new Oid(ClientAuthentication) }, false));
            if (SubjectAlternativeNames?.Length > 0)
            {
                var names = new SubjectAlternativeNameBuilder();
                foreach (var name in SubjectAlternativeNames) { names.AddDnsName(name); }
                request.CertificateExtensions.Add(names.Build());
            }
            request.CertificateExtensions.Add(new X509SubjectKeyIdentifierExtension(request.PublicKey, false));

            var directory = GetUnresolvedProviderPathFromPSPath(string.IsNullOrEmpty(Path) ? "." : Path);
            var baseName = System.IO.Path.Combine(directory, ToFileName(CommonName));
            var keyFile = baseName + ".key";
            var pem = request.CreateSigningRequestPem();
            try
            {
                File.WriteAllText(keyFile, key.ExportRSAPrivateKeyPem() + Environment.NewLine, Encoding.ASCII);
                WriteWarning($"'{keyFile}' is not encrypted. Be sure to store this file in a secure location.");
                File.WriteAllText(baseName + ".csr", pem + Environment.NewLine, Encoding.ASCII);
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException)
            {
                ThrowTerminatingError(new ErrorRecord(e, "WriteFailed", ErrorCategory.WriteError, directory));
            }

            if (PassThru) { WriteObject(pem); }
        }

        private X500DistinguishedName Subject()
        {
            var builder = new X500DistinguishedNameBuilder();
            builder.AddCommonName(CommonName);
            if (!string.IsNullOrEmpty(Organization)) { builder.AddOrganizationName(Organization); }
            if (!string.IsNullOrEmpty(OrganizationalUnit)) { builder.AddOrganizationalUnitName(OrganizationalUnit); }
            if (!string.IsNullOrEmpty(Locality)) { builder.AddLocalityName(Locality); }
            if (!string.IsNullOrEmpty(State)) { builder.AddStateOrProvinceName(State); }
            if (!string.IsNullOrEmpty(CountryCode)) { builder.AddCountryOrRegion(CountryCode); }
            return builder.Build();
        }
#endif
    }
}
