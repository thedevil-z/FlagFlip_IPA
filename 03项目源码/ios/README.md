# FlagFlip iOS（Android M1 完整复刻）

本地优先、无账号无云。主流程对齐 Android：立 flag → 到期通知 → 验收 → 多变体卡片分享/相册 → 成就墙按月归类 → 成长轨迹。

## 已对齐能力

| 模块 | 状态 |
|---|---|
| 首页看板 2×2 + 兑现率（默认本月） | ✅ |
| 分类占比条 / 状态下钻 / 年月选择器 | ✅ |
| 现在区：倒计时 / 待验收 / 进行中 | ✅ |
| 详情 Sheet + 放弃 | ✅ |
| 验收对话框 + 翻车原因 | ✅ |
| 卡片出图（竖+方）/ 换一套 / 复制 / 分享 / 存相册 | ✅ |
| 到期本地通知（普通 0:00 / 必做 09:00） | ✅ |
| 成就墙默认今年、按月归类 | ✅ |
| 成长轨迹 4 节点轨 | ✅ |
| 免费坑 1 + Pro 模拟买断 | ✅ |
| 多语言 zh-Hans / en / ja / ko / zh-Hant + L10n 兜底 | ✅ |
| 挑战暗门（`FeatureFlags.challengeEnabled=false`） | ✅ 代码保留 |

## 目录

```
ios/
  Package.swift / xtool-Package.swift / xtool.yml
  Info.plist / FlagFlip.entitlements / icon-1024.png
  rebuild_ipa.sh
  FlagFlip/
    App.swift Models Theme Storage Utils Views…
    Assets.xcassets  *.lproj
```

## 构建（WSL + xtool）

```bash
cd /mnt/e/Workspaces/AI_Project/FlagFlip/03项目源码/ios
bash rebuild_ipa.sh
```

## 打开挑战暗门（调试）

`FlagFlip/Models/Models.swift` → `FeatureFlags.challengeEnabled = true`，并在导航中挂上 `ChallengeHomeStub`。
