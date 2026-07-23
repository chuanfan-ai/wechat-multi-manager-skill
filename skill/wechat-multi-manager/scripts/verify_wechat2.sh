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
original_plist="$original/Contents/Info.plist"
target="$user_home/Applications/微信2.app"
target_plist="$target/Contents/Info.plist"
profile_home="$user_home/Library/Application Support/微信双开管理器/微信2用户目录"
core="$target/Contents/MacOS/WeChat"

for required in "$original_plist" "$target_plist" "$core"; do
  if [[ ! -e "$required" ]]; then
    printf 'ERROR: missing %s\n' "$required" >&2
    exit 1
  fi
done

/usr/bin/codesign --verify --deep --strict "$original"
/usr/bin/codesign --verify --deep --strict "$target"

original_build="$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$original_plist")"
source_build="$(/usr/bin/plutil -extract WeChat2SourceBuild raw -o - "$target_plist")"
bundle_id="$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$target_plist")"
home_value="$(/usr/bin/plutil -extract LSEnvironment.HOME raw -o - "$target_plist")"
fixed_home_value="$(/usr/bin/plutil -extract LSEnvironment.CFFIXED_USER_HOME raw -o - "$target_plist")"
executable="$(/usr/bin/plutil -extract CFBundleExecutable raw -o - "$target_plist")"

[[ "$bundle_id" == 'com.chuanfan.wechat2' ]]
[[ "$executable" == 'WeChat' ]]
[[ "$original_build" == "$source_build" ]]
[[ "$home_value" == "$profile_home" ]]
[[ "$fixed_home_value" == "$profile_home" ]]

if /usr/bin/plutil -extract CFBundleURLTypes raw -o - "$target_plist" >/dev/null 2>&1; then
  printf '%s\n' 'ERROR: clone still registers original URL types.' >&2
  exit 1
fi

entitlements="$(/usr/bin/codesign -d --entitlements :- "$core" 2>&1 || true)"
if printf '%s' "$entitlements" | /usr/bin/grep -q 'com.apple.security.app-sandbox'; then
  printf '%s\n' 'ERROR: App Sandbox entitlement remains.' >&2
  exit 1
fi

escaped_core="$(/usr/bin/python3 -c 'import re,sys; print(re.escape(sys.argv[1]))' "$core")"
running='no'
pgrep_exit=0
/usr/bin/pgrep -fx "$escaped_core" >/dev/null 2>&1 || pgrep_exit=$?
case "$pgrep_exit" in
  0) running='yes' ;;
  1) running='no' ;;
  *)
    printf 'ERROR: 无法可靠判断微信2运行状态（pgrep exit %s）。\n' "$pgrep_exit" >&2
    exit 1
    ;;
esac
for residual in "$user_home/Applications"/.微信2-building-* "$user_home/Applications"/.微信2-previous-*; do
  if [[ -e "$residual" ]]; then
    printf 'ERROR: residual installer item %s\n' "$residual" >&2
    exit 1
  fi
done

printf 'bundle_id=%s\n' "$bundle_id"
printf 'source_build=%s\n' "$source_build"
printf 'profile_home=%s\n' "$profile_home"
printf 'running=%s\n' "$running"
printf '%s\n' 'signature=PASS'
printf '%s\n' 'sandbox=REMOVED'
printf '%s\n' 'verification=PASS'
