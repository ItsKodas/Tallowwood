# Films the trailer in Godot's movie mode and makes the MP4 for Steam.
#
#   .\film.ps1                 the whole trailer: dist\trailer\tallowwood-trailer-3.mp4
#   .\film.ps1 -From sundown   from the sundown shot to the end: dist\trailer\tallowwood-trailer-3-from-sundown.mp4
#   .\film.ps1 -Only walls     just the walls shot: dist\trailer\tallowwood-trailer-3-only-walls.mp4
#   .\film.ps1 -Name rough     the whole trailer as dist\trailer\rough.mp4
#
# The first trailer (December 2026) was tallowwood-trailer.mp4, and tallowwood-trailer-2.mp4 is this one before it had an opening. This
# has its own name, so filming never writes over them.
#
# It needs godot_console, ffmpeg and ffprobe on the PATH (or -Godot, -Ffmpeg and -Ffprobe), and the song's WAV in
# music\originals beside game\. The window opens on the side monitor (-Screen, counted from 0) and never takes the keyboard,
# and nothing plays out loud: the sound only goes into the film. Filming runs slower than real time; the picture and the music still come out in step, because the trailer goes by the frames' own time.
#
# The movie is as big as the project's viewport, not the window, so for 1080p it puts an override.cfg in game\ for the
# run: a 1920x1080 viewport. The game sets its own scale for it, exactly as on a 1080p screen. The same file gives the run a user folder of its own, so it never touches the saves, settings or logs of whoever
# plays on this computer, and writes no log. It puts back whatever override.cfg was there before, or removes its own, however the run ends.
#
# Godot records into PNG pictures and a WAV, not its AVI: the AVI's pictures are JPEGs, which smudge the dithering before
# the MP4 squeezes it again (in a test, its frames were 27.8 dB from the true picture; the MP4's own colour squeeze alone is
# 32.7 dB). The pictures take about 1.5 GB while filming, and are deleted once the MP4 is made.

param(
	[string]$From = "",
	[string]$Only = "",
	[string]$Godot = "godot_console",
	[string]$Ffmpeg = "ffmpeg",
	[string]$Ffprobe = "ffprobe",
	[string]$Name = "tallowwood-trailer-3",
	[int]$Screen = 1,
	# Godot is stopped if it takes longer than this.
	[int]$Minutes = 40
)

$ErrorActionPreference = "Stop"

if ($From -and $Only) {
	Write-Error "Give -From or -Only, not both."
	exit 1
}

if ($Name -in @("tallowwood-trailer", "tallowwood-trailer-2")) {
	Write-Error "$Name is an earlier trailer's name. Pick another."
	exit 1
}
# Before anything's filmed, as a missing one would only show at the end.
foreach ($tool in @($Godot, $Ffmpeg, $Ffprobe)) {
	if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
		Write-Error "Can't find $tool. Put it on the PATH, or say where it is with -Godot, -Ffmpeg or -Ffprobe."
		exit 1
	}
}

$game = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$out = Join-Path $game "dist\trailer"
New-Item -ItemType Directory -Force $out | Out-Null

$options = @()
if ($From) {
	$Name += "-from-$From"
	$options = @("--from", $From)
}
if ($Only) {
	$Name += "-only-$Only"
	$options = @("--only", $Only)
}
$frames = Join-Path $out "$Name-frames"
$pictures = Join-Path $frames "f.png"
$sound = Join-Path $frames "f.wav"
$mp4 = Join-Path $out "$Name.mp4"

# For the run only: 1080p, no keyboard focus, and a user folder of its own.
$override = Join-Path $game "override.cfg"
$before = $null
# The first line of this script's own. One left behind by a run that was stopped hard isn't anybody's to keep.
$marker = "; Made by tools/trailer/film.ps1 while it films. Safe to delete."
if ((Test-Path $override) -and (Get-Content $override -TotalCount 1) -ne $marker) {
	$before = [System.IO.File]::ReadAllBytes($override)
}
$settings = @"
$marker

[application]

config/use_custom_user_dir=true
config/custom_user_dir_name="Plan Ahead trailer tests"

[debug]

file_logging/enable_file_logging=false
file_logging/enable_file_logging.pc=false

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/no_focus=true
"@

