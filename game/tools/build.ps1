# Builds the game into the folder people download, checks nothing's missing, and zips it:
#
#   .\tools\build.ps1
#
#   dist\Tallowwood\                        Tallowwood.exe, Tallowwood.pck, music, sounds, the license and Steam's files
#   dist\Tallowwood-<version>-windows.zip   the same, for a GitHub release. steam\upload.ps1 sends the folder to Steam.
#
# -CheckOnly checks the folder that's there, and builds nothing.
param([switch]$CheckOnly)
$ErrorActionPreference = "Stop"
$game = Split-Path $PSScriptRoot
$dist = Join-Path $game "dist"
$out = Join-Path $dist "Tallowwood"
$folders = "music", "sounds"
$files = "Tallowwood.exe", "Tallowwood.pck", "GODOT-LICENSE.txt", "libgodotsteam.windows.template_release.x86_64.dll", "steam_api64.dll"

function Invoke-Godot {
	& godot_console --headless --audio-driver Dummy --path $game @args | Out-Host
	if ($LASTEXITCODE -ne 0) { throw "Godot stopped with code $LASTEXITCODE on: $args" }
}

# Everything that belongs in the folder: {its place in there: where it comes from, or "" if the export makes it}.
function Get-Wanted {
	$wanted = @{}
	foreach ($file in $files) { $wanted[$file] = "" }
	foreach ($folder in $folders) {
		foreach ($song in Get-ChildItem (Join-Path $game $folder) -Filter *.ogg) { $wanted["$folder\$($song.Name)"] = $song.FullName }
	}
	$wanted
}

# Nothing missing, nothing empty, nothing extra, and every song and sound the same as the project's.
function Test-Build {
	if (-not (Test-Path $out)) { throw "There's no build in $out" }
	$wanted = Get-Wanted
	$there = @{}
	foreach ($file in Get-ChildItem $out -Recurse -File -Force) { $there[$file.FullName.Substring($out.Length + 1)] = $file }
	$wrong = @()
	foreach ($name in $wanted.Keys) {
		if (-not $there.ContainsKey($name) -or $there[$name].Length -eq 0) { $wrong += "missing: $name" }
		elseif ($wanted[$name] -and (Get-FileHash $there[$name].FullName).Hash -ne (Get-FileHash $wanted[$name]).Hash) { $wrong += "not the project's: $name" }
	}
	foreach ($name in $there.Keys) { if (-not $wanted.ContainsKey($name)) { $wrong += "shouldn't be there: $name" } }
	if ($wrong) { throw "The build in $out isn't right:`n$(($wrong | Sort-Object) -join "`n")" }
	Write-Host "All $($wanted.Count) files are there."
}

if ($CheckOnly) {
	Test-Build
	return
}

$version = (Select-String -Path (Join-Path $game "project.godot") -Pattern 'config/version="([^"]+)"').Matches[0].Groups[1].Value
Write-Host "Tallowwood $version"
# A copy that's being played can't be deleted, so that goes first, before anything else is gone.
$exe = Join-Path $out "Tallowwood.exe"
if (Test-Path $exe) {
	try { Remove-Item $exe -Force } catch { throw "Close the Tallowwood that's running from $out first" }
}
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory $out | Out-Null

Invoke-Godot --import
Invoke-Godot -s tools/make_license.gd
Invoke-Godot --export-release "Tallowwood" "dist/Tallowwood/Tallowwood.exe"
foreach ($folder in $folders) {
	New-Item -ItemType Directory (Join-Path $out $folder) | Out-Null
	Copy-Item (Join-Path $game "$folder\*.ogg") (Join-Path $out $folder)
}
Test-Build

# Compress-Archive writes folders in a way only Windows can read.
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = Join-Path $dist "Tallowwood-$version-windows.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
$archive = [IO.Compression.ZipFile]::Open($zip, "Create")
try {
	foreach ($name in (Get-Wanted).Keys | Sort-Object) {
		[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $out $name), $name.Replace("\", "/")) | Out-Null
	}
} finally { $archive.Dispose() }
Write-Host "Made $zip ($([math]::Round((Get-Item $zip).Length / 1MB)) MB)"
