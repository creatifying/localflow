"""Persistent, local-only faster-whisper worker. JSON lines in and out."""
import argparse
import contextlib
import json
import os
from pathlib import Path
import sys


def emit(**message):
    print(json.dumps(message, ensure_ascii=False), flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", default="base")
    parser.add_argument("--cache", required=True)
    parser.add_argument("--threads", type=int, default=2)
    parser.add_argument("--allow-download", action="store_true")
    args = parser.parse_args()
    # Never mix third-party progress output with the JSON protocol.
    with contextlib.redirect_stdout(sys.stderr):
        from faster_whisper import WhisperModel
        model = WhisperModel(
            args.model, device="cpu", compute_type="int8",
            cpu_threads=max(1, min(args.threads, os.cpu_count() or 2)), num_workers=1,
            download_root=args.cache, local_files_only=not args.allow_download,
        )
    emit(type="ready")
    for line in sys.stdin:
        request = {}
        try:
            request = json.loads(line)
            audio = Path(request["path"])
            language = request.get("language") or None
            with contextlib.redirect_stdout(sys.stderr):
                segments, info = model.transcribe(
                    str(audio), language=language, beam_size=1,
                    vad_filter=True,
                    vad_parameters={"min_silence_duration_ms": 350},
                    condition_on_previous_text=False,
                )
                result = "".join(segment.text for segment in segments).strip()
            emit(type="result", id=request.get("id"), text=result)
        except Exception as error:
            emit(type="error", id=request.get("id"), message=str(error))


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        emit(type="fatal", message=str(error))
        sys.exit(1)
