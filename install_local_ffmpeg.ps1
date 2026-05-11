param(
    [string]$Version = "8.1",
    [string]$PackageUrl = "https://www.gyan.dev/ffmpeg/builds/packages/ffmpeg-8.1-essentials_build.zip",
    [string]$Sha256 = "8748283d821613d930b0e7be685aaa9df4ca6f0ad4d0c42fd02622b3623463c6"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$WorkspaceRoot = "F:\AI_Workspace"
$ToolsRoot = Join-Path $WorkspaceRoot "tools"
$FfmpegRoot = Join-Path $ToolsRoot "ffmpeg"
$CurrentRoot = Join-Path $FfmpegRoot "current"
$TempRoot = Join-Path $FfmpegRoot "_tmp"
$ZipPath = Join-Path $FfmpegRoot "ffmpeg-$Version-essentials_build.zip"

function Write-Step([string]$Message) {
    Write-Host "[STEP] $Message" -ForegroundColor Cyan
}

foreach ($dir in @($ToolsRoot, $FfmpegRoot, $TempRoot)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}

Write-Step "Downloading local FFmpeg package to F drive"
Invoke-WebRequest -Uri $PackageUrl -OutFile $ZipPath

Write-Step "Verifying package checksum"
$ActualSha256 = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($ActualSha256 -ne $Sha256.ToLowerInvariant()) {
    throw "FFmpeg checksum mismatch. Expected $Sha256 but got $ActualSha256"
}

if (Test-Path $TempRoot) {
    Remove-Item -LiteralPath $TempRoot -Recurse -Force
}
New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null

Write-Step "Extracting FFmpeg package"
Expand-Archive -Path $ZipPath -DestinationPath $TempRoot -Force

$ExtractedDir = Get-ChildItem -LiteralPath $TempRoot -Directory | Select-Object -First 1
if (-not $ExtractedDir) {
    throw "FFmpeg package extraction failed."
}

$ExtractedBin = Join-Path $ExtractedDir.FullName "bin"
if (-not (Test-Path (Join-Path $ExtractedBin "ffmpeg.exe"))) {
    throw "ffmpeg.exe not found after extraction."
}

if (Test-Path $CurrentRoot) {
    Remove-Item -LiteralPath $CurrentRoot -Recurse -Force
}
Move-Item -LiteralPath $ExtractedDir.FullName -Destination $CurrentRoot
Remove-Item -LiteralPath $TempRoot -Recurse -Force

$BinPath = Join-Path $CurrentRoot "bin"
Write-Host ""
Write-Host "Local FFmpeg is ready." -ForegroundColor Green
Write-Host "Bin: $BinPath"
