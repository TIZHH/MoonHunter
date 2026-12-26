param(
    [string]$Engine = 'D:\godot\Godot_v4.6.1-stable_win64.exe\Godot_v4.6.1-stable_win64_console.exe'
)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$version = (Select-String -LiteralPath project.godot -Pattern '^config/version="([0-9.]+)"$').Matches.Groups[1].Value
if (!$version) { throw 'No version found' }
$zip = "dist/MoonHunter-$version-Win64.zip"
$stage = ".build/MoonHunter-$version.exe"
if (Test-Path -LiteralPath $zip) { throw 'This release already exists.' }
if (Get-Process -Name 'MoonHunter*','Godot*' -ErrorAction SilentlyContinue) { throw 'Game or Godot already running. Keep the previous release.' }
& $Engine --headless --export-release 'Windows Desktop' $stage
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $stage)) { throw 'Export failed' }
$proc = Start-Process -FilePath $stage -ArgumentList '--quit-after','120','--verbose' -WindowStyle Hidden -PassThru -Wait -RedirectStandardError .build/guiError.txt -RedirectStandardOutput .build/guiOut.txt
if ($proc.ExitCode -ne 0 -or (Select-String -Path .build/guiError.txt,.build/guiOut.txt -Pattern '(^ERROR|SCRIPT ERROR)')) { throw 'Release startup failed' }
if (!(Select-String -Path .build/guiOut.txt -SimpleMatch 'res://scripts/game.gdc')) { throw 'Main script not loaded' }
$hash=(Get-FileHash -LiteralPath $stage).Hash
if (Get-Process -Name MoonHunter -ErrorAction SilentlyContinue) { throw 'Game is in use' }
$backup=Join-Path -Path (Resolve-Path -LiteralPath .build).Path -ChildPath "previous-release.exe"
[System.IO.File]::Replace((Resolve-Path -LiteralPath $stage).Path,(Resolve-Path -LiteralPath dist/MoonHunter.exe).Path,$backup)
Compress-Archive -LiteralPath 'dist/MoonHunter.exe','dist/试玩说明.txt','dist/Godot-Notices.txt' -DestinationPath $zip
$archive=[System.IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $zip).Path)
try {
    $entry=$archive.GetEntry("MoonHunter.exe").Open()
    try { if ((Get-FileHash -InputStream $entry).Hash -ne $hash) { throw 'Mismatched EXE in archive' } }
    finally { $entry.Dispose() }
} finally { $archive.Dispose() }
Write-Output "Verified $zip $hash"
