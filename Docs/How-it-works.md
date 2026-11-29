# How LocalFlow works

The native Mac app owns the microphone, global hold key, overlay, and text insertion. A separate Python process runs faster-whisper. They communicate through private stdin/stdout pipes; there's no HTTP server listening on a port.

```mermaid
flowchart LR
    A[Hold the configured key] --> B[Native microphone recording]
    B --> C[Release the key]
    C --> D[Local faster-whisper worker]
    D --> E[Transcript]
    E --> F[Temporary clipboard + targeted Cmd+V]
    F --> G[Focused control in the original app]
```

## While you hold the key

The app remembers the foreground application's process and checks for protected input. It starts a mono 16 kHz recording in its private Recordings directory. The overlay is a non-activating panel, so it should not take keyboard focus away from the field you're using.

Its red waveform reads the recorder's audio meter while visible. Animation runs at up to 24 fps, drops to 12 fps in Low Power Mode, and becomes static with Reduce Motion. Hiding the overlay releases the timeline and stops meter polling.

Keyboard callbacks only queue work. Microphone preparation and UI/file work happen outside the event-tap callback so a slow device start doesn't cause macOS to disable the listener.

## After release

The native app stops the recorder and sends the private audio path to the already-running Python worker. faster-whisper uses CPU int8 inference, beam size 1, voice activity filtering, and no previous-text conditioning.

The returned text is pasted with normal keyboard events directed to the application where recording started. This matters for browser and Electron editors: directly setting an Accessibility text attribute may not notify their editor state the way a paste does.

The app waits for modifiers to be released. If the foreground application changed, it keeps the result for manual copying instead of delivering it elsewhere. Within the original application, the currently focused control receives the paste. Protected input is checked again before delivery.

The previous clipboard is restored after about two seconds if nothing else changed it. Temporary content is marked transient/concealed, although third-party clipboard managers can ignore those hints.

## Between recordings

The worker waits for the next request; it doesn't keep transcribing or recording. It stays warm for repeated use, then unloads after about ten minutes idle. Lock/sleep also cancels recording, clears recent text, and unloads the worker.

On the next hold, recording can begin while the cached model loads. Inference uses two CPU threads normally and one in macOS Low Power Mode. The app doesn't change system power settings or prevent sleep.

See [Privacy](Privacy.md) for storage details and [Building](Building.md) for the source layout and checks.
