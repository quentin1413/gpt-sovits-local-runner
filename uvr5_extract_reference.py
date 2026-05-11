import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Optional

import torch


WORKSPACE_ROOT = Path(__file__).resolve().parent
PROJECT_ROOT = WORKSPACE_ROOT / "GPT-SoVITS"
UVR5_ROOT = PROJECT_ROOT / "tools" / "uvr5"
WEIGHTS_ROOT = UVR5_ROOT / "uvr5_weights"

sys.path.insert(0, str(PROJECT_ROOT))
sys.path.insert(0, str(UVR5_ROOT))

from bsroformer import Roformer_Loader
from mdxnet import MDXNetDereverb
from vr import AudioPre, AudioPreDeEcho


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Extract a voice-reference candidate from a video or audio file with UVR5."
    )
    parser.add_argument("--input-path", required=True, help="Source video or audio path.")
    parser.add_argument(
        "--output-root",
        default=str(WORKSPACE_ROOT / "outputs" / "reference_extraction"),
        help="Root folder for extracted assets.",
    )
    parser.add_argument(
        "--primary-model",
        default="HP5_only_main_vocal",
        help="Primary UVR5 model used to isolate the main vocal.",
    )
    parser.add_argument(
        "--cleanup-model",
        default="VR-DeEchoAggressive",
        help="Optional cleanup model used on the isolated vocal.",
    )
    parser.add_argument(
        "--format",
        default="wav",
        choices=["wav", "flac", "mp3", "m4a"],
        help="Output format for UVR5 passes.",
    )
    parser.add_argument(
        "--device",
        default=None,
        help="Torch device override, for example cuda or cpu.",
    )
    parser.add_argument(
        "--agg",
        type=int,
        default=10,
        help="Aggressiveness for VR models. Valid range is 0-20.",
    )
    parser.add_argument(
        "--skip-cleanup",
        action="store_true",
        help="Skip the second cleanup pass.",
    )
    parser.add_argument(
        "--half",
        action="store_true",
        help="Run supported torch models in half precision.",
    )
    return parser.parse_args()


def ensure_exists(path: Path, description: str) -> None:
    if not path.exists():
        raise FileNotFoundError(f"{description} not found: {path}")


def ensure_model_exists(model_name: str) -> None:
    if model_name == "onnx_dereverb_By_FoxJoy":
        ensure_exists(WEIGHTS_ROOT / "onnx_dereverb_By_FoxJoy" / "vocals.onnx", "ONNX dereverb model")
        return
    if "roformer" in model_name.lower():
        ensure_exists(WEIGHTS_ROOT / f"{model_name}.ckpt", "Roformer model")
        return
    ensure_exists(WEIGHTS_ROOT / f"{model_name}.pth", "UVR5 model")


def choose_device(requested_device: Optional[str]) -> str:
    if requested_device:
        return requested_device
    return "cuda" if torch.cuda.is_available() else "cpu"


