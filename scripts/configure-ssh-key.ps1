[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$Alias,

    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$UserName,

    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z0-9.:-]+$')]
    [string]$HostName,

    [Parameter()]
    [ValidateRange(1, 65535)]
    [int]$Port = 22,

    [Parameter()]
    [switch]$PlanOnly
)

$ErrorActionPreference = 'Stop'

foreach ($command in 'ssh.exe', 'ssh-keygen.exe') {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw "$command is required. Install or enable Windows OpenSSH Client first."
    }
}

$sshDirectory = Join-Path $env:USERPROFILE '.ssh'
$configPath = Join-Path $sshDirectory 'config'
$safeAlias = $Alias.ToLowerInvariant()
$keyFileName = "codex_${safeAlias}_ed25519"
$keyPath = Join-Path $sshDirectory $keyFileName
$publicKeyPath = "$keyPath.pub"

if (Test-Path -LiteralPath $configPath) {
    foreach ($line in [IO.File]::ReadAllLines($configPath)) {
        if ($line -match '^\s*Host\s+(.+?)\s*$') {
            $patterns = $Matches[1] -split '\s+'
            if ($patterns -contains $Alias) {
                throw "SSH alias '$Alias' already exists in $configPath. Review it instead of overwriting it."
            }
        }
    }
}

if ((Test-Path -LiteralPath $keyPath) -xor (Test-Path -LiteralPath $publicKeyPath)) {
    throw "Only one file of the expected key pair exists at $keyPath. Stop and inspect it manually."
}

$plan = [ordered]@{
    Alias = $Alias
    Target = "$UserName@$HostName`:$Port"
    KeyPath = $keyPath
    ConfigPath = $configPath
    PasswordHandling = 'Visible CMD prompt; never stored'
}

if ($PlanOnly) {
    [pscustomobject]$plan
    return
}

if (-not $PSCmdlet.ShouldProcess($plan.Target, "Create and install SSH key for alias '$Alias'")) {
    return
}

New-Item -ItemType Directory -Path $sshDirectory -Force | Out-Null

if (-not (Test-Path -LiteralPath $keyPath)) {
    & ssh-keygen.exe -t ed25519 -f $keyPath -N '' -C "remote-server-workflow:$Alias"
    if ($LASTEXITCODE -ne 0) {
        throw "ssh-keygen failed with exit code $LASTEXITCODE."
    }
} else {
    Write-Host "Reusing the complete key pair at $keyPath"
}

$publicKey = ([IO.File]::ReadAllText($publicKeyPath)).Trim()
if ($publicKey -notmatch '^ssh-ed25519\s+[A-Za-z0-9+/=]+(?:\s+.*)?$') {
    throw 'The generated public key has an unexpected format.'
}

$publicKeyBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($publicKey))
$remoteInstall = "umask 077; mkdir -p ~/.ssh; touch ~/.ssh/authorized_keys; chmod 700 ~/.ssh; chmod 600 ~/.ssh/authorized_keys; printf '%s' '$publicKeyBase64' | base64 -d > ~/.ssh/.remote-server-workflow-key.tmp; grep -qxF -f ~/.ssh/.remote-server-workflow-key.tmp ~/.ssh/authorized_keys || { printf '\n' >> ~/.ssh/authorized_keys; cat ~/.ssh/.remote-server-workflow-key.tmp >> ~/.ssh/authorized_keys; printf '\n' >> ~/.ssh/authorized_keys; }; rm -f ~/.ssh/.remote-server-workflow-key.tmp"
$directHost = if ($HostName.Contains(':')) { "[$HostName]" } else { $HostName }
$sshTarget = "$UserName@$directHost"
$sshCommand = "ssh.exe -o BatchMode=no -o PubkeyAuthentication=no -o PreferredAuthentications=password,keyboard-interactive -o StrictHostKeyChecking=ask -p $Port $sshTarget `"$remoteInstall`""
$temporaryCmd = Join-Path $env:TEMP ("remote-server-workflow-{0}.cmd" -f [guid]::NewGuid().ToString('N'))
$cmdLines = @(
    '@echo off',
    "title Configure SSH key for $Alias",
    'echo Verify the server fingerprint if prompted, then enter the SSH password.',
    $sshCommand,
    'set "SSH_EXIT=%ERRORLEVEL%"',
    'if not "%SSH_EXIT%"=="0" echo SSH key installation failed with exit code %SSH_EXIT%.',
    'pause',
    'exit /b %SSH_EXIT%'
)

try {
    [IO.File]::WriteAllLines($temporaryCmd, $cmdLines, [Text.UTF8Encoding]::new($false))
    $process = Start-Process -FilePath $env:ComSpec -ArgumentList @('/d', '/c', "`"$temporaryCmd`"") -Wait -PassThru
} finally {
    if (Test-Path -LiteralPath $temporaryCmd) {
        Remove-Item -LiteralPath $temporaryCmd -Force
    }
}

if ($process.ExitCode -ne 0) {
    throw "Interactive SSH key installation failed with exit code $($process.ExitCode). The key pair was kept for a safe retry."
}

$verification = & ssh.exe -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=15 -i $keyPath -p $Port -- $sshTarget 'printf SSH_KEY_AUTH=ok' 2>&1
if ($LASTEXITCODE -ne 0 -or ($verification -join "`n") -notmatch 'SSH_KEY_AUTH=ok') {
    throw 'Public-key verification failed. OpenSSH config was not changed.'
}

$backupPath = $null
if (Test-Path -LiteralPath $configPath) {
    $backupPath = "$configPath.remote-server-workflow.$(Get-Date -Format 'yyyyMMddHHmmss').bak"
    Copy-Item -LiteralPath $configPath -Destination $backupPath
}

$newLine = [Environment]::NewLine
$prefix = ''
if (Test-Path -LiteralPath $configPath) {
    $existingConfig = [IO.File]::ReadAllText($configPath)
    if ($existingConfig.Length -gt 0 -and -not $existingConfig.EndsWith("`n")) {
        $prefix = $newLine
    }
}
$configBlock = @(
    "# BEGIN remote-server-workflow: $Alias",
    "Host $Alias",
    "    HostName $HostName",
    "    User $UserName",
    "    Port $Port",
    "    IdentityFile ~/.ssh/$keyFileName",
    '    IdentitiesOnly yes',
    '    BatchMode yes',
    '    StrictHostKeyChecking yes',
    "# END remote-server-workflow: $Alias"
) -join $newLine
[IO.File]::AppendAllText($configPath, $prefix + $configBlock + $newLine, [Text.UTF8Encoding]::new($false))

[pscustomobject]@{
    Status = 'configured'
    Alias = $Alias
    KeyPath = $keyPath
    ConfigPath = $configPath
    ConfigBackup = $backupPath
}
