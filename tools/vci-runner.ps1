# Parte PowerShell di tools/vci: non lanciarlo a mano. Server e file di sessione arrivano da $env:VCI_SERVER e
# $env:VCI_SES; il segreto di sessione non passa mai dalla riga di comando né viene stampato.
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet("login", "status", "run", "logout")][string]$Action,
    [string]$Code,
    [string]$File2
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$WarningPreference = "SilentlyContinue"
Import-Module VMware.VimAutomation.Core 3>$null

$server = $env:VCI_SERVER
$sesFile = $env:VCI_SES
$port = [int]($env:VCI_PORT ?? 443)

function Connect-Saved {
    try {
        $null = Connect-VIServer -Server $server -Port $port -Session (Get-Content -Raw -LiteralPath $sesFile).Trim() -ErrorAction Stop
    } catch {
        # Il messaggio di PowerCLI contiene l'identificativo di sessione: mai stamparlo.
        $msg = $_.Exception.Message -replace '(?i)session\s*id\s*:?\s*"?[0-9a-f]{20,}"?', 'session id [nascosto]' -replace '[0-9a-f]{32,}', '[nascosto]'
        [Console]::Error.WriteLine("vci: sessione per $server scaduta o non valida: 'vci login' ($msg)")
        exit 4
    }
}

switch ($Action) {
    "login" {
        if ($env:VCI_CRED_STDIN -eq "1") {
            # dal vault, via tools/vci: utente e password su due righe di stdin (pipe)
            $u = [Console]::In.ReadLine()
            $sec = ConvertTo-SecureString ([Console]::In.ReadLine()) -AsPlainText -Force
            $cred = [pscredential]::new($u, $sec)
            Remove-Variable sec
        } else {
            $cred = Get-Credential -Message "vCenter $server"
        }
        $s = Connect-VIServer -Server $server -Port $port -Credential $cred
        Remove-Variable cred
        Set-Content -LiteralPath $sesFile -Value $s.SessionSecret -NoNewline
        & chmod 600 $sesFile
        "vci: connesso a $server come $($s.User) (vCenter $($s.Version)); sessione salvata"
    }
    "status" {
        Connect-Saved
        $v = $global:DefaultVIServer
        "vci: $server, utente $($v.User), vCenter $($v.Version) build $($v.Build)"
    }
    "logout" {
        Connect-Saved
        Disconnect-VIServer -Server $server -Force -Confirm:$false
    }
    "run" {
        Connect-Saved
        if ($Code) { & ([scriptblock]::Create($Code)) } else { & $File2 }
    }
}
