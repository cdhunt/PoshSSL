using System;
using System.Management.Automation;

namespace PoshSSL.Commands
{
    /// <summary>Shared behavior of the commands that create key material.</summary>
    public abstract class KeyFileCommand : PSCmdlet
    {
#if !NET
        protected override void BeginProcessing() => ThrowTerminatingError(new ErrorRecord(
            new PlatformNotSupportedException($"{MyInvocation.MyCommand.Name} requires PowerShell 7.4 or later."),
            "PowerShellVersionNotSupported", ErrorCategory.NotImplemented, null));
#endif

        /// <summary>Turns a common name into a file name.</summary>
        internal static string ToFileName(string commonName) =>
            commonName.Replace(".", "_").Replace("*", "WILDCARD");
    }
}
