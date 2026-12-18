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
$dist = Join-Path $game "dist"

$version = (Select-String -Path (Join-Path $game "project.godot") -Pattern 'config/version="([^"]+)"').Matches[0].Groups[1].Value
Write-Host "Tallowwood $version"

if (-not $SkipBuild) {
	Push-Location $game
	try {
		godot_console --headless --path . --import | Out-Null
		godot_console --headless --path . -s tools/make_license.gd
		if ($LASTEXITCODE -ne 0) { throw "Making the license file failed" }
		godot_console --headless --path . --export-release "Tallowwood" "dist/Tallowwood.exe"
		if ($LASTEXITCODE -ne 0) { throw "The export failed" }
	} finally { Pop-Location }
}
foreach ($file in "Tallowwood.exe", "GODOT-LICENSE.txt", "libgodotsteam.windows.template_release.x86_64.dll", "steam_api64.dll") {
	if (-not (Test-Path (Join-Path $dist $file))) { throw "game\dist\$file is missing" }
}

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
