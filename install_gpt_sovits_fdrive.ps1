param(
    [ValidateSet("CU126", "CU128", "CPU")]
    [string]$Device = "CU128",

    [ValidateSet("HF", "HF-Mirror", "ModelScope")]
    [string]$Source = "HF-Mirror",

    [switch]$DownloadUVR5
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$WorkspaceRoot = "F:\AI_Workspace"
$ProjectRoot = Join-Path $WorkspaceRoot "GPT-SoVITS"
$EnvPrefix = Join-Path $WorkspaceRoot "envs\gpt-sovits"
$CacheRoot = Join-Path $WorkspaceRoot "Cache"
$PythonExe = Join-Path $EnvPrefix "python.exe"
$LocalFfmpegBin = Join-Path $WorkspaceRoot "tools\ffmpeg\current\bin"

function Write-Step([string]$Message) {
    Write-Host "[STEP] $Message" -ForegroundColor Cyan
}

function Ensure-Dir([string]$Path) {
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
}

function Invoke-Checked {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$Arguments
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed: $FilePath $($Arguments -join ' ')"
    }
}

function Download-File([string]$Url, [string]$Destination) {
    Write-Step "Downloading $([System.IO.Path]::GetFileName($Destination))"
    Invoke-WebRequest -Uri $Url -OutFile $Destination
}

function Expand-ZipAndDelete([string]$ZipPath, [string]$Destination) {
    Expand-Archive -Path $ZipPath -DestinationPath $Destination -Force
    Remove-Item $ZipPath -Force
}

foreach ($dir in @(
    $WorkspaceRoot,
    $ProjectRoot,
    $EnvPrefix,
    $CacheRoot,
    (Join-Path $WorkspaceRoot "tools"),
    (Join-Path $CacheRoot "conda-pkgs"),
    (Join-Path $CacheRoot "pip"),
    (Join-Path $CacheRoot "huggingface"),
    (Join-Path $CacheRoot "modelscope"),
    (Join-Path $CacheRoot "tmp"),
    (Join-Path $WorkspaceRoot "voices"),
    (Join-Path $WorkspaceRoot "outputs")
)) {
    Ensure-Dir $dir
}

if (-not (Test-Path $PythonExe)) {
    throw "Environment Python not found: $PythonExe"
}

$env:CONDA_PKGS_DIRS = Join-Path $CacheRoot "conda-pkgs"
$env:PIP_CACHE_DIR = Join-Path $CacheRoot "pip"
$env:HF_HOME = Join-Path $CacheRoot "huggingface"
$env:MODELSCOPE_CACHE = Join-Path $CacheRoot "modelscope"
$env:TMP = Join-Path $CacheRoot "tmp"
$env:TEMP = Join-Path $CacheRoot "tmp"
$env:Path = "$LocalFfmpegBin;$EnvPrefix;$EnvPrefix\Scripts;$EnvPrefix\Library\bin;$EnvPrefix\Library\usr\bin;$EnvPrefix\Library\mingw-w64\bin;$env:Path"

switch ($Source) {
    "HF" {
        $PretrainedUrl = "https://huggingface.co/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/pretrained_models.zip"
        $G2PWUrl = "https://huggingface.co/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/G2PWModel.zip"
        $UVR5Url = "https://huggingface.co/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/uvr5_weights.zip"
        $NLTKUrl = "https://huggingface.co/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/nltk_data.zip"
        $OpenJTalkUrl = "https://huggingface.co/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/open_jtalk_dic_utf_8-1.11.tar.gz"
    }
    "HF-Mirror" {
        $PretrainedUrl = "https://hf-mirror.com/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/pretrained_models.zip"
        $G2PWUrl = "https://hf-mirror.com/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/G2PWModel.zip"
        $UVR5Url = "https://hf-mirror.com/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/uvr5_weights.zip"
        $NLTKUrl = "https://hf-mirror.com/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/nltk_data.zip"
        $OpenJTalkUrl = "https://hf-mirror.com/XXXXRT/GPT-SoVITS-Pretrained/resolve/main/open_jtalk_dic_utf_8-1.11.tar.gz"
    }
    "ModelScope" {
        $PretrainedUrl = "https://www.modelscope.cn/models/XXXXRT/GPT-SoVITS-Pretrained/resolve/master/pretrained_models.zip"
        $G2PWUrl = "https://www.modelscope.cn/models/XXXXRT/GPT-SoVITS-Pretrained/resolve/master/G2PWModel.zip"
        $UVR5Url = "https://www.modelscope.cn/models/XXXXRT/GPT-SoVITS-Pretrained/resolve/master/uvr5_weights.zip"
        $NLTKUrl = "https://www.modelscope.cn/models/XXXXRT/GPT-SoVITS-Pretrained/resolve/master/nltk_data.zip"
        $OpenJTalkUrl = "https://www.modelscope.cn/models/XXXXRT/GPT-SoVITS-Pretrained/resolve/master/open_jtalk_dic_utf_8-1.11.tar.gz"
    }
}

