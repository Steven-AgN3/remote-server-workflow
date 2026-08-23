[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$Alias,

    [Parameter()]
    [string]$ProjectPath
)

$ErrorActionPreference = 'Stop'

if ($PSBoundParameters.ContainsKey('ProjectPath')) {
    if ([string]::IsNullOrWhiteSpace($ProjectPath) -or
        -not $ProjectPath.StartsWith('/') -or
        $ProjectPath -eq '/' -or
        $ProjectPath.IndexOfAny([char[]]"`r`n`0") -ge 0) {
        throw 'ProjectPath must be a non-root absolute POSIX path without control characters.'
    }
}

$pathBytes = [Text.Encoding]::UTF8.GetBytes($(if ($PSBoundParameters.ContainsKey('ProjectPath')) { $ProjectPath } else { '' }))
$pathBase64 = [Convert]::ToBase64String($pathBytes)

$remoteScript = @'
set -eu
project_b64="$1"

printf 'SSH_AUTH=ok\n'
printf 'USER=%s\n' "$(id -un)"
printf 'HOST=%s\n' "$(hostname)"

if command -v git >/dev/null 2>&1; then
    printf 'GIT=%s\n' "$(git --version)"
else
    printf 'GIT=missing\n'
fi

if command -v codex >/dev/null 2>&1; then
    printf 'CODEX=%s\n' "$(codex --version 2>/dev/null || printf 'present')"
elif [ -x "$HOME/.local/bin/codex" ]; then
    printf 'CODEX=%s\n' "$("$HOME/.local/bin/codex" --version 2>/dev/null || printf 'present')"
else
    printf 'CODEX=missing\n'
fi

if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
    printf 'SUDO_NONINTERACTIVE=yes\n'
else
    printf 'SUDO_NONINTERACTIVE=no\n'
fi

if [ -n "$project_b64" ]; then
    project="$(printf '%s' "$project_b64" | base64 -d)"
    [ "$project" != / ] || { printf 'ERROR=project-is-root\n' >&2; exit 20; }
    [ -d "$project" ] || { printf 'ERROR=project-not-found\n' >&2; exit 21; }
    resolved="$(realpath -e -- "$project")"
    [ "$resolved" != / ] || { printf 'ERROR=resolved-project-is-root\n' >&2; exit 22; }
    printf 'PROJECT=%s\n' "$resolved"

    if git -C "$resolved" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        printf 'GIT_REPOSITORY=yes\n'
        printf 'GIT_BRANCH=%s\n' "$(git -C "$resolved" branch --show-current)"
        printf '%s\n' 'GIT_STATUS_BEGIN'
        git -C "$resolved" status --short --branch
        printf '%s\n' 'GIT_STATUS_END'
    else
        printf 'GIT_REPOSITORY=no\n'
    fi
fi
'@

$scriptBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($remoteScript))
$remoteCommand = "printf '%s' '$scriptBase64' | base64 -d | bash -s -- '$pathBase64'"

& ssh -o BatchMode=yes -o ConnectTimeout=15 -- $Alias $remoteCommand
if ($LASTEXITCODE -ne 0) {
    throw "SSH preflight failed with exit code $LASTEXITCODE."
}