def run_ffmpeg(source_path: Path, output_path: Path) -> None:
    ffmpeg_path = shutil.which("ffmpeg")
    if not ffmpeg_path:
        raise RuntimeError("ffmpeg was not found in PATH.")

    output_path.parent.mkdir(parents=True, exist_ok=True)
    command = [
        ffmpeg_path,
        "-y",
        "-i",
        str(source_path),
        "-vn",
        "-acodec",
        "pcm_s16le",
        "-ac",
        "2",
        "-ar",
        "44100",
        str(output_path),
    ]
    subprocess.run(command, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def create_processor(model_name: str, device: str, is_half: bool, agg: int):
    if model_name == "onnx_dereverb_By_FoxJoy":
        return MDXNetDereverb(15)

    if "roformer" in model_name.lower():
        return Roformer_Loader(
            model_path=str(WEIGHTS_ROOT / f"{model_name}.ckpt"),
            config_path=str(WEIGHTS_ROOT / f"{model_name}.yaml"),
            device=device,
            is_half=is_half,
        )

    model_class = AudioPreDeEcho if "DeEcho" in model_name else AudioPre
    return model_class(
        agg=int(agg),
        model_path=str(WEIGHTS_ROOT / f"{model_name}.pth"),
        device=device,
        is_half=is_half,
    )


def cleanup_processor(model_name: str, processor) -> None:
    try:
        if model_name == "onnx_dereverb_By_FoxJoy":
            del processor.pred.model
            del processor.pred.model_
        else:
            if hasattr(processor, "model"):
                del processor.model
            del processor
    except Exception:
        pass

    if torch.cuda.is_available():
        torch.cuda.empty_cache()


def list_files(path: Path) -> set[str]:
    if not path.exists():
        return set()
    return {item.name for item in path.iterdir() if item.is_file()}


def pick_newest_file(path: Path, before: set[str]) -> Path:
    candidates = []
    for item in path.iterdir():
        if item.is_file() and item.name not in before:
            candidates.append(item)

    if not candidates:
        for item in path.iterdir():
            if item.is_file():
                candidates.append(item)

    if not candidates:
        raise RuntimeError(f"No output file was produced in {path}")

    candidates.sort(key=lambda item: item.stat().st_mtime, reverse=True)
    return candidates[0]


def run_uvr_pass(
    model_name: str,
    input_path: Path,
    vocal_root: Path,
    other_root: Path,
    output_format: str,
    device: str,
    is_half: bool,
    agg: int,
) -> tuple[Path, Path]:
    ensure_model_exists(model_name)
    vocal_root.mkdir(parents=True, exist_ok=True)
    other_root.mkdir(parents=True, exist_ok=True)

    before_vocal = list_files(vocal_root)
    before_other = list_files(other_root)
    processor = create_processor(model_name, device, is_half, agg)

    try:
        processor._path_audio_(str(input_path), str(other_root), str(vocal_root), output_format, "HP3" in model_name)
    finally:
        cleanup_processor(model_name, processor)

    vocal_file = pick_newest_file(vocal_root, before_vocal)
    other_file = pick_newest_file(other_root, before_other)
    return vocal_file, other_file


def write_summary(path: Path, payload: dict) -> None:
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")


def main() -> int:
    args = parse_args()
    input_path = Path(args.input_path).expanduser().resolve()
    ensure_exists(input_path, "Input file")

    device = choose_device(args.device)
    run_name = input_path.stem
    run_root = Path(args.output_root).expanduser().resolve() / run_name
    source_audio_path = run_root / "00_source.wav"
    primary_vocal_root = run_root / "10_primary_vocal"
    primary_other_root = run_root / "10_primary_other"
    cleanup_vocal_root = run_root / "20_cleanup_vocal"
    cleanup_other_root = run_root / "20_cleanup_other"
    reference_candidate_path = run_root / f"reference_candidate.{args.format}"

    run_root.mkdir(parents=True, exist_ok=True)

    print(f"Input: {input_path}")
    print(f"Output root: {run_root}")
    print(f"Primary model: {args.primary_model}")
    if args.skip_cleanup:
        print("Cleanup model: skipped")
    else:
        print(f"Cleanup model: {args.cleanup_model}")
    print(f"Device: {device}")

    print("Step 1/3: extracting source audio with ffmpeg...")
    run_ffmpeg(input_path, source_audio_path)

    print("Step 2/3: isolating the main vocal...")
    primary_vocal_file, primary_other_file = run_uvr_pass(
        model_name=args.primary_model,
        input_path=source_audio_path,
        vocal_root=primary_vocal_root,
        other_root=primary_other_root,
        output_format=args.format,
        device=device,
        is_half=args.half,
        agg=args.agg,
    )

    final_vocal_file = primary_vocal_file
    cleanup_other_file = None

    if not args.skip_cleanup:
        print("Step 3/3: cleaning the isolated vocal...")
        final_vocal_file, cleanup_other_file = run_uvr_pass(
            model_name=args.cleanup_model,
            input_path=primary_vocal_file,
            vocal_root=cleanup_vocal_root,
            other_root=cleanup_other_root,
            output_format=args.format,
            device=device,
            is_half=args.half,
            agg=args.agg,
        )
    else:
        print("Step 3/3: cleanup pass skipped.")

    shutil.copy2(final_vocal_file, reference_candidate_path)

    summary = {
        "input_path": str(input_path),
        "source_audio_path": str(source_audio_path),
        "primary_model": args.primary_model,
        "primary_vocal_file": str(primary_vocal_file),
        "primary_other_file": str(primary_other_file),
        "cleanup_model": None if args.skip_cleanup else args.cleanup_model,
        "cleanup_other_file": None if cleanup_other_file is None else str(cleanup_other_file),
        "final_vocal_file": str(final_vocal_file),
        "reference_candidate_path": str(reference_candidate_path),
        "device": device,
        "format": args.format,
    }
    write_summary(run_root / "run_summary.json", summary)

    print("")
    print("Reference-extraction run completed.")
    print(f"Reference candidate: {reference_candidate_path}")
    print(f"Run summary: {run_root / 'run_summary.json'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
