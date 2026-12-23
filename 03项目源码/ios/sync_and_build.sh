#!/usr/bin/env bash
# 同步 FlagFlip iOS → WSL ASCII 路径并用 xtool 出 IPA
set -euo pipefail

SRC="/mnt/e/Workspaces/AI_Project/FlagFlip/03项目源码/ios"
DST="/home/siberiantiger/project/ios/flagflip"

mkdir -p /home/siberiantiger/.local/bin
if [ -f "$SRC/zip_shim.py" ]; then
  cp "$SRC/zip_shim.py" /home/siberiantiger/.local/bin/zip
elif [ -f "/mnt/e/Workspaces/AI_Project/plan_app/04项目源码/ios/zip_shim.py" ]; then
  cp "/mnt/e/Workspaces/AI_Project/plan_app/04项目源码/ios/zip_shim.py" /home/siberiantiger/.local/bin/zip
fi
chmod +x /home/siberiantiger/.local/bin/zip
sed -i 's/\r$//' /home/siberiantiger/.local/bin/zip
export PATH="/home/siberiantiger/.local/bin:$PATH"

echo "=== sync $SRC -> $DST ==="
rm -rf "$DST"
mkdir -p "$DST/FlagFlip/Resources"

# 根配置
for f in xtool.yml Info.plist FlagFlip.entitlements icon-1024.png; do
  if [ -f "$SRC/$f" ]; then
    # 去 CRLF（除 png）
    if [[ "$f" == *.png ]]; then
      cp -f "$SRC/$f" "$DST/$f"
    else
      sed 's/\r$//' "$SRC/$f" > "$DST/$f"
    fi
    echo "root $f"
  fi
done

# Package：用 xtool-Package.swift
if [ -f "$SRC/xtool-Package.swift" ]; then
  sed 's/\r$//' "$SRC/xtool-Package.swift" > "$DST/Package.swift"
else
  sed 's/\r$//' "$SRC/Package.swift" > "$DST/Package.swift"
fi

# 语言包：en / zh / zhtw / ja / ko / es / pt。未指定时保持 Package 里的 DEMO_LANG_EN。
case "${DEMO_LANG:-en}" in
  en) LANG_DEFINE=DEMO_LANG_EN ;;
  zh) LANG_DEFINE=DEMO_LANG_ZH ;;
  zhtw) LANG_DEFINE=DEMO_LANG_ZHTW ;;
  ja) LANG_DEFINE=DEMO_LANG_JA ;;
  ko) LANG_DEFINE=DEMO_LANG_KO ;;
  es) LANG_DEFINE=DEMO_LANG_ES ;;
  pt) LANG_DEFINE=DEMO_LANG_PT ;;
  *) echo "unknown DEMO_LANG=${DEMO_LANG}" >&2; exit 1 ;;
esac
sed -i "s/DEMO_LANG_EN/${LANG_DEFINE}/" "$DST/Package.swift"
echo "=== demo lang ${DEMO_LANG:-en} (${LANG_DEFINE}) ==="

# 只同步 Swift（对齐 Tidetime：Assets/lproj 不进 target）
rsync -a --delete \
  --include='*/' \
  --include='*.swift' \
  --exclude='*' \
  "$SRC/FlagFlip/" "$DST/FlagFlip/"

# 确保 Resources 存在
mkdir -p "$DST/FlagFlip/Resources"
touch "$DST/FlagFlip/Resources/.gitkeep"

# 去掉可能误同步进 target 的非 swift
find "$DST/FlagFlip" ! -name '*.swift' ! -type d ! -path '*/Resources/*' -delete 2>/dev/null || true
mkdir -p "$DST/FlagFlip/Resources"
touch "$DST/FlagFlip/Resources/.gitkeep"

echo "=== Swift files ==="
find "$DST/FlagFlip" -name '*.swift' | sort

echo "=== xtool.yml ==="
cat "$DST/xtool.yml"

cd "$DST"
# XTOOL_SIGN=1 时用开发证书签名，才能装到已登记的这台 iPhone。默认仍出未签名包。
if [ "${XTOOL_SIGN:-}" = "1" ]; then
  echo "=== xtool dev build --ipa --sign ==="
  xtool dev build --ipa --sign
else
  echo "=== xtool dev build --ipa ==="
  xtool dev build --ipa
fi

echo "=== IPA ==="
find "$DST" -name '*.ipa' -print
# 拷回仓库交付路径（xtool 默认落在 xtool/FlagFlip.ipa）
IPA="$(find "$DST" -name 'FlagFlip.ipa' | head -1)"
if [ -n "${IPA:-}" ]; then
  LANG_NAME="${DEMO_LANG:-en}"
  cp -f "$IPA" "$SRC/FlagFlip-${LANG_NAME}.ipa"
  cp -f "$IPA" "$SRC/FlagFlip.ipa"
  echo "copied -> $SRC/FlagFlip-${LANG_NAME}.ipa"
  ls -lh "$SRC/FlagFlip-${LANG_NAME}.ipa"
fi
