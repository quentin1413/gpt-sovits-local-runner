param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$InputPath,
    [string]$OutputRoot = "F:\AI_Workspace\outputs\reference_extraction",
    [string]$PrimaryModel = "HP5_only_main_vocal",
    [string]$CleanupModel = "VR-DeEchoAggressive",
    [ValidateSet("wav", "flac", "mp3", "m4a")]
    [string]$Format = "wav",
    [switch]$SkipCleanup
)

$ErrorActionPreference = "Stop"

$WorkspaceRoot = Split-Path -Parent $PSCommandPath
$EnvPrefix = Join-Path $WorkspaceRoot "envs\gpt-sovits"
$PythonExe = Join-Path $EnvPrefix "python.exe"
$CacheRoot = Join-Path $WorkspaceRoot "Cache"
$LocalFfmpegBin = Join-Path $WorkspaceRoot "tools\ffmpeg\current\bin"
$WeightsInstaller = Join-Path $WorkspaceRoot "install_uvr5_weights.ps1"
$PythonScript = Join-Path $WorkspaceRoot "uvr5_extract_reference.py"

if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "Input file not found: $InputPath"
}

if (-not (Test-Path -LiteralPath $PythonExe)) {
    throw "Environment Python not found: $PythonExe"
}

if (-not (Test-Path -LiteralPath (Join-Path $LocalFfmpegBin "ffmpeg.exe"))) {
    throw "Local FFmpeg not found: $LocalFfmpegBin"
}

if (-not (Test-Path -LiteralPath $WeightsInstaller)) {
    throw "UVR5 installer not found: $WeightsInstaller"
}

if (-not (Test-Path -LiteralPath $PythonScript)) {
    throw "UVR5 extraction script not found: $PythonScript"
}

$ResolvedInputPath = (Resolve-Path -LiteralPath $InputPath).Path

$env:HF_HOME = Join-Path $CacheRoot "huggingface"
$env:MODELSCOPE_CACHE = Join-Path $CacheRoot "modelscope"
$env:PIP_CACHE_DIR = Join-Path $CacheRoot "pip"
$env:TMP = Join-Path $CacheRoot "tmp"
$env:TEMP = Join-Path $CacheRoot "tmp"
$env:Path = "$LocalFfmpegBin;$EnvPrefix;$EnvPrefix\Scripts;$EnvPrefix\Library\bin;$EnvPrefix\Library\usr\bin;$EnvPrefix\Library\mingw-w64\bin;$env:Path"

Write-Host "[STEP] Ensuring UVR5 weights are available..." -ForegroundColor Cyan
& $WeightsInstaller -WorkspaceRoot $WorkspaceRoot

$PythonArgs = @(
    $PythonScript,
    "--input-path", $ResolvedInputPath,
    "--output-root", $OutputRoot,
    "--primary-model", $PrimaryModel,
    "--format", $Format
)

if ($SkipCleanup) {
    $PythonArgs += "--skip-cleanup"
} else {
    $PythonArgs += @("--cleanup-model", $CleanupModel)
}

Write-Host "[STEP] Running reference-extraction pipeline..." -ForegroundColor Cyan
Write-Host "Using ffmpeg: $((Get-Command ffmpeg).Source)"
Write-Host "Using ffprobe: $((Get-Command ffprobe).Source)"
& $PythonExe @PythonArgs
