#!/bin/bash
set -euo pipefail
umask 077
SUPPORT="$1"
RESOURCES="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$SUPPORT"
chmod 700 "$SUPPORT"
export UV_PYTHON_INSTALL_DIR="$SUPPORT/python"
export UV_CACHE_DIR="$SUPPORT/uv-cache"
export UV_NO_PROGRESS=1
if [ ! -x "$SUPPORT/bin/uv" ]; then
    echo 'Installing the local Python runtime manager…'
    # Official uv installer, stored in this app's support directory only.
    curl --fail --location --proto '=https' --tlsv1.2 https://astral.sh/uv/0.13.10/install.sh -o "$SUPPORT/install-uv.sh"
    printf '%s  %s\n' '51781aafe6950cc659f79873e1bdca55fbb9da6e0ef650bf98093a0f0aaaf453' "$SUPPORT/install-uv.sh" | shasum -a 256 -c -
    UV_UNMANAGED_INSTALL="$SUPPORT/bin" /bin/sh "$SUPPORT/install-uv.sh"
    rm -f "$SUPPORT/install-uv.sh"
fi
echo 'Preparing Python 3.12…'
"$SUPPORT/bin/uv" python install 3.12 --no-bin
if [ ! -x "$SUPPORT/venv/bin/python" ]; then
    "$SUPPORT/bin/uv" venv --python 3.12 --managed-python "$SUPPORT/venv"
fi
echo 'Installing faster-whisper…'
"$SUPPORT/bin/uv" pip install --python "$SUPPORT/venv/bin/python" -r "$RESOURCES/requirements.txt"
touch "$SUPPORT/runtime-ready-v1"
echo 'Runtime installed. Loading the model next…'
