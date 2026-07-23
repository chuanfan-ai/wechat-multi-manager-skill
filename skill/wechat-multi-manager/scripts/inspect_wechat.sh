#!/bin/bash
set -euo pipefail

if [[ "$(/usr/bin/uname -s)" != "Darwin" ]]; then
  printf '%s\n' 'ERROR: this skill supports macOS only.' >&2
  exit 1
fi

user_name="$(/usr/bin/id -un)"
user_home="${HOME:-/Users/$user_name}"
if [[ ! -d "$user_home" ]]; then
  user_home="$(/usr/bin/dscl . -read "/Users/$user_name" NFSHomeDirectory 2>/dev/null | /usr/bin/awk '{print $2}')"
fi
if [[ ! -d "$user_home" ]]; then
  printf '%s\n' 'ERROR: could not resolve the current user home directory.' >&2
  exit 1
fi
original='/Applications/WeChat.app'
plist="$original/Contents/Info.plist"

if [[ ! -d "$original" || ! -f "$plist" ]]; then
  printf '%s\n' 'ERROR: /Applications/WeChat.app was not found.' >&2
  exit 1
fi

/usr/bin/codesign --verify --deep --strict "$original"

printf 'original_app=%s\n' "$original"
printf 'bundle_id=%s\n' "$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$plist")"
printf 'version=%s\n' "$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$plist")"
printf 'build=%s\n' "$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$plist")"
printf 'user_home=%s\n' "$user_home"
printf '%s\n' 'signature=PASS'
