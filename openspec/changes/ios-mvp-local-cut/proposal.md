## Why

球友用支架录制的羽毛球馆视频常超过 20 分钟，且常跨两局；捡球空档浪费回看时间。通用剪辑 App 需人工切片，成本高。需要一款 **iPhone 本地**、以「局标注 + 自动去空档 + 可微调导出」为核心的垂直剪辑工具。

## What Changes

- 新建 iOS 原生 App 工程 `RacketCut`（SwiftUI + AVFoundation + SwiftData）
- 支持相册导入、局界关键点标注、本地回合/空档分析
- 草稿支持按分/按局视图与片段微调
- 导出支持按分多文件、按局多文件、合并一条，写入系统相册
- 补充项目文档：`AGENT.md`、`docs/PRD-racket-cut.md`、本 OpenSpec change

## Capabilities

### New Capabilities

- `project-library`：本地项目列表、SwiftData 持久化、相册权限与导入
- `game-markers`：播放器时间轴上的局界增删改
- `rally-detection`：音频为主、运动为辅的局内回合检测
- `draft-refine`：按分/按局草稿、预览与微调
- `media-export`：三种导出模式与相册写入、进度/重试

### Modified Capabilities

- （无；仓库尚无既有 `openspec/specs/`）

## Impact

- 新增 `racket-cut/RacketCut` Xcode 工程与源码
- 新增文档与 OpenSpec；不引入云端服务与账号体系
- 需要相册读/写权限文案（Info.plist）

## Non-goals

- 自动比分/记分牌识别
- 完整剪映级特效与多轨剪辑
- Android / Flutter / RN
- 付费与云端分析
