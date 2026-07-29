## Context

从零搭建 RacketCut iOS MVP。已确认：原生 iPhone、方案 B（自动切+微调）、用户标局界、纯本地、导出三模式。详见 `docs/PRD-racket-cut.md`。

## Goals / Non-Goals

**Goals:**

- 可导入 20–30 分钟球馆录像并本地分析
- 局界驱动分段；局内自动生成 Rally 草稿
- 按分/按局浏览与微调后三种导出

**Non-Goals:**

- 比分 OCR、云端、跨端、特效模板

## Decisions

1. **工程形态**  
   - 单 target iOS App：`RacketCut/`，SwiftUI 生命周期。  
   - 模块：`App` / `Models` / `Features/*` / `Engine/*` / `Shared`。

2. **持久化**  
   - SwiftData：`EditProject`、`GameMarker`、`RallyClip`；源视频以 bookmark 或拷贝到 App 沙盒（优先安全作用域 bookmark，失败则拷贝）。

3. **分析管线**  
   - `AudioEnergyAnalyzer`：20–50ms 窗 RMS。  
   - `MotionSampler`：稀疏帧差。  
   - `RallyDetector`：合并活跃段、空档阈值丢弃、padding；按局界切分后分别检测。

4. **导出**  
   - `AVMutableComposition` 按时间范围插入；优先 passthrough；`PHPhotoLibrary` 保存。

5. **文档**  
   - 根目录 `AGENT.md`；需求沉淀 `docs/PRD-*.md`；行为以 `openspec/` 为准。

## Risks / Trade-offs

- [球馆嘈杂导致误检] → 双信号 + 可微调；阈值可配置常量便于调参  
- [长视频发热/耗时] → 后台队列 + 进度；视频稀疏采样  
- [相册权限拒绝] → 明确引导去设置  

## Migration Plan

全新工程，无迁移。回滚即移除 App target 不影响文档。

## Open Questions

- 源视频默认 bookmark 还是一律拷贝沙盒（实现时：bookmark 优先，不可用则拷贝）
