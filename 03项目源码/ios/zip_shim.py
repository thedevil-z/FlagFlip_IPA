#!/usr/bin/env python3
"""xtool 打包 IPA 需要 zip。无系统 zip 时用标准库替代。"""
import os
import sys
import zipfile
from pathlib import Path


def main() -> int:
    args = sys.argv[1:]
    recurse = False
    store = False
    dest = None
    inputs: list[str] = []
    i = 0
    while i < len(args):
        a = args[i]
        if a in ("-r", "-q", "-y", "-X", "-0", "-9") or (
            a.startswith("-") and dest is None and not a.startswith("-@")
        ):
            if "r" in a:
                recurse = True
            if "0" in a:
                store = True
            i += 1
            continue
        if dest is None:
            dest = a
        else:
            inputs.append(a)
        i += 1
    if not dest:
        print("zip: missing archive name", file=sys.stderr)
        return 1
    dest_path = Path(dest)
    dest_path.parent.mkdir(parents=True, exist_ok=True)
    compression = zipfile.ZIP_STORED if store else zipfile.ZIP_DEFLATED
    with zipfile.ZipFile(dest_path, "w", compression=compression, allowZip64=True) as zf:
        for item in inputs:
            path = Path(item)
            if path.is_dir() and recurse:
                for root, _, files in os.walk(path, followlinks=False):
                    root_p = Path(root)
                    # 保留空目录
                    rel_dir = root_p.as_posix()
                    if rel_dir not in (".",):
                        zf.write(root_p, arcname=rel_dir)
                    for name in files:
                        fp = root_p / name
                        zf.write(fp, arcname=fp.as_posix())
            elif path.exists():
                zf.write(path, arcname=path.as_posix())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
