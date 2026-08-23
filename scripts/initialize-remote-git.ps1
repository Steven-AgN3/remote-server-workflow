[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$Alias,

    [Parameter(Mandatory)]
    [string]$ProjectPath,

    [Parameter(Mandatory)]
    [string]$UserName,

    [Parameter(Mandatory)]
    [string]$UserEmail,

    [Parameter()]
    [ValidatePattern('^(?!-)(?!.*\.\.)[A-Za-z0-9._/-]+$')]
    [string]$InitialBranch = 'main',

    [Parameter()]
    [switch]$PlanOnly
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($ProjectPath) -or
    -not $ProjectPath.StartsWith('/') -or
    $ProjectPath -eq '/' -or
    $ProjectPath.IndexOfAny([char[]]"`r`n`0") -ge 0) {
    throw 'ProjectPath must be a non-root absolute POSIX path without control characters.'
}
if ([string]::IsNullOrWhiteSpace($UserName) -or $UserName.IndexOfAny([char[]]"`r`n`0") -ge 0) {
    throw 'UserName must not be blank or contain control characters.'
}
if ($UserEmail -notmatch '^[^@\s]+@[^@\s]+$' -or $UserEmail.IndexOfAny([char[]]"`r`n`0") -ge 0) {
    throw 'UserEmail must be a single email-like value without control characters.'
}

$plan = [ordered]@{
    Alias = $Alias
    ProjectPath = $ProjectPath
    InitialBranch = $InitialBranch
    GitIdentityScope = 'repository-local'
    UserName = $UserName
    UserEmail = $UserEmail
    CreatesCommit = $false
}

if ($PlanOnly) {
    [pscustomobject]$plan
    return
}

if (-not $PSCmdlet.ShouldProcess("$Alias`:$ProjectPath", 'Initialize Git repository if needed and set repository-local identity')) {
    return
}

function ConvertTo-Base64([string]$Value) {
    [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Value))
}

$pathBase64 = ConvertTo-Base64 $ProjectPath
$nameBase64 = ConvertTo-Base64 $UserName
$emailBase64 = ConvertTo-Base64 $UserEmail
$branchBase64 = ConvertTo-Base64 $InitialBranch

$remoteScript = @'
set -eu
decode() { printf '%s' "$1" | base64 -d; }
project="$(decode "$1")"
git_name="$(decode "$2")"
git_email="$(decode "$3")"
initial_branch="$(decode "$4")"

command -v git >/dev/null 2>&1 || { printf 'ERROR=git-missing\n' >&2; exit 30; }
[ "$project" != / ] || { printf 'ERROR=project-is-root\n' >&2; exit 31; }
[ -d "$project" ] || { printf 'ERROR=project-not-found\n' >&2; exit 32; }
resolved="$(realpath -e -- "$project")"
[ "$resolved" != / ] || { printf 'ERROR=resolved-project-is-root\n' >&2; exit 33; }

created=no
if git -C "$resolved" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    top="$(git -C "$resolved" rev-parse --show-toplevel)"
    [ "$top" = "$resolved" ] || { printf 'ERROR=project-is-inside-another-repository\n' >&2; exit 34; }
else
    git -C "$resolved" init -b "$initial_branch"
    created=yes
fi

git -C "$resolved" config --local user.name "$git_name"
git -C "$resolved" config --local user.email "$git_email"

printf 'PROJECT=%s\n' "$resolved"
printf 'GIT_CREATED=%s\n' "$created"
printf 'GIT_TOPLEVEL=%s\n' "$(git -C "$resolved" rev-parse --show-toplevel)"
printf 'GIT_BRANCH=%s\n' "$(git -C "$resolved" branch --show-current)"
printf 'GIT_USER_NAME=%s\n' "$(git -C "$resolved" config --local user.name)"
printf 'GIT_USER_EMAIL=%s\n' "$(git -C "$resolved" config --local user.email)"
printf '%s\n' 'GIT_STATUS_BEGIN'
git -C "$resolved" status --short --branch
printf '%s\n' 'GIT_STATUS_END'
'@

$scriptBase64 = ConvertTo-Base64 $remoteScript
$remoteCommand = "printf '%s' '$scriptBase64' | base64 -d | bash -s -- '$pathBase64' '$nameBase64' '$emailBase64' '$branchBase64'"
& ssh.exe -o BatchMode=yes -o ConnectTimeout=15 -- $Alias $remoteCommand
if ($LASTEXITCODE -ne 0) {
    throw "Remote Git initialization failed with exit code $LASTEXITCODE."
}
