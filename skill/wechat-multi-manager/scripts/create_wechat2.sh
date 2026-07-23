#!/bin/bash
set -euo pipefail

if [[ "${1:-}" != '--install' || "${2:-}" != '' ]]; then
  printf '%s\n' '用法：bash scripts/create_wechat2.sh --install' >&2
  printf '%s\n' '默认只拒绝执行；显式 --install 才会写入 ~/Applications。' >&2
  exit 2
fi

if [[ "$(/usr/bin/uname -s)" != "Darwin" ]]; then
  printf '%s\n' 'ERROR: this skill supports macOS only.' >&2
  exit 1
fi

script_dir="$(cd "$(/usr/bin/dirname "$0")" && /bin/pwd -P)"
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
applications="$user_home/Applications"
target="$applications/微信2.app"
profile_home="$user_home/Library/Application Support/微信双开管理器/微信2用户目录"

if [[ ! -d "$original" || ! -f "$original_plist" ]]; then
  printf '%s\n' 'ERROR: /Applications/WeChat.app was not found.' >&2
  exit 1
fi

/usr/bin/codesign --verify --deep --strict "$original"
source_version="$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$original_plist")"
source_build="$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$original_plist")"
target_core="$target/Contents/MacOS/WeChat"

escaped_core="$(/usr/bin/python3 -c 'import re,sys; print(re.escape(sys.argv[1]))' "$target_core")"
pgrep_exit=0
/usr/bin/pgrep -fx "$escaped_core" >/dev/null 2>&1 || pgrep_exit=$?
case "$pgrep_exit" in
  0)
    printf '%s\n' 'ERROR: 微信2正在运行，请退出后再重新生成。' >&2
    exit 1
    ;;
  1)
    ;;
  *)
    printf 'ERROR: 无法可靠判断微信2运行状态（pgrep exit %s），已停止安装。\n' "$pgrep_exit" >&2
    exit 1
    ;;
esac

/bin/mkdir -p "$applications" "$profile_home"
staging="$(/usr/bin/mktemp -d "$applications/.微信2-building.XXXXXX")"
backup="$applications/.微信2-previous.$$.app"
staging_app="$staging/微信2.app"
cleanup() {
  if [[ -n "${staging:-}" && -d "$staging" ]]; then
    /bin/rm -rf "$staging"
  fi
}
trap cleanup EXIT

/usr/bin/ditto "$original" "$staging_app"
/usr/bin/python3 "$script_dir/patch_wechat_plist.py" \
  "$staging_app/Contents/Info.plist" "$profile_home" "$source_version" "$source_build"

core="$staging_app/Contents/MacOS/WeChat"
/usr/bin/codesign --force --sign - "$core"
/usr/bin/codesign --force --deep --sign - "$staging_app"
/usr/bin/codesign --verify --deep --strict "$staging_app"

entitlements="$(/usr/bin/codesign -d --entitlements :- "$core" 2>&1 || true)"
if printf '%s' "$entitlements" | /usr/bin/grep -q 'com.apple.security.app-sandbox'; then
  printf '%s\n' 'ERROR: App Sandbox entitlement remains; refusing installation.' >&2
  exit 1
fi

had_backup=0
if [[ -e "$target" ]]; then
  /bin/mv "$target" "$backup"
  had_backup=1
fi
if ! /bin/mv "$staging_app" "$target"; then
  if [[ "$had_backup" == 1 && ! -e "$target" && -e "$backup" ]]; then
    /bin/mv "$backup" "$target"
  fi
  printf '%s\n' 'ERROR: failed to install; previous App bundle was restored when possible.' >&2
  exit 1
fi
staging=''
if [[ "$had_backup" == 1 ]]; then
  /bin/rm -rf "$backup"
fi

printf 'installed_app=%s\n' "$target"
printf 'source_version=%s\n' "$source_version"
printf 'source_build=%s\n' "$source_build"
printf 'profile_home=%s\n' "$profile_home"
printf '%s\n' 'signature=PASS'
printf '%s\n' 'sandbox=REMOVED'
