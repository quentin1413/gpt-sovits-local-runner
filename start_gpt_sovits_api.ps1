param(
    [string]$BindAddr = "127.0.0.1",
    [int]$Port = 9880,
    [string]$Config = "GPT_SoVITS/configs/tts_infer.yaml"
)

$ErrorActionPreference = "Stop"

$WorkspaceRoot = "F:\AI_Workspace"
$ProjectRoot = Join-Path $WorkspaceRoot "GPT-SoVITS"
$EnvPrefix = Join-Path $WorkspaceRoot "envs\gpt-sovits"
$PythonExe = Join-Path $EnvPrefix "python.exe"
$CacheRoot = Join-Path $WorkspaceRoot "Cache"
$PreferredSharedFfmpegBin = Join-Path $WorkspaceRoot "tools\ffmpeg\btbn_shared\ffmpeg-master-latest-win64-gpl-shared\bin"
$FallbackFfmpegBin = Join-Path $WorkspaceRoot "tools\ffmpeg\current\bin"

if (Test-Path (Join-Path $PreferredSharedFfmpegBin "avcodec-62.dll")) {
    $LocalFfmpegBin = $PreferredSharedFfmpegBin
} else {
    $LocalFfmpegBin = $FallbackFfmpegBin
}

if (-not (Test-Path $PythonExe)) {
    throw "Environment Python not found: $PythonExe"
}

if (-not (Test-Path (Join-Path $LocalFfmpegBin "ffmpeg.exe"))) {
    throw "Local FFmpeg not found: $LocalFfmpegBin"
}

$env:HF_HOME = Join-Path $CacheRoot "huggingface"
$env:MODELSCOPE_CACHE = Join-Path $CacheRoot "modelscope"
$env:PIP_CACHE_DIR = Join-Path $CacheRoot "pip"
$env:TMP = Join-Path $CacheRoot "tmp"
$env:TEMP = Join-Path $CacheRoot "tmp"
$env:Path = "$LocalFfmpegBin;$EnvPrefix;$EnvPrefix\Scripts;$EnvPrefix\Library\bin;$EnvPrefix\Library\usr\bin;$EnvPrefix\Library\mingw-w64\bin;$env:Path"

Set-Location $ProjectRoot
Write-Host "Using ffmpeg: $((Get-Command ffmpeg).Source)"
Write-Host "Using ffprobe: $((Get-Command ffprobe).Source)"
& $PythonExe ".\api_v2.py" "-a" $BindAddr "-p" $Port "-c" $Config
