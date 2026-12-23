#!/usr/bin/env bash
# 模拟器构建（有 Mac/Xcode 时）；WSL 出 IPA 请用 rebuild_ipa.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
xcodebuild -scheme FlagFlip -destination 'platform=iOS Simulator,name=iPhone 16' build || \
  echo "提示：无 Xcode 时请在 WSL 跑 bash rebuild_ipa.sh"
