"""Real worker integration test; provide a known speech recording as the argument.

Usage: <runtime-python> Tests/test_backend.py /path/to/speech.aiff
The sample should say: The quick brown fox jumps over the lazy dog.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import wave

root = Path(__file__).resolve().parents[1]
support = Path.home() / "Library/Application Support/LocalFlow"
worker = subprocess.Popen(
    [sys.executable, "-I", "-u", str(root / "Backend/worker.py"),
     "--model", "base", "--cache", str(support / "models")],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
    env={**os.environ, "HF_HUB_DISABLE_TELEMETRY": "1"},
)


def receive():
    line = worker.stdout.readline()
    assert line, f"Worker exited: {worker.poll()}"
    result = json.loads(line)
    print(result, flush=True)
    return result


def request(path, id):
    worker.stdin.write(json.dumps({"path": str(path), "id": id, "language": "en"}) + "\n")
    worker.stdin.flush()
    return receive()


try:
    assert receive()["type"] == "ready"
    start = time.monotonic()
    speech = request(Path(sys.argv[1]).resolve(), "speech")
    assert speech["id"] == "speech"
    assert speech["type"] == "result", speech
    assert "quick brown fox" in speech["text"].lower(), speech
    print(f"Speech transcription: {time.monotonic() - start:.2f}s", flush=True)
    with tempfile.TemporaryDirectory() as directory:
        silence = Path(directory) / "silence.wav"
        with wave.open(str(silence), "wb") as audio:
            audio.setnchannels(1)
            audio.setsampwidth(2)
            audio.setframerate(16000)
            audio.writeframes(b"\0\0" * 16000)
        result = request(silence, "silence")
        assert result["type"] == "result" and result["text"] == "", result
        result = request(Path(directory) / "missing.wav", "missing")
        assert result["type"] == "error" and result["id"] == "missing", result
        result = request(silence, "recovery")
        assert result["type"] == "result", result
    print("PASS: speech, silence, error response, worker recovery", flush=True)
finally:
    worker.stdin.close()
    try:
        worker.wait(timeout=10)
    except subprocess.TimeoutExpired:
        worker.terminate()
        worker.wait(timeout=10)
