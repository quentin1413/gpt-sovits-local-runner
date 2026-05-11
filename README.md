# GPT-SoVITS Local Runner

面向 Windows 本地机器的 GPT-SoVITS 部署与运维脚本仓库。

这个仓库不包含完整的 `GPT-SoVITS` 上游源码、Conda 环境、模型权重、缓存、样本音频或输出文件。它的职责是：

- 记录本地工作台的目录约定
- 保存安装 / 启动 / 停止 / 测试脚本
- 保存参考音频提取工具
- 提供项目交接文档，方便新会话或新同事快速接手

完整交接入口见 [docs/README.md](docs/README.md)。

## 仓库定位

当前仓库对应的是一个已经跑通的本地工作台，默认根路径假设为 `F:\AI_Workspace`。

运行时依赖这些外部内容：

- 上游项目源码：`F:\AI_Workspace\GPT-SoVITS`
- Python 环境：`F:\AI_Workspace\envs\gpt-sovits`
- 缓存目录：`F:\AI_Workspace\Cache`
- FFmpeg 工具：`F:\AI_Workspace\tools\ffmpeg`
- 本地音色目录：`F:\AI_Workspace\voices`
- 运行输出目录：`F:\AI_Workspace\outputs`

这意味着它目前是“本地工作台伴随仓库”，不是一个开箱即用的独立发行包。

## 最常见操作

- 安装依赖与模型：运行 `install_gpt_sovits_fdrive.ps1`
- 安装本地 FFmpeg：运行 `install_local_ffmpeg.ps1`
- 启动 API：运行 `start_gpt_sovits_api.cmd`
- 停止 API：运行 `stop_gpt_sovits_api.cmd`
- 测试 API：运行 `python tts_api_test.py`
- 提取参考音：运行 `extract_reference_voice.cmd`

## 上传 GitHub 的边界

适合上传：

- PowerShell / CMD / Python 脚本
- 说明文档
- 部署约定和目录结构

不适合上传：

- `envs/`
- `Cache/`
- `tools/`
- `outputs/`
- `voice1/`
- `voices/`
- 任意日志、权重、音频、视频、模型、缓存

## 建议的 GitHub 仓库说明

建议把这个仓库命名为 `gpt-sovits-local-runner` 或 `gpt-sovits-windows-runner`，描述写成：

`Windows local deployment and operations scripts for a GPT-SoVITS workstation.`
