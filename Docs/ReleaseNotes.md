# LocalFlow v1.2.2

Hold a key, speak, and release to type. LocalFlow is a free, open-source menu-bar app that runs faster-whisper on your Mac and pastes the result into your focused text field.

**[Website & interactive demo](https://localflow-352.pages.dev/)** · [Source code](https://github.com/creatifying/localflow) · [Report an issue](https://github.com/creatifying/localflow/issues)

## Download for your Mac

Requires **macOS 13 or later**. Check **Apple menu → About This Mac** to find your chip or processor.

| Your Mac | Download | Checksum |
| --- | --- | --- |
| Apple Silicon — M1 or newer | [Apple Silicon ZIP](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-arm64-development.zip) | [SHA-256](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-arm64-development.zip.sha256) |
| Intel | [Intel ZIP](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-x86_64-development.zip) | [SHA-256](https://github.com/creatifying/localflow/releases/download/v1.2.2/LocalFlow-v1.2.2-x86_64-development.zip.sha256) |

These are **development preview builds** with ad-hoc signatures. They are not signed with an Apple Developer ID or notarized by Apple. LocalFlow is free to use; an Apple Developer membership is not required to use it.

## How to install

1. Download the ZIP that matches your Mac.
2. Double-click the ZIP in Finder to extract it.
3. Move **LocalFlow.app** from the extracted folder into **Applications**. Quit any older running copy first.
4. Open **LocalFlow** from Applications. It runs in the menu bar.

### If macOS blocks the first launch

For an unidentified-developer or cannot-verify warning, if you trust this download, open **System Settings → Privacy & Security**, find the LocalFlow message, and choose **Open Anyway**. Review the confirmation and authenticate on your Mac if requested. Keep the system's other security protections enabled. [Apple's explanation](https://support.apple.com/en-us/102445).

If macOS reports malware or a damaged app, do not override that warning. Check the archive checksum or use the [source build instructions](https://github.com/creatifying/localflow/blob/main/Docs/Building.md).

## First-time setup

1. Click LocalFlow's menu-bar icon and open **Settings**.
2. Click **Set up local model** if shown. Keep an internet connection while the private Python runtime, dependencies and selected speech model download. **Base** is the default model.
3. Grant **Microphone** and **Accessibility** access using the app's Allow buttons. In **System Settings → Privacy & Security**, enable **LocalFlow**. Enable **Input Monitoring** too if the hold key does not work.
4. **Quit and reopen LocalFlow after granting permissions.** This lets macOS refresh its keyboard-event permission.
5. Wait for **Ready**. Close Settings and click inside the text field where you want to dictate.

After setup, dictation with downloaded models works offline. No account, subscription or API key is needed.

## Start dictating

**Hold Left Control → speak → release.** LocalFlow transcribes on your Mac, then pastes the completed text into the originating app.

- Press **Esc** to cancel a recording.
- Change the hold key, model or language in Settings.
- **Press Return after pasting** is optional and off by default.
- Enable **Open at login** to keep LocalFlow available after signing in.

If speech is recognized but nothing is pasted, click an editable destination field, check Accessibility, then quit and reopen LocalFlow. If you switch apps during transcription, use **Last Transcript → Copy**.

[Full setup guide](https://github.com/creatifying/localflow/blob/main/Docs/Getting-started.md) · [Troubleshooting](https://github.com/creatifying/localflow/blob/main/Docs/Troubleshooting.md)

## Included in this version

- Local faster-whisper recognition with Tiny, Base and Small multilingual models.
- Customizable hold-to-talk shortcut and paste into native, browser and Electron text fields that accept standard paste events.
- Compact translucent overlay with a red listening waveform.
- Launch at login, idle model unloading and Low Power Mode support.
- Temporary recording cleanup, recent-transcript expiry and clipboard restoration.

## Known limitations

Transcription happens after release. Password fields, Secure Keyboard Entry and apps that block synthetic events may prevent dictation. Ad-hoc app updates can require permissions to be granted again.

Automated builds, bundle checks, hotkey helper tests and speech tests passed on Apple Silicon and Intel macOS 15 runners. Clean-Mac manual installation, long battery-life testing and an independent security audit remain unverified. [Validation notes](https://github.com/creatifying/localflow/blob/main/Validation.txt).

## Made by Umang Chourasia

[Portfolio](https://umang.web.id) · [GitHub](https://github.com/creatifying) · [Buy Me a Coffee](https://buymeacoffee.com/creatifying) · [GitHub Sponsors](https://github.com/sponsors/creatifying)

LocalFlow is [MIT licensed](https://github.com/creatifying/localflow/blob/main/LICENSE). [Third-party credits](https://github.com/creatifying/localflow/blob/main/THIRD_PARTY_NOTICES.txt).