Set-Location $ProjectRoot

if (-not (Test-Path (Join-Path $LocalFfmpegBin "ffmpeg.exe"))) {
    Write-Step "Installing local FFmpeg into F drive"
    & (Join-Path $WorkspaceRoot "install_local_ffmpeg.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "Local FFmpeg installation failed."
    }
}
Write-Step "Using local FFmpeg from $LocalFfmpegBin"

Write-Step "Installing CMake into the F drive environment"
Invoke-Checked $PythonExe "-m" "pip" "install" "cmake"

switch ($Device) {
    "CU128" { $TorchIndexUrl = "https://download.pytorch.org/whl/cu128" }
    "CU126" { $TorchIndexUrl = "https://download.pytorch.org/whl/cu126" }
    "CPU" { $TorchIndexUrl = "https://download.pytorch.org/whl/cpu" }
}

Write-Step "Installing PyTorch"
Invoke-Checked $PythonExe "-m" "pip" "install" "torch" "torchaudio" "--index-url" $TorchIndexUrl

Write-Step "Installing Python dependencies"
Invoke-Checked $PythonExe "-m" "pip" "install" "-r" "extra-req.txt" "--no-deps"

$FilteredRequirements = Join-Path $ProjectRoot "requirements.windows.txt"
$RequirementsSource = "requirements.txt"

Write-Step "Installing Windows pyopenjtalk prebuilt package"
Invoke-Checked $PythonExe "-m" "pip" "install" "numpy<2.0" "six" "pyopenjtalk-prebuilt==0.3.0" "--no-deps"
Write-Step "Installing OpenCC Python compatibility package"
Invoke-Checked $PythonExe "-m" "pip" "install" "opencc-python-reimplemented"

Get-Content "requirements.txt" | Where-Object { $_ -notmatch '^\s*(pyopenjtalk|jieba_fast|opencc)\b' } | Set-Content $FilteredRequirements -Encoding utf8
$RequirementsSource = $FilteredRequirements

Invoke-Checked $PythonExe "-m" "pip" "install" "-r" $RequirementsSource

if (-not (Test-Path (Join-Path $ProjectRoot "GPT_SoVITS\pretrained_models\sv"))) {
    $ZipPath = Join-Path $ProjectRoot "pretrained_models.zip"
    Download-File $PretrainedUrl $ZipPath
    Write-Step "Expanding pretrained models"
    Expand-ZipAndDelete $ZipPath (Join-Path $ProjectRoot "GPT_SoVITS")
}

if (-not (Test-Path (Join-Path $ProjectRoot "GPT_SoVITS\text\G2PWModel"))) {
    $ZipPath = Join-Path $ProjectRoot "G2PWModel.zip"
    Download-File $G2PWUrl $ZipPath
    Write-Step "Expanding G2PWModel"
    Expand-ZipAndDelete $ZipPath (Join-Path $ProjectRoot "GPT_SoVITS\text")
}

if ($DownloadUVR5 -and -not (Test-Path (Join-Path $ProjectRoot "tools\uvr5\uvr5_weights"))) {
    $ZipPath = Join-Path $ProjectRoot "uvr5_weights.zip"
    Download-File $UVR5Url $ZipPath
    Write-Step "Expanding UVR5 weights"
    Expand-ZipAndDelete $ZipPath (Join-Path $ProjectRoot "tools\uvr5")
}

if (-not (Test-Path (Join-Path $EnvPrefix "nltk_data"))) {
    $ZipPath = Join-Path $ProjectRoot "nltk_data.zip"
    Download-File $NLTKUrl $ZipPath
    Write-Step "Expanding NLTK data into the environment"
    Expand-ZipAndDelete $ZipPath $EnvPrefix
}

$OpenJTalkArchive = Join-Path $ProjectRoot "open_jtalk_dic_utf_8-1.11.tar.gz"
if (-not (Test-Path (Join-Path $EnvPrefix "Lib\site-packages\pyopenjtalk\open_jtalk_dic_utf_8-1.11"))) {
    Download-File $OpenJTalkUrl $OpenJTalkArchive
    $PyOpenJTalkDir = (Invoke-Expression "& `"$PythonExe`" -c `"import os, pyopenjtalk; print(os.path.dirname(pyopenjtalk.__file__))`"").Trim()
    Write-Step "Extracting Open JTalk dictionary"
    tar -xzf $OpenJTalkArchive -C $PyOpenJTalkDir
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed: tar -xzf $OpenJTalkArchive -C $PyOpenJTalkDir"
    }
    Remove-Item $OpenJTalkArchive -Force
}

Write-Host ""
Write-Host "Installation finished." -ForegroundColor Green
Write-Host "Project: $ProjectRoot"
Write-Host "Environment: $EnvPrefix"
