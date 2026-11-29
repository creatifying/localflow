# Privacy and data handling

LocalFlow records speech and runs faster-whisper on the Mac. It doesn't send audio to a cloud transcription endpoint, require a transcription API key, or run a server listening on a network port.

That doesn't make the destination app local: if you dictate into a chat service or a synced document, that app can send or sync the inserted text according to its own behavior.

## Network activity

First setup downloads the Python runtime manager, Python, packages, and the selected model. Selecting an uncached model or using **Download / repair model** can also access the network. The uv installer script is version-pinned and checksum-verified.

Ordinary cached-model startup and dictation put Hugging Face Hub into offline mode. LocalFlow disables the relevant Hub telemetry environment settings in its worker. It doesn't contain an analytics client or an automatic update checker.

## Audio files

Recordings are written under:

```text
~/Library/Application Support/LocalFlow/Recordings/
```

The support and recording directories use owner-only mode `700`; audio, `engine.log`, and `status.json` use owner read/write mode `600`.

Audio is removed after transcription, cancellation, lock/sleep, or normal quit. If the app is killed abruptly or crashes before cleanup, its next launch removes stale `localflow-*.wav` files in that private directory. This is ordinary deletion, not a claim of forensic secure erasure or protection from other software running as the same user.

The recording limit is two minutes. Recording begins on the hold key and stops on release or cancellation; there is no idle microphone capture.

## Transcripts and the clipboard

Last Transcript and the app's test field stay in memory and are cleared after about five minutes, on lock/sleep, or on quit. **Clear** removes them immediately. Ordinary keystrokes and transcript content are not written to LocalFlow's diagnostic files.

Text insertion temporarily uses the system clipboard. LocalFlow preserves the previous clipboard and restores it after about two seconds if the clipboard has not changed. It marks the temporary item transient/concealed, but clipboard-history apps may ignore those hints and retain it. **Copy** deliberately leaves text on the clipboard.

LocalFlow pauses for detected protected fields and Secure Keyboard Entry. It doesn't paste after you switch to another foreground app during transcription. Within the original app, the currently focused control receives the normal paste event.

## Diagnostics and dependencies

`status.json` records operating state: permissions, model, selected key, whether the hold key was pressed/released, and the target application's bundle identifier. It has no idle heartbeat and is rewritten only when state changes.

The engine log is for model/runtime errors. Dependencies and macOS may have their own diagnostic behavior; do not upload logs publicly without checking them. The runtime and model cache are stored in the app-support directory, outside the source repository.

The native app uses an isolated Python worker through private pipes. Current release assets contain the app and license notices, not the downloaded Python environment or model cache.

For security concerns, use [private reporting](https://github.com/creatifying/localflow/security/advisories/new). See [third-party notices](../THIRD_PARTY_NOTICES.txt) for the upstream components.
