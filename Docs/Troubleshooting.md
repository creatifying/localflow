# Troubleshooting

Start with the status in LocalFlow's settings window. It names the stage that needs attention. The document icon opens `engine.log` if the model fails.

## Control does nothing

- Confirm LocalFlow is running in the menu bar, and the selected hold key is the one you're using.
- Allow Microphone and Accessibility for `/Applications/LocalFlow.app`.
- Enable Input Monitoring if the listener still cannot start.
- Quit and reopen the same installed build after granting access.
- Check that the key isn't assigned to another system shortcut. Function keys may need Fn, depending on the Mac's keyboard settings.

Secure Keyboard Entry and protected fields can block global key monitoring. LocalFlow deliberately does not try to bypass them. Try a normal text field and use a different hold key if needed.

## It works in its test box but not Codex or another app

Close LocalFlow's settings window, click the destination field until its cursor is blinking, then hold the key and speak. The app's settings window is not the dictation destination unless you clicked its test field.

LocalFlow uses normal Cmd+V events, directed to the app you started in. That path supports browser and Electron editors without directly setting their text attributes.

If the status says **Typing permission needed** even though Accessibility looks enabled, **quit and reopen LocalFlow**. macOS can retain a cached denial for event posting until the process restarts.

If it says **Transcript saved**, the foreground app changed or a modifier was still down at insertion time. Use **Copy Last Transcript**, click the intended field, and paste manually.

Some apps block synthetic keyboard events or expose unusual editors. Those fields may still require manual paste. Do not enable automatic Return until insertion is behaving the way you expect.

## A permission switch is on, but LocalFlow says denied

A locally signed rebuild has a different code hash. macOS can keep the previous build's permission record even while showing the app name as enabled.

Where the privacy panel offers remove/add controls, remove the old LocalFlow entry, add the installed `/Applications/LocalFlow.app`, enable it, then quit/reopen. Use the Microphone panel to refresh microphone access as needed. Keep one installed copy to reduce confusion.

Stable Developer ID signing is part of the intended public distribution path; development builds can need approval after updates.

## It records, but the words are wrong or missing

- Speak while holding the key; release only after the phrase is finished.
- Check the default input device and input level in **System Settings → Sound → Input**.
- Try an explicit language for short phrases instead of automatic detection.
- Try Small if Base is not accurate enough, or Tiny if speed matters more.
- Move away from background speech or music. Voice activity filtering removes silence, not every kind of noise.

LocalFlow transcribes after release. It doesn't display a live transcript while you're still speaking.

## The model won't load

First setup and selecting an uncached model require internet. Use **Download / repair model** to request a download. **Reload engine** tries the cached model offline.

The runtime pins a compatible PyAV version because newer PyAV APIs can break the faster-whisper version used here. If you changed dependencies yourself, reproduce the issue with `Backend/requirements.txt` before reporting it.

Use [the backend integration test](Building.md#run-the-actual-backend-test) to distinguish a transcription problem from a global-key or paste problem.

## It feels slower after being idle

The app unloads its model after about ten minutes idle or lock/sleep. The next recording wakes it. Small also takes more work than Base or Tiny. Low Power Mode intentionally uses one inference thread rather than two.

There is no continuous transcription or audio recording while idle. The app doesn't stop the Mac from sleeping.

## The waveform doesn't move

Reduce Motion makes it static. Low Power Mode limits its frame rate. If neither is enabled, check the microphone input; the bars respond to the recorder's audio level and only animate during listening.

## Reporting an issue

Include your Mac chip, macOS version, app version, model, selected key, the status you see, and the app/editor you were trying to type into. A short reproduction is more useful than a long log dump.

Keep recordings, dictated text, clipboard content, credentials, and private paths out of public issues. For security reports, use [private vulnerability reporting](https://github.com/creatifying/localflow/security/advisories/new).
