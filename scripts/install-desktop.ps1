# Install this checkout with the CLI included in DeepSeek Harness Desktop.
[CmdletBinding()]
param(
    [string]$Launcher = "$env:LOCALAPPDATA\Programs\DeepSeek Harness\resources\runtime\cli\bin\dsh.cmd",
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$Profile = 'desktop'
)

$ErrorActionPreference = 'Stop'
$checkout = (Get-Item -LiteralPath (Join-Path $PSScriptRoot '..')).FullName
if (!(Test-Path -LiteralPath $Launcher -PathType Leaf)) {
    throw "Desktop launcher missing at $Launcher. Pass -Launcher with the full path to the desktop installation's dsh.cmd."
}
$Launcher = (Get-Item -LiteralPath $Launcher).FullName
$manifest = Get-Content -LiteralPath (Join-Path $checkout 'package.json') -Raw | ConvertFrom-Json
$version = & $Launcher --version
if ($LASTEXITCODE -ne 0 -or "$version".Trim() -ne $manifest.engines.dsh) {
    throw "This checkout targets Harness $($manifest.engines.dsh). The selected launcher reported '$version'."
}

Push-Location -LiteralPath $checkout
try {
    & pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    & pnpm build
    if ($LASTEXITCODE -ne 0) { throw 'Bundle build failed.' }
    & $Launcher plugin --profile $Profile add ("link:" + $checkout.Replace('\', '/'))
    if ($LASTEXITCODE -ne 0) { throw "Harness could not install the bundle in profile '$Profile'." }
    # The desktop CLI can manage plugins in the reserved profile. Only Electron can boot it or dump its configuration.
    $dshRoot = if ($env:DSH_HOME) { $env:DSH_HOME } else { Join-Path $env:USERPROFILE '.dsh' }
    $profileFile = Join-Path $dshRoot "profiles\$Profile\package.json"
    $installed = Get-Content -LiteralPath $profileFile -Raw | ConvertFrom-Json
    if ($installed.dsh.profile.bundles -notcontains $manifest.name) {
        throw "The profile manifest at '$profileFile' does not list $($manifest.name) as an active bundle."
    }
    Write-Host "Installed dsh-superagent in '$Profile'. Restart that profile and open Superagent in the sidebar."
} finally {
    Pop-Location
}
