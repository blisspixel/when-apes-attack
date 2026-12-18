#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_PATH="$SCRIPT_DIR/when-apes-attack.x86_64"
PCK_PATH="$SCRIPT_DIR/when-apes-attack.pck"

if [ ! -f "$BIN_PATH" ]; then
    echo "ERROR: Missing required game executable: $BIN_PATH" >&2
    echo "Action: Re-extract the complete when-apes-attack-linux-x86_64.tar.gz archive and keep play-linux.sh, when-apes-attack.x86_64, and when-apes-attack.pck in the same folder." >&2
    exit 2
fi

if [ ! -x "$BIN_PATH" ]; then
    echo "ERROR: Game executable is not marked executable: $BIN_PATH" >&2
    echo "Action: Run 'chmod +x \"$BIN_PATH\"' or re-extract the complete archive preserving file permissions." >&2
    exit 2
fi

if [ ! -s "$PCK_PATH" ]; then
    echo "ERROR: Missing or empty required game data pack: $PCK_PATH" >&2
    echo "Action: Re-extract the complete when-apes-attack-linux-x86_64.tar.gz archive and keep when-apes-attack.pck in the same directory as when-apes-attack.x86_64." >&2
    exit 2
fi

# The official Godot 4.8 template imports GLIBC_2.34.
if libc="$(getconf GNU_LIBC_VERSION 2>/dev/null)" && [[ "$libc" =~ ^glibc\ ([0-9]+)\.([0-9]+) ]]; then
    if (( BASH_REMATCH[1] < 2 || (BASH_REMATCH[1] == 2 && BASH_REMATCH[2] < 34) )); then
        echo "ERROR: This build needs glibc 2.34 or newer. This system reports $libc." >&2
        exit 2
    fi
fi
exec "$BIN_PATH" "$@"