# How many frames Godot should film, from the shots' bars in shots.gd and the song's tempo and fade in cut.gd: a cheap check
# that the film ran right to its end. $null if they can't be read.
function Get-ExpectedFrames {
	$shots = Get-Content (Join-Path $PSScriptRoot "shots.gd") | ForEach-Object {
		if ($_ -match '\{"scene": "(\w+)", "bars": ([\d.]+)') {
			[pscustomobject]@{ Scene = $Matches[1]; Bars = [double]$Matches[2] }
		}
	}
	$cut = Get-Content -Raw (Join-Path $PSScriptRoot "cut.gd")
	if (-not $shots -or $cut -notmatch 'const BPM := ([\d.]+)') {
		return $null
	}
	$bar = 240.0 / [double]$Matches[1]
	if ($cut -notmatch 'const FADE_OUT := ([\d.]+)') {
		return $null
	}
	$fade = [double]$Matches[1]
	$Names = @($shots | ForEach-Object { $_.Scene })
	$first = 0
	$last = $Names.Count - 1
	if ($From) {
		$first = $Names.IndexOf($From)
	}
	if ($Only) {
		$first = $Names.IndexOf($Only)
		$last = $first
	}
	if ($first -lt 0) {
		return $null
	}
	$seconds = 0.0
	foreach ($shot in @($shots)[$first..$last]) {
		$seconds += $shot.Bars * $bar
	}
	if ($last -eq $Names.Count - 1) {
		$seconds += $fade
	}
	return $seconds * 60
}

function Quote([string]$text) {
	if ($text -match '[\s"]') {
		return '"' + ($text -replace '"', '\"') + '"'
	}
	return $text
}

$filming = $null
$started = Get-Date
try {
	[System.IO.File]::WriteAllText($override, $settings)
	if (Test-Path $frames) {
		Remove-Item -Recurse -Force $frames
	}
	New-Item -ItemType Directory $frames | Out-Null
	# So an old one never passes for this one.
	if (Test-Path $mp4) {
		Remove-Item $mp4
	}
	$arguments = @("--path", $game, "--screen", "$Screen", "--audio-driver", "Dummy", "--write-movie", $pictures, "--fixed-fps", "60",
		"--resolution", "1920x1080", "res://tools/trailer/trailer.tscn")
	if ($options.Count -gt 0) {
		$arguments += @("--") + $options
	}
	$filming = Start-Process -FilePath $Godot -ArgumentList (($arguments | ForEach-Object { Quote $_ }) -join " ") `
		-NoNewWindow -PassThru
	# Without this, PowerShell can lose the exit code.
	$null = $filming.Handle
	Write-Host "Filming in Godot, process $($filming.Id). Stop it by that id if this is interrupted."
	if (-not $filming.WaitForExit($Minutes * 60000)) {
		throw "Godot was still filming after $Minutes minutes, so it was stopped; what it filmed is left in $frames."
	}
	$filming.WaitForExit()
	if ($filming.ExitCode -ne 0) {
		throw "Godot stopped with exit code $($filming.ExitCode); what it filmed is left in $frames."
	}
}
finally {
	if ($filming -and -not $filming.HasExited) {
		Stop-Process -Id $filming.Id -Force
	}
	if ($null -ne $before) {
		[System.IO.File]::WriteAllBytes($override, $before)
	}
	elseif (Test-Path $override) {
		Remove-Item $override
	}
}

if (-not (Test-Path $sound)) {
	Write-Error "Godot made no movie in $frames."
	exit 1
}
Write-Host ("Filmed in {0:N1} minutes." -f ((Get-Date) - $started).TotalMinutes)

$filmed = @(Get-ChildItem $frames -Filter "f*.png").Count
$expected = Get-ExpectedFrames
if ($null -eq $expected) {
	Write-Warning "Couldn't work out from shots.gd and cut.gd how many frames to expect, so the count isn't checked."
}
elseif ([math]::Abs($filmed - $expected) -gt 3) {
	Write-Error ("Godot filmed {0} frames, and the trailer should be about {1:N0}; what it filmed is left in {2}." -f $filmed, $expected, $frames)
	exit 1
}

# ffmpeg and ffprobe talk on stderr, which isn't a failure: their exit codes say that.
$ErrorActionPreference = "Continue"
# The pictures are RGB; they become HD video colours (BT.709), and the file says so, so players show the game's own colours.
& $Ffmpeg -hide_banner -loglevel error -y -framerate 60 -i (Join-Path $frames "f%08d.png") -i $sound `
	-vf "scale=out_color_matrix=bt709:out_range=tv,setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709:range=tv" `
	-colorspace bt709 -color_primaries bt709 -color_trc bt709 `
	-c:v libx264 -pix_fmt yuv420p -crf 16 -preset slow -c:a aac -b:a 256k -movflags +faststart $mp4
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $mp4)) {
	Write-Error "ffmpeg couldn't make the MP4; what Godot filmed is left in $frames."
	exit 1
}
Remove-Item -Recurse -Force $frames

$length = [double](& $Ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $mp4)
Write-Host ("The trailer: {0}" -f $mp4)
Write-Host ("Length: {0:N2} seconds" -f $length)
