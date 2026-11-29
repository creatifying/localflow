# Build LocalFlow

## Requirements

- A Mac running macOS 13 or later.
- Xcode Command Line Tools with Swift and the macOS SDK.
- Python 3 for the bundle check and packaging scripts.
- Internet for the separate faster-whisper runtime/model setup and backend integration test.

If you haven't installed Apple's command-line tools, start their installer with:

```sh
xcode-select --install
```

The GitHub jobs build and test on macOS 15 for Apple Silicon and Intel. A compilation target of macOS 13 does not mean every older Mac has been tested interactively.

## Build the app

```sh
git clone https://github.com/creatifying/localflow.git
cd localflow
./build.sh
```

The result is `LocalFlow.app`. The default build is for your current architecture and uses an ad-hoc signature with hardened runtime and the audio-input entitlement.

Before its first normal launch, copy the app into `/Applications`. Avoid keeping several running copies under the same bundle ID. Grant the native app's permissions, quit, and reopen once after granting them.

The Mac UI can build without installing the Python transcription dependencies. Its **Set up local model** button creates a separate Python 3.12 environment under:

```text
~/Library/Application Support/LocalFlow/
```

System Python is not replaced.

## Check the native build

From the repository root:

```sh
python3 Tests/test_bundle.py
LocalFlow.app/Contents/MacOS/LocalFlow --self-test
```

The bundle check verifies the code signature, hardened runtime, microphone entitlement, and usage description. The self-test checks hotkey state handling, asynchronous callbacks, cancellation, private directory modes, and stale recording cleanup. It does not simulate a real user speaking or grant macOS permissions.

## Run the actual backend test

The backend integration test needs a Base model in LocalFlow's normal model cache. The app's one-time setup already prepares the runtime; after that, generate a synthetic speech fixture and run:

```sh
mkdir -p .test-fixtures
say -r 165 -o .test-fixtures/speech.aiff \
  'The quick brown fox jumps over the lazy dog. This is a local voice typing test.'
"$HOME/Library/Application Support/LocalFlow/venv/bin/python" \
  Tests/test_backend.py .test-fixtures/speech.aiff
```

Choose **Base** and let it finish downloading in the app first if your cache only has another model. The test checks speech recognition, silence, an invalid-file response, and recovery for the next request.

For an isolated developer environment instead of the app runtime:

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install -r Backend/requirements.txt
.venv/bin/python - <<'PY'
from pathlib import Path
from faster_whisper import WhisperModel
cache = Path.home() / 'Library/Application Support/LocalFlow/models'
WhisperModel('base', device='cpu', compute_type='int8', cpu_threads=2,
             download_root=str(cache))
PY
.venv/bin/python Tests/test_backend.py .test-fixtures/speech.aiff
```

This explicit preparation step downloads the model. The worker itself defaults to cached models and offline mode.

## Source map

| File | Responsibility |
| --- | --- |
| `Source/main.swift` | App startup, single-instance guard, signal handling, self-test. |
| `Source/App.swift` | Menu bar, settings, microphone lifecycle, focus/paste handling, login registration, idle policy. |
| `Source/HotKey.swift` | Global event tap and hold/release state. |
| `Source/Overlay.swift` | Translucent listening overlay and metered red waveform. |
| `Source/Backend.swift` | Python process lifecycle and JSON-line communication. |
| `Source/Privacy.swift` | Private recording storage and protected-input checks. |
| `Backend/worker.py` | Persistent faster-whisper transcription worker. |
| `Backend/setup.sh` | Isolated runtime installation and verified uv bootstrap. |

## Architecture and signing options

```sh
BUILD_ARCH=arm64 ./build.sh
BUILD_ARCH=x86_64 ./build.sh
```

A native build on the matching architecture is preferred for release testing. Cross-compiling an Intel binary on Apple Silicon doesn't replace an Intel runtime test.

To sign with a real identity already in your keychain:

```sh
SIGNING_IDENTITY='Developer ID Application: Your Name (TEAMID)' ./build.sh
```

No certificate, password, signing key, or notarization profile is included in this repository. See [Releasing](Releasing.md) for the notarization path.

## Before opening a pull request

Keep the change focused. Run the checks affected by it and say what you actually tested. For microphone, shortcut, focus, or clipboard changes, test a real field in another Mac app as well as LocalFlow's own test box. Never commit recordings, personal transcripts, model weights, Python environments, or signing material.
