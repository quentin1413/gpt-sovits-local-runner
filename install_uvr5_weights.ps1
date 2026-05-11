param(
    [string]$WorkspaceRoot = "F:\AI_Workspace"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$WeightsRoot = Join-Path $WorkspaceRoot "GPT-SoVITS\tools\uvr5\uvr5_weights"

$Artifacts = @(
    @{
        RelativePath = "HP3_all_vocals.pth"
        Url = "https://huggingface.co/lj1995/VoiceConversionWebUI/resolve/main/uvr5_weights/HP3_all_vocals.pth?download=1"
        Sha256 = "45e6b65199e781b4a6542002699be9f19cd3d1cb7d1558bc2bfbcd84674dfe28"
    },
    @{
        RelativePath = "HP5_only_main_vocal.pth"
        Url = "https://huggingface.co/lj1995/VoiceConversionWebUI/resolve/main/uvr5_weights/HP5_only_main_vocal.pth?download=1"
        Sha256 = "5908891829634926119720241e8573d97cbeb8277110a7512bdb0bd7563258ee"
    },
    @{
        RelativePath = "VR-DeEchoAggressive.pth"
        Url = "https://huggingface.co/lj1995/VoiceConversionWebUI/resolve/main/uvr5_weights/VR-DeEchoAggressive.pth?download=1"
        Sha256 = "8c8fd1582f9aabc363e47af62ddb88df6cae7e064cae75bbf041a067a5e0aee2"
    },
    @{
        RelativePath = "onnx_dereverb_By_FoxJoy\vocals.onnx"
        Url = "https://huggingface.co/lj1995/VoiceConversionWebUI/resolve/main/uvr5_weights/onnx_dereverb_By_FoxJoy/vocals.onnx?download=1"
        Sha256 = "233bb5c6aaa365e568659a0a81211746fa881f8f47f82d9e864fce1f7692db80"
    }
)

function Write-Step([string]$Message) {
    Write-Host "[STEP] $Message" -ForegroundColor Cyan
}

function Get-ArtifactHash([string]$Path) {
    $Stream = [System.IO.File]::OpenRead($Path)
    try {
        $Sha256 = [System.Security.Cryptography.SHA256]::Create()
        try {
            $HashBytes = $Sha256.ComputeHash($Stream)
        }
        finally {
            $Sha256.Dispose()
        }
    }
    finally {
        $Stream.Dispose()
    }

    ([System.BitConverter]::ToString($HashBytes)).Replace("-", "").ToLowerInvariant()
}

function Ensure-Artifact([hashtable]$Artifact) {
    $DestinationPath = Join-Path $WeightsRoot $Artifact.RelativePath
    $DestinationDir = Split-Path -Parent $DestinationPath
    $TempPath = "$DestinationPath.download"

    New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null

    if (Test-Path -LiteralPath $DestinationPath) {
        $ExistingHash = Get-ArtifactHash -Path $DestinationPath
        if ($ExistingHash -eq $Artifact.Sha256.ToLowerInvariant()) {
            Write-Host "[OK] $($Artifact.RelativePath)" -ForegroundColor Green
            return
        }

        Write-Host "[WARN] Re-downloading $($Artifact.RelativePath) because checksum did not match." -ForegroundColor Yellow
        Remove-Item -LiteralPath $DestinationPath -Force
    }

    if (Test-Path -LiteralPath $TempPath) {
        Remove-Item -LiteralPath $TempPath -Force
    }

    Write-Step "Downloading $($Artifact.RelativePath)"
    Invoke-WebRequest -Uri $Artifact.Url -OutFile $TempPath

    $DownloadedHash = Get-ArtifactHash -Path $TempPath
    if ($DownloadedHash -ne $Artifact.Sha256.ToLowerInvariant()) {
        Remove-Item -LiteralPath $TempPath -Force
        throw "Checksum mismatch for $($Artifact.RelativePath). Expected $($Artifact.Sha256), got $DownloadedHash."
    }

    Move-Item -LiteralPath $TempPath -Destination $DestinationPath -Force
    Write-Host "[READY] $($Artifact.RelativePath)" -ForegroundColor Green
}

New-Item -ItemType Directory -Path $WeightsRoot -Force | Out-Null

foreach ($Artifact in $Artifacts) {
    Ensure-Artifact -Artifact $Artifact
}

Write-Host ""
Write-Host "UVR5 reference-extraction weights are ready." -ForegroundColor Green
Write-Host "Location: $WeightsRoot"
