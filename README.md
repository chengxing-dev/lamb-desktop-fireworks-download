# 小羊桌面烟花

在 Mac 桌面上和小羊一起倒数。跨年时看金色文字散成星雨，平时也能为下班、生日或自选时刻安排一场烟花。按住 **Option** 点击桌面，还能亲手指定烟花绽放的位置。

**[下载 3.6 应用](https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases/download/v3.6/Lamb-3.6-macOS-arm64.zip)** · [完整源码与素材](https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases/download/v3.6/Lamb-3.6-source.zip) · [使用指南](GUIDE.md) · [历史版本](https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases)

适用于 **Apple 芯片 Mac，macOS 13 及以上**。应用使用本机临时签名，未经 Apple 公证，macOS 可能会阻止首次启动。

## 先看一场烟花

1. 退出旧版，解压应用包，将「小羊桌面烟花.app」拖入「应用程序」并打开。
2. 保持主屏桌面可见。点击菜单栏的小羊图标，选择「跨年试演 10 秒」。已有定时会隐藏这个入口，从设置页试演会替换原定时。
3. 在「设置」→「倒计时」切换跨年、下班或自定义日期。正式演出前请保持电脑唤醒、应用运行。

3.6 的跨年演出以 2027 为主题。倒数结束后，低空连排和扇形喷花先登场，随后是 168 枚烟花，整场持续约 63 秒。压轴的间隔逐渐拉长，让最后几次绽放有时间落幕。

搭配黑色点阵壁纸　[4K PNG](https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases/download/v2.7/Dots-4K.png) · [轻量 WebP](https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases/download/v2.7/Dots-4K.webp)

## 从源码构建

需要 Xcode 命令行工具和 macOS SDK，无第三方 Swift 依赖。下载上方**完整源码与素材**，解压后在包含 `build.sh` 的目录运行以下命令。

```bash
bash build.sh
open "build/小羊桌面烟花.app"
```

如果使用 Git 克隆或 GitHub 自动生成的 Source code 压缩包，请先在仓库根目录运行 `bash fetch-assets.sh`。脚本从本仓库的 3.6 发布页下载完整包，校验 SHA-256 后仅补齐缺失的二进制素材。已有本地完整包时可运行 `bash fetch-assets.sh /path/to/Lamb-3.6-source.zip`。

## 代码导览

| 想了解的功能 | 从这里读起 |
| --- | --- |
| 烟花绘制与演出编排 | [main.swift](Sources/main.swift) 中的 `score` |
| 粒子文字、低空连排 | [Opening.swift](Sources/Opening.swift) · [LowFireworks.swift](Sources/LowFireworks.swift) |
| 角色与互动 | [Village.swift](Sources/Village.swift) · [LinkDirector.swift](Sources/LinkDirector.swift) |
| 翻页时钟、设置和音效 | [FlipClock.swift](Sources/FlipClock.swift) · [Preferences.swift](Sources/Preferences.swift) · [FireworkSound.swift](Sources/FireworkSound.swift) |

[素材工具](Tools/) 用于可选的素材重建。音效来源及许可见[录音署名](Resources/SoundCredits.txt)。本仓库尚未指定统一的开源许可证。

<details>
<summary>3.6 文件校验值（SHA-256）</summary>

```text
61fbd9de39112e575543cf9c75aabc216a1770d6cd943a89b3ece6242d5054e0  Lamb-3.6-macOS-arm64.zip
2295aed31572d13d0cb53137c19d4469751f0d5787913daa6392869cc31f1d91  Lamb-3.6-source.zip
```
</details>
