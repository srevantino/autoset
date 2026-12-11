<#
    install.ps1 - public loader. Contains nothing sensitive: no token, no installer names,
    no client details. It only defines Install-AutoSett; nothing runs until you call it.

    Usage (token goes at the end, same shape as `irm url | iex`):

        irm https://raw.githubusercontent.com/srevantino/autoset/main/install.ps1|iex;Install-AutoSett '<TOKEN>'

    Unattended:

        irm https://raw.githubusercontent.com/srevantino/autoset/main/install.ps1|iex;Install-AutoSett '<TOKEN>' -Unattended

    Install-AutoSett authenticates to the PRIVATE srevantino/autoSett repo with the token you
    pass it, downloads it to C:\Setup\autoSett\ (script + apps\ installers), drops the token
    from the environment, and launches autoSett.ps1 from there.
#>

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
} catch { }

function Install-AutoSett {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Token,

        [switch]$Unattended,
        [switch]$Section1,
        [switch]$Apps,
        [switch]$Section2,
        [switch]$ResetState,
        [string]$ConfigPath = "",
        [string]$LogPath    = "C:\Setup\autoSett.log",
        [string]$StatePath  = "C:\Setup\autoSett.state.json"
    )

    $Owner  = "srevantino"
    $Repo   = "autosett"
    $Branch = "main"
    $Dest   = "C:\Setup\autoSett"

    function Info($m) { Write-Host "  >> $m" -ForegroundColor Cyan }
    function Fail($m) { Write-Host "  [FATAL] $m" -ForegroundColor Red }

    $Headers = @{
        Authorization = "token $Token"
        "User-Agent"  = "autoSett-installer"
    }

    $zipPath     = Join-Path $env:TEMP "autoSett_$([guid]::NewGuid().ToString('N')).zip"
    $extractRoot = Join-Path $env:TEMP "autoSett_extract_$([guid]::NewGuid().ToString('N'))"

    try {
        Info "Downloading autoSett from github.com/$Owner/$Repo@$Branch ..."
        Invoke-WebRequest -Uri "https://api.github.com/repos/$Owner/$Repo/zipball/$Branch" `
            -Headers $Headers -OutFile $zipPath -UseBasicParsing

        Info "Extracting..."
        Expand-Archive -LiteralPath $zipPath -DestinationPath $extractRoot -Force

        $inner = Get-ChildItem -LiteralPath $extractRoot -Directory | Select-Object -First 1
        if (-not $inner) { throw "Unexpected archive layout from GitHub (no top-level folder found)." }

        if (Test-Path -LiteralPath $Dest) {
            Remove-Item -LiteralPath $Dest -Recurse -Force
        }
        $destParent = Split-Path -Parent $Dest
        if (-not (Test-Path -LiteralPath $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        Move-Item -LiteralPath $inner.FullName -Destination $Dest -Force
    }
    catch {
        Fail $_.Exception.Message
        return
    }
    finally {
        Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $extractRoot -Recurse -Force -ErrorAction SilentlyContinue
        $Token = $null
        Remove-Variable Token -ErrorAction SilentlyContinue
    }

    $target = Join-Path $Dest "autoSett.ps1"
    if (-not (Test-Path -LiteralPath $target)) {
        Fail "autoSett.ps1 not found after download (expected at $target)."
        return
    }

    $argList = @()
    if ($Unattended) { $argList += "-Unattended" }
    if ($Section1)   { $argList += "-Section1" }
    if ($Apps)       { $argList += "-Apps" }
    if ($Section2)   { $argList += "-Section2" }
    if ($ResetState) { $argList += "-ResetState" }
    if ($ConfigPath) { $argList += @("-ConfigPath", $ConfigPath) }
    if ($LogPath)    { $argList += @("-LogPath", $LogPath) }
    if ($StatePath)  { $argList += @("-StatePath", $StatePath) }

    Info "Launching autoSett..."
    & $target @argList
}
