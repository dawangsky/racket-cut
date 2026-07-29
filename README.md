# RacketCut

iPhone 原生羽毛球馆长视频**本地**剪辑：标注局界 → 自动去捡球空档 → 按分/按局微调 → 导出。

## 文档

| 文档 | 说明 |
|------|------|
| [AGENT.md](./AGENT.md) | Agent / 协作者全局规范 |
| [docs/PRD-racket-cut.md](./docs/PRD-racket-cut.md) | 产品需求（讨论沉淀） |
| [openspec/](./openspec/) | 行为规格与变更任务（实现以之为准） |

## 打开工程

本机需安装 **完整 Xcode**（仅 Command Line Tools 无法编译 iOS App）。

```bash
cd racket-cut/RacketCut
open RacketCut.xcodeproj
```

若增删了 Swift 源文件，在 `RacketCut/` 下重新生成工程：

```bash
xcodegen generate   # 推荐（需已 brew install xcodegen）
# 或：python3 generate_xcodeproj.py
```

用 Xcode 16+ 选择模拟器或真机运行。首次导入视频需授予相册权限。

### 验收建议

1. 导入一段 20 分钟以上球馆录像  
2. 在第一局结束处添加局界 → 开始分析  
3. 草稿切换「按分 / 按局」，微调一两段  
4. 分别试三种导出并在相册中查看  

检测阈值集中在 `Engine/Analysis/DetectionConfig.swift`，可用真实录像调参。
## MVP 范围

见 PRD 与 `openspec/changes/ios-mvp-local-cut/`。不做比分 OCR、不上云、不做 Android。
