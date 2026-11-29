# Getting started

LocalFlow is a menu-bar dictation app for macOS. You hold a key while speaking and release it to transcribe and paste into the app you were using.

## 1. Choose your build

Open [Releases](https://github.com/creatifying/localflow/releases). Use the `arm64` ZIP for an Apple Silicon Mac or `x86_64` for Intel. You can check your chip in **Apple menu → About This Mac**.

These are development builds with ad-hoc signatures, not Apple-notarized installers. If macOS blocks a downloaded development build, use the [source build](Building.md) while signed releases are being prepared; you don't need to disable Gatekeeper system-wide.

To check a downloaded archive, put its `.sha256` file in the same directory and run:

```sh
shasum -a 256 -c LocalFlow-v1.2.2-arm64-development.zip.sha256
```

Use the Intel filename instead if that's what you downloaded.

## 2. Install and prepare the model

Copy **LocalFlow.app** to **/Applications** and open it. Keep one installed copy so macOS permission prompts refer to the app you actually use.

Click **Set up local model** if it appears. The app prepares its own Python 3.12 environment and installs the pinned faster-whisper/PyAV versions. It then downloads the selected model. First setup needs internet; ordinary cached-model startup and dictation run offline.

The default model is **Base**. You can choose Tiny or Small later. Selecting an uncached model needs another download.

## 3. Allow the Mac permissions

| Permission | Why LocalFlow needs it |
| --- | --- |
| Microphone | Record while you hold the dictation key. |
| Accessibility | Check focus and deliver paste/keyboard events to your chosen app. |
| Input Monitoring | Listen for the global hold key when Accessibility alone doesn't authorize the listener. |

Use the **Allow** buttons in LocalFlow. In System Settings, enable the entry for **/Applications/LocalFlow.app**. Do not grant microphone access to the Python worker; recording belongs to the native app.

**Quit and reopen LocalFlow once after granting access.** Keyboard-event posting permission can stay cached as denied until the process restarts, even if the other checks are green.

Ad-hoc builds can need approval again after an update. If a switch already looks enabled but the app still says denied, remove the old LocalFlow entry where the panel allows it, add the installed app again, enable it, then quit/reopen.

## 4. Dictate where you normally type

1. Close the settings window. LocalFlow stays in the menu bar.
2. Click a normal destination text field and make sure the cursor is blinking.
3. Hold **Left Control** and speak while it's down.
4. Release the key. The overlay switches to transcription, then the words are pasted.

Try a short sentence first. You can also use the test field in LocalFlow's settings, but it isn't required for everyday use.

Escape cancels an active recording. Very short taps are ignored. The recording limit is two minutes.

## Make it yours

- **Hold key:** choose another supported key if Left Control conflicts with a shortcut.
- **Language:** pick English, Hindi, or another listed language if automatic detection struggles with short phrases.
- **Model:** Tiny favors speed; Base is the default; Small can improve accuracy at higher CPU cost.
- **Press Return after pasting:** enable only if you want the destination to submit after insertion. It is off by default.
- **Open at login:** keeps the menu-bar app available after signing in. Closing settings does not quit it; Quit does.

If it records but doesn't insert, start with the [troubleshooting guide](Troubleshooting.md). If you switch to another app while it is transcribing, use **Copy Last Transcript** rather than expecting an automatic paste into the new app.
