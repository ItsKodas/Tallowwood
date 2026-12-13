# Makes the zip to send to friends: raises the build number, runs the tests, exports, and zips the program
# with the guide. Stops at the first thing that fails and puts the old build number back.
#   powershell -ExecutionPolicy Bypass -File one-dusk/tools/package.ps1

$ErrorActionPreference = "Stop"
$project = Split-Path $PSScriptRoot -Parent
$settings = Join-Path $project "project.godot"
$dist = Join-Path $project "dist"
$name = "One Dusk connection test"
$preset = "Connection test"
$openSeconds = 60
$zipTries = 10
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Stop-Packaging([string]$why) { throw $why }

# Godot can finish happily after an error, so callers also check for what it should have made.
function Invoke-Godot([string]$step, [string[]]$arguments) {
    Write-Host "== $step"
    & godot_console --headless --path $project @arguments | Out-Host
    if ($LASTEXITCODE -ne 0) { Stop-Packaging "$step failed. The reason is in the lines above." }
}

function Assert-Made([string]$path, [string]$step) {
    if (-not (Test-Path $path)) { Stop-Packaging "$step didn't make $path. The reason is in the lines above." }
}

# Opens the program without a window, as a second copy so the owner's own name and color are left alone.
function Test-Opens([string]$program) {
    Write-Host "== Opening the exported program"
    $log = Join-Path $dist "opening.log"
    $opened = Start-Process $program -PassThru -ArgumentList "--headless", "--quit-after", "60", "--log-file", "`"$log`"", "--", "--copy=99"
    $null = $opened.Handle
    if (-not $opened.WaitForExit($openSeconds * 1000)) {
        $opened.Kill()
        Stop-Packaging "The exported program didn't close by itself within $openSeconds seconds."
    }
    Assert-Made $log "Opening the exported program"
    $errors = Select-String -Path $log -Pattern "ERROR"
    if ($opened.ExitCode -ne 0 -or $errors) {
        Get-Content $log | Out-Host
        Stop-Packaging "The exported program opens with errors. They're in the lines above."
    }
    Remove-Item $log -Confirm:$false
}

# Windows holds on to a program for a moment after it closes, usually to scan it.
function Compress-Folder([string]$folder, [string]$zip) {
    Write-Host "== Zipping"
    for ($try = 1; $try -le $zipTries; $try++) {
        try {
            Compress-Archive -Path (Join-Path $folder "*") -DestinationPath $zip -Force
            return
        } catch {
            if ($try -eq $zipTries) { throw }
            Start-Sleep -Seconds 2
        }
    }
}

$before = [IO.File]::ReadAllText($settings)
$folder = Join-Path $dist "to zip"
$isDone = $false
try {
    if (-not (Get-Command godot_console -ErrorAction SilentlyContinue)) {
        Stop-Packaging "Can't find godot_console. Install Godot 4.8 and try again."
    }
    if ($before -notmatch '(?m)^config/version="(\d+)"') {
        Stop-Packaging "project.godot has no config/version that's a whole number."
    }
    $build = [int]$Matches[1] + 1
    Write-Host "== Build $build"
    [IO.File]::WriteAllText($settings, ($before -replace '(?m)^config/version="\d+"', "config/version=`"$build`""), $utf8)

    Invoke-Godot "Importing" @("--import")
    Invoke-Godot "Testing" @("-s", "tests/run.gd")

    if (Test-Path $folder) { Remove-Item $folder -Recurse -Force -Confirm:$false }
    New-Item -ItemType Directory -Force $folder | Out-Null
    $program = Join-Path $folder "$name.exe"
    $guide = Join-Path $folder "HOW-TO-JOIN.html"
    Invoke-Godot "Exporting" @("--export-release", $preset, $program)
    Assert-Made $program "Exporting"
    Test-Opens $program
    Invoke-Godot "Writing the guide" @("-s", "tools/guide_page.gd", "--", $guide)
    Assert-Made $guide "Writing the guide"

    $zip = Join-Path $dist "One-Dusk-connection-test-$build.zip"
    Compress-Folder $folder $zip
    Assert-Made $zip "Zipping"
    # Only one zip stays, so nobody sends an old one by mistake.
    Get-ChildItem $dist -Filter "One-Dusk-connection-test-*.zip" | Where-Object { $_.FullName -ne $zip } | Remove-Item -Confirm:$false
    $isDone = $true
    Write-Host ("Done. Send this: {0} ({1:N1} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
} catch {
    Write-Host "STOPPED: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "There's no new zip to send. The build number is back to what it was." -ForegroundColor Red
    exit 1
} finally {
    if (-not $isDone) { [IO.File]::WriteAllText($settings, $before, $utf8) }
    if (Test-Path $folder) { Remove-Item $folder -Recurse -Force -Confirm:$false }
}
