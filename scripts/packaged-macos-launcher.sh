#!/bin/sh
set -eu

cd "$(dirname "$0")"
contents="When Apes Attack.app/Contents"
name=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$contents/Info.plist") || {
    echo "Missing application metadata. Re-extract the complete ZIP." >&2
    exit 2
}
if [ ! -x "$contents/MacOS/$name" ] || [ ! -s "$contents/Resources/$name.pck" ]; then
    echo "Missing app executable or $name.pck. Re-extract the complete ZIP." >&2
    exit 2
fi

exec "$contents/MacOS/$name" "$@"
