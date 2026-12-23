#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
mkdir -p /home/siberiantiger/.local/bin 2>/dev/null || true
if [ -f "$ROOT/zip_shim.py" ]; then
  cp "$ROOT/zip_shim.py" /home/siberiantiger/.local/bin/zip
  chmod +x /home/siberiantiger/.local/bin/zip
  sed -i 's/\r$//' /home/siberiantiger/.local/bin/zip
  export PATH="/home/siberiantiger/.local/bin:$PATH"
elif [ -f "/mnt/e/Workspaces/AI_Project/plan_app/04项目源码/ios/zip_shim.py" ]; then
  cp "/mnt/e/Workspaces/AI_Project/plan_app/04项目源码/ios/zip_shim.py" /home/siberiantiger/.local/bin/zip
  chmod +x /home/siberiantiger/.local/bin/zip
  sed -i 's/\r$//' /home/siberiantiger/.local/bin/zip
  export PATH="/home/siberiantiger/.local/bin:$PATH"
fi
cd "$ROOT"
# xtool 工程若要求 xtool-Package.swift，可临时覆盖 Package.swift
if [ -f xtool-Package.swift ]; then
  cp Package.swift Package.swift.bak 2>/dev/null || true
  cp xtool-Package.swift Package.swift
fi
xtool dev build --ipa
echo "=== IPA ==="
find "$ROOT" -name '*.ipa' | head -20
