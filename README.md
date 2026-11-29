<div align="center">

<h1>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Assets/readme-icons/logo-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="Assets/readme-icons/logo-light.svg">
  <img src="Assets/readme-icons/logo-light.svg" alt="LocalFlow — red voice waveform and wordmark" width="320">
</picture>
</h1>

**Hold a key. Speak naturally. Release to type.**

Voice typing on your Mac, powered by faster-whisper.

[macOS 13+](https://www.apple.com/macos/)
[Swift](Source/)
[Python 3.12](Backend/)
[Build and check](https://github.com/creatifying/localflow/actions/workflows/ci.yml)
[MIT License](LICENSE)

<a href="https://localflow-352.pages.dev/"><img src="Assets/readme-icons/globe.svg" width="18" height="18" alt=""> Website &amp; demo</a> ·
<a href="#getting-started"><img src="Assets/readme-icons/startup.svg" width="18" height="18" alt=""> Get started</a> ·
<a href="#build-from-source"><img src="Assets/readme-icons/keyboard.svg" width="18" height="18" alt=""> View source</a> ·
<a href="https://github.com/creatifying/localflow/releases"><img src="Assets/readme-icons/download.svg" width="18" height="18" alt=""> Releases</a>

[How it works](#how-it-works) · [Features](#features) · [Guides](#documentation) · [Privacy](#privacy-by-design) · [Support](#connect--support)

</div>

---

## What is LocalFlow?

LocalFlow is a lightweight macOS menu bar app that turns your voice into text without sending recordings to a cloud transcription service. Focus a text field, hold your dictation key, speak, and release it to insert your words.

It's for the fields you already type into: notes, documents, messages, and coding chats. Click the destination, hold the key while you speak, then let go. LocalFlow's window can stay closed.

Made by **[Umang Chourasia](https://umang.web.id)** · **[@creatifying](https://github.com/creatifying)**.

No account. No subscription. No API key. Once the speech model is downloaded, dictation works offline.

> [!IMPORTANT]
> **Development preview — v1.2.2.** Source builds are available. The public downloads are development prerelease binaries: ad-hoc signed and not Apple-notarized. Developer ID signing, notarization and clean-Mac installation testing are still needed for recommended public binary distribution.

## Downloads

| Your Mac | App | Checksum |
| :--- | :--- | :--- |
| Apple Silicon — M1 or newer | [arm64 preview ZIP](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-arm64-development.zip) | [SHA-256](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-arm64-development.zip.sha256) |
| Intel | [x86_64 preview ZIP](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-x86_64-development.zip) | [SHA-256](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-x86_64-development.zip.sha256) |

[Release notes](https://github.com/creatifying/localflow/releases/tag/v1.2.2) · [Build from source](Docs/Building.md)

## <img src="Assets/readme-icons/microphone.svg" width="20" height="20" alt=""> How it works

| 01 · Hold | 02 · Speak | 03 · Release |
| :--- | :--- | :--- |
| Focus a text field and hold **Left Control** (default). | Speak while the compact waveform overlay shows that LocalFlow is listening. | LocalFlow transcribes on your Mac and pastes the result into the originating app. |

Press **Esc** to cancel a recording. Each recording is limited to two minutes. If you switch apps before insertion, LocalFlow keeps the last transcript available to copy rather than pasting into another app.

## <img src="Assets/readme-icons/bolt.svg" width="20" height="20" alt=""> Features

<table>
<tr>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/microphone.svg" width="18" height="18" alt=""> Push-to-talk dictation</strong><p>Record only while holding your chosen key; transcribe when you release it.</p></td>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/lock.svg" width="18" height="18" alt=""> On-device speech recognition</strong><p>Local faster-whisper inference with cached models and no cloud transcription.</p></td>
</tr>
<tr>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/keyboard.svg" width="18" height="18" alt=""> Native text insertion</strong><p>Standard targeted Cmd+V paste for native, browser and Electron text fields.</p></td>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/globe.svg" width="18" height="18" alt=""> Multilingual models</strong><p>Tiny, Base and Small models, with optional language selection.</p></td>
</tr>
<tr>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/window.svg" width="18" height="18" alt=""> Minimal macOS interface</strong><p>Menu bar controls, Settings, and a compact translucent listening overlay with a red, voice-responsive waveform.</p></td>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/bolt.svg" width="18" height="18" alt=""> Power-aware operation</strong><p>CPU int8 inference, idle model unloading, and reduced resource use in Low Power Mode.</p></td>
</tr>
<tr>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/startup.svg" width="18" height="18" alt=""> Launch at login</strong><p>Optional automatic startup using native macOS login-item support.</p></td>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/clipboard.svg" width="18" height="18" alt=""> Clipboard care</strong><p>Restore the previous clipboard where possible, with a manual transcript-copy fallback.</p></td>
</tr>
<tr>
<td width="50%" valign="top"><strong><img src="Assets/readme-icons/shield.svg" width="18" height="18" alt=""> Privacy controls</strong><p>Temporary recordings, expiring transcripts, and protection for detected secure text fields.</p></td>
<td width="50%" valign="top"><strong><a href="#customize-your-workflow">Explore settings</a></strong><p>Choose your hotkey and speech model to suit your workflow.</p></td>
</tr>
</table>

## <img src="Assets/readme-icons/startup.svg" width="20" height="20" alt=""> Getting started

<details>
<summary><strong>Check system requirements</strong></summary>

### Requirements

- macOS 13 (Ventura) or later.
- Apple Silicon or Intel Mac. Builds and transcription tests pass on both architectures in macOS 15 CI; clean-Mac interactive installation still needs validation.
- Internet connection for initial runtime/model setup and additional model downloads.
- Microphone and Accessibility permissions. Input Monitoring may also be required if the keyboard listener cannot start.

</details>

### 1. Obtain the app

Choose the matching [development download](#downloads), or [build from source](Docs/Building.md). These preview ZIPs are not notarized installers. If macOS blocks a development download, building locally is an option while signed releases are being prepared.

Copy the resulting `LocalFlow.app` to `/Applications` and open it.

### 2. Complete first-time setup

1. Open LocalFlow Settings from the menu bar.
2. Select **Set up local model**. The app prepares a private Python 3.12 environment using Astral uv, installs the inference dependencies and downloads the selected model.
3. Grant **Microphone** and **Accessibility** access in System Settings → Privacy & Security. Grant Input Monitoring only if needed.
4. **Quit and reopen LocalFlow after granting access.** macOS can retain a cached keyboard-event posting denial until the process restarts.
5. Wait until LocalFlow displays **Ready**. You can test in Settings, then close its window and click the field in your usual app.

The system Python installation is not modified. Once setup finishes, cached models can run without an internet connection.

### 3. Start speaking

Click a text field, hold **Left Control**, speak, and release the key. LocalFlow pastes the transcription after processing. You can change the hold key or enable **Press Return after pasting** in Settings.

## Customize your workflow

Choose the speed, recognition quality and hold key that work best for you. Base and Left Control are the defaults.

<details>
<summary><strong>Compare speech models and keyboard shortcuts</strong></summary>

### Speech models

| Model | Best for |
| :--- | :--- |
| Tiny | Speed and lower resource usage. |
| **Base (default)** | A balance between speed and recognition quality. |
| Small | Higher recognition accuracy, with greater compute and memory requirements. |

All three models are multilingual. Explicit language selection can help with short phrases. Switching to an uncached model requires a download.

### Keyboard shortcuts

| Action | Key |
| :--- | :--- |
| Start / finish dictation | Hold / release Left Control |
| Cancel recording | Esc |
| Alternative hold keys | Right Control, Left/Right Option, Right Command, F6, F8 or F9 |

Function keys may require Fn or changes to macOS function-key settings. Choose a key that doesn't conflict with your existing shortcuts.

</details>

## <img src="Assets/readme-icons/shield.svg" width="20" height="20" alt=""> Privacy by design

LocalFlow is designed around keeping voice data on your own Mac. Speech recognition runs locally, temporary recordings are removed, and there is no account or cloud transcription service.

<details>
<summary><strong>Read the full privacy and data-handling details</strong></summary>

- **Local processing:** The native app communicates with an isolated Python worker over private stdin/stdout pipes, not a network server. Normal dictation uses cached models in offline mode.
- **Network access:** Initial setup, model changes and explicit model download/repair may require internet access. The app has no account, telemetry or automatic update checker.
- **Recording lifecycle:** Temporary audio files are stored in an owner-only app directory and removed after transcription, cancellation, lock/sleep or normal quit. Stale recordings are cleaned up on the next launch after a crash.
- **Transcript lifecycle:** The last transcript and test field are held in memory and cleared after about five minutes, on lock/sleep or quit, or immediately via Clear. Ordinary keystrokes and transcripts are not intentionally logged.
- **Safe insertion:** LocalFlow pauses for detected password fields and Secure Keyboard Entry. If the destination app changes, it offers the transcript for manual copying instead.
- **Clipboard:** The previous clipboard is restored after about two seconds unless it has changed. Temporary clipboard items are marked transient/concealed, but third-party clipboard managers may ignore these hints.

These are implementation safeguards, not a claim of an independent security audit. See the [detailed privacy guide](Docs/Privacy.md). A destination such as a chat service can still send or sync inserted text, and clipboard-history apps can retain it.

</details>

## Documentation

| Guide | What you'll find |
| :--- | :--- |
| [Getting started](Docs/Getting-started.md) | Downloads, first setup, permissions, and using your normal text fields. |
| [Building](Docs/Building.md) | Requirements, source layout, native checks, and an actual speech test. |
| [How it works](Docs/How-it-works.md) | Microphone, local worker, hotkey, overlay, and paste lifecycle. |
| [Privacy](Docs/Privacy.md) | Network use, temporary audio, transcripts, clipboard, and diagnostics. |
| [Troubleshooting](Docs/Troubleshooting.md) | Missing keys, permission caches, wrong words, and paste problems. |
| [Releasing](Docs/Releasing.md) | Packaging, checksums, GitHub drafts, Developer ID, and notarization. |
| [Branding and artwork](Docs/Branding.md) | Generated project images, your creator credit, and artwork prompts. |

## Designed to stay out of the way

LocalFlow does not record continuously or prevent your Mac from sleeping. The model stays warm for repeat dictation and unloads after approximately ten minutes of inactivity or when the Mac locks/sleeps. It reloads when you next dictate.

The engine uses two CPU inference threads by default and one in Low Power Mode. The overlay respects Reduce Motion and lowers its animation rate in Low Power Mode. Open at login can be disabled from Settings; quitting the app stops it deliberately.

## Under the hood

Native Swift interface. Isolated Python worker. Local faster-whisper inference over private pipes.

<details>
<summary><strong>Explore the architecture and technology stack</strong></summary>

```mermaid
flowchart TD
    A["Hold key · native Swift app"] --> B["Capture microphone audio"]
    B --> C["Release key · private temporary recording"]
    C --> D["Python worker · faster-whisper"]
    D --> E["CPU int8 inference · cached model"]
    E --> F["Return transcript over private pipes"]
    F --> G{"Original app still focused?"}
    G -->|Yes| H["Targeted paste, subject to safety checks"]
    G -->|No| I["Keep transcript for manual copy"]
```

| Layer | Technology |
| :--- | :--- |
| Native interface | Swift, AppKit, SwiftUI |
| Audio capture | AVFoundation |
| Global hotkeys and text insertion | ApplicationServices, Carbon |
| Speech recognition | faster-whisper, CTranslate2, Whisper models |
| Local runtime | Python 3.12, Astral uv, PyAV |
| Login management | SMAppService |
| Build and release | Shell scripts, GitHub Actions, codesign |

</details>

## <img src="Assets/readme-icons/keyboard.svg" width="20" height="20" alt=""> Build from source

Install Xcode Command Line Tools on a Mac if you haven't already:

```bash
xcode-select --install
```

Clone and build:

```bash
git clone https://github.com/creatifying/localflow.git
cd localflow
./build.sh
```

The build produces `LocalFlow.app` in the repository root. Move it to Applications (quit any running copy first), then launch it:

```bash
open /Applications/LocalFlow.app
```

The default build targets the host architecture and uses ad-hoc signing. For architecture-specific packaging, set `BUILD_ARCH=arm64` or `BUILD_ARCH=x86_64`.

<details>
<summary><strong>Developer checks and release packaging</strong></summary>

### Run checks

```bash
LocalFlow.app/Contents/MacOS/LocalFlow --self-test
python3 Tests/test_bundle.py
```

After completing the local engine setup, run the transcription tests with a speech audio fixture:

```bash
"$HOME/Library/Application Support/LocalFlow/venv/bin/python" \
  Tests/test_backend.py /path/to/test-speech.aiff
```

[GitHub Actions](https://github.com/creatifying/localflow/actions/workflows/ci.yml) builds both architectures and checks app bundles and transcription. Manual microphone, keyboard and Accessibility testing on real macOS hardware remains important.

### Package a development release

```bash
./scripts/release.sh
```

This generates an architecture-labelled ZIP and SHA-256 checksum in `dist/`. See [release engineering notes](Docs/Releasing.md) for Developer ID signing and notarization.

</details>

## Project structure

<details>
<summary><strong>Browse the repository structure</strong></summary>

```text
localflow/
├── Source/              # Native Swift app, hotkeys, UI and privacy
├── Backend/             # Local speech worker and runtime setup
├── Assets/              # App icon and icon generator
├── Tests/               # Bundle and transcription tests
├── Docs/                # Setup, build, privacy, troubleshooting and artwork
├── LICENSES/            # Third-party license texts
├── scripts/             # Release packaging
├── .github/workflows/   # CI and draft releases
├── build.sh             # Native app build
├── VERSION
└── README.md            # Start here
```

</details>

## Troubleshooting

Select a question to expand the answer.

<details>
<summary><strong>Does LocalFlow need an internet connection?</strong></summary>

Only for initial runtime setup, downloading a new model or repairing the model cache. Dictation uses cached models offline.

</details>

<details>
<summary><strong>Do I need an account or a paid API?</strong></summary>

No. LocalFlow uses local faster-whisper inference without a cloud transcription service, account or API key.

</details>

<details>
<summary><strong>The hold key does not work</strong></summary>

Check Accessibility in System Settings → Privacy & Security. If the listener still cannot start, check Input Monitoring. Secure Keyboard Entry and conflicting keyboard shortcuts can prevent global hotkeys.

After rebuilding, macOS may require you to remove the old LocalFlow permission entry, add the app in Applications again, and quit/reopen it. Do not grant permissions to the Python worker.

</details>

<details>
<summary><strong>Transcription works, but text is not pasted</strong></summary>

Close the LocalFlow settings window, click an editable destination field, and avoid changing applications during transcription. If the status says **Typing permission needed**, quit and reopen after granting Accessibility. Some apps restrict synthetic events or Accessibility. Use **Last Transcript → Copy** as a fallback. Within the originating app, the focused control receives the paste.

</details>

<details>
<summary><strong>The local model does not load</strong></summary>

Try **Reload engine** for cached models or **Download / repair model** with an internet connection. Check the engine log from Settings if the problem persists.

Local support files live at:

```text
~/Library/Application Support/LocalFlow/
```

The diagnostic files are `engine.log` and `status.json`. Review them for private information before sharing.

</details>

<details>
<summary><strong>How do I uninstall LocalFlow?</strong></summary>

Disable **Open at login**, quit LocalFlow, and remove the app from Applications. If you no longer need its downloaded models and settings files, delete the LocalFlow support directory above. Remove its Accessibility and Input Monitoring entries in System Settings.

</details>

## Project status

| Area | Status |
| :--- | :--- |
| Local Apple Silicon validation | Completed for documented checks |
| Automated app builds and transcription tests | Build, bundle, hotkey and transcription checks passed on Apple Silicon and Intel |
| Intel and clean-Mac manual installation | Further validation needed |
| Developer ID signing and notarization | Pending |
| Independent security audit | Not performed |

See [validation notes](Validation.txt) and [release notes](Docs/ReleaseNotes.md) for the recorded test scope and version history. CI success does not establish interactive permission behavior or production distribution readiness.

## Contributing

Bug reports, feedback and pull requests are welcome.

- Open an [issue](https://github.com/creatifying/localflow/issues) with your macOS version, architecture, reproduction steps and expected behavior.
- For code changes, include the relevant checks and a clear description of the change.
- Test actual microphone and hotkey behavior on macOS where applicable.
- Never attach private recordings, transcripts, credentials, clipboard contents or unreviewed logs to public issues.

## License & acknowledgements

LocalFlow's application code and original icon generator are licensed under the [MIT License](LICENSE). Copyright © 2026 Umang Chourasia. Developed with AI assistance.

Built with [faster-whisper](https://github.com/SYSTRAN/faster-whisper), [CTranslate2](https://github.com/OpenNMT/CTranslate2), [Whisper](https://github.com/openai/whisper) and [uv](https://github.com/astral-sh/uv). Dependencies and model weights retain their respective licenses; see [third-party notices](THIRD_PARTY_NOTICES.txt) and [license texts](LICENSES/).

LocalFlow is independent of Wispr Flow and is not an official Apple, OpenAI or SYSTRAN product.

---

<div align="center">

**Your voice. Your Mac. Your words.**

Built by **[Umang Chourasia](https://umang.web.id)** · **[@creatifying](https://github.com/creatifying)**

## Connect & support

If LocalFlow saves you some typing, you can help keep it growing. Support development, share an idea, or tell someone who might find it useful.

<a href="https://github.com/sponsors/creatifying"><img src="Assets/readme-icons/support-sponsors.svg" alt="Support Umang on GitHub Sponsors" height="36"></a>
<a href="https://buymeacoffee.com/creatifying"><img src="Assets/readme-icons/support-coffee.svg" alt="Buy Umang a Coffee" height="36"></a>
<a href="https://umang.web.id"><img src="Assets/readme-icons/support-portfolio.svg" alt="Explore Umang's portfolio" height="36"></a>

**[Star LocalFlow](https://github.com/creatifying/localflow)** · **[Report a bug](https://github.com/creatifying/localflow/issues)** · **[Website & demo](https://localflow-352.pages.dev/)**

Thanks for helping me keep building and sharing these tools.

</div>
