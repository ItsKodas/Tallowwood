# Builds Tallowwood and uploads it to Steam (app 5902640, depot 5902641).
#
#   .\steam\upload.ps1 -Login yoursteamlogin
#
# SteamCMD asks for your password and Steam Guard code itself; nothing is saved here.
# The build goes up to Steam but isn't made live: set it live on the Builds page in Steamworks.
param(
	[Parameter(Mandatory = $true)][string]$Login,
	[switch]$SkipBuild
)
$ErrorActionPreference = "Stop"
$here = $PSScriptRoot
$game = Join-Path (Split-Path $here) "game"

$version = (Select-String -Path (Join-Path $game "project.godot") -Pattern 'config/version="([^"]+)"').Matches[0].Groups[1].Value
Write-Host "Tallowwood $version"

# Everything in game\dist\Tallowwood goes up, so it's checked first: nothing missing, and nothing extra.
& (Join-Path $game "tools\build.ps1") -CheckOnly:$SkipBuild

# SteamCMD, Valve's command-line uploader, lives in steam\steamcmd (fetched from Valve the first time).
$steamcmd = Join-Path $here "steamcmd\steamcmd.exe"
if (-not (Test-Path $steamcmd)) {
	$zip = Join-Path $here "steamcmd.zip"
	Invoke-WebRequest "https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip" -OutFile $zip
	Expand-Archive $zip (Join-Path $here "steamcmd") -Force
	Remove-Item $zip
}

# The build script, with this version as the build's description on the Builds page.
$vdf = Join-Path $here "app_build_5902640.vdf"
(Get-Content (Join-Path $here "app_build_5902640.template.vdf") -Raw).Replace("{VERSION}", $version) |
	Set-Content $vdf -Encoding ascii

& $steamcmd +login $Login +run_app_build $vdf +quit
if ($LASTEXITCODE -ne 0) { throw "SteamCMD reported a problem (exit code $LASTEXITCODE)" }
Write-Host "Uploaded $version. Set it live on the Builds page: https://partner.steamgames.com/apps/builds/5902640"
