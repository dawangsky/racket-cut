## 1. 文档与工程骨架

- [x] 1.1 创建 `racket-cut/` 根目录、`AGENT.md`、`docs/PRD-racket-cut.md`、本 OpenSpec change
- [x] 1.2 初始化 Xcode iOS App 工程 `RacketCut`（SwiftUI）与 Info.plist 相册权限文案
- [x] 1.3 实现 SwiftData 模型：EditProject / GameMarker / RallyClip 与 App 入口容器
- [x] 1.4 实现项目列表页与导航骨架

## 2. 局界标注

- [x] 2.1 相册视频导入并解析时长
- [x] 2.2 播放器 + 时间轴展示
- [x] 2.3 局界添加 / 删除 / 拖移与持久化

## 3. 回合检测引擎

- [x] 3.1 音频能量分析器（窗控 RMS）
- [x] 3.2 稀疏运动采样器
- [x] 3.3 RallyDetector：按局切分、空档阈值、padding、进度回调
- [x] 3.4 分析结果写入 RallyClip，支持失败重试

## 4. 草稿 UI

- [x] 4.1 按分 / 按局视图切换
- [x] 4.2 片段预览与 in/out 微调
- [x] 4.3 删除与合并相邻片段

## 5. 导出

- [x] 5.1 ExportMode 三选一 UI
- [x] 5.2 AVMutableComposition 拼接导出
- [x] 5.3 写入系统相册 + 进度 + 失败重试

## 6. 调参与体验

- [x] 6.1 将检测阈值收敛为可调常量并补充默认值注释
- [x] 6.2 分析/导出进度与错误文案打磨
- [x] 6.3 更新 README 启动与验收说明；勾选本任务清单
