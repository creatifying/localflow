"""Check the signed app, including the microphone entitlement regression."""
from pathlib import Path
import plistlib
import subprocess
import sys

app = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "LocalFlow.app"
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
signed = subprocess.run(["codesign", "-d", "--entitlements", ":-", str(app)], check=True, capture_output=True)
entitlements = plistlib.loads(signed.stdout)
assert entitlements.get("com.apple.security.device.audio-input") is True, "Hardened runtime must permit microphone capture"
assert not entitlements.get("com.apple.security.cs.disable-library-validation")
info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
assert info["CFBundleIdentifier"] == "com.localflow.dictation"
assert info["NSMicrophoneUsageDescription"]
signature = subprocess.run(["codesign", "-dv", str(app)], check=True, capture_output=True, text=True)
assert "runtime)" in signature.stderr, signature.stderr
print("PASS: signature, hardened runtime, signed microphone entitlement, microphone usage description")
