#!/usr/bin/env python3
"""Patch a copied WeChat Info.plist without shipping any WeChat content."""

from __future__ import annotations

import argparse
import os
import plistlib
import tempfile
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("plist", type=Path)
    parser.add_argument("profile_home", type=Path)
    parser.add_argument("source_version")
    parser.add_argument("source_build")
    args = parser.parse_args()

    data = plistlib.loads(args.plist.read_bytes())
    data["CFBundleIdentifier"] = "com.chuanfan.wechat2"
    data["CFBundleDisplayName"] = "微信2"
    data["CFBundleName"] = "微信2"
    data["CFBundleExecutable"] = "WeChat"
    data["WeChat2SourceVersion"] = args.source_version
    data["WeChat2SourceBuild"] = args.source_build
    data["LSEnvironment"] = {
        "HOME": str(args.profile_home),
        "CFFIXED_USER_HOME": str(args.profile_home),
    }
    data.pop("CFBundleURLTypes", None)

    fd, temporary = tempfile.mkstemp(prefix=f".{args.plist.name}.", dir=args.plist.parent)
    try:
        with os.fdopen(fd, "wb") as handle:
            plistlib.dump(data, handle, fmt=plistlib.FMT_BINARY, sort_keys=False)
        os.replace(temporary, args.plist)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
