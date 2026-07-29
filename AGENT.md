# AGENT.md — RacketCut 全局开发规范

面向 AI Coding Agent 与人类协作者的项目级约定。实现任何功能前先读本文与 OpenSpec。

## 1. 项目一句话

**RacketCut**：iPhone 原生羽毛球馆长视频本地剪辑 App——用户标注局界，App 在局内自动去掉捡球空档，草稿支持按分/按局查看与合并导出。全程不上云。

## 2. 文档优先级（Source of Truth）

| 优先级 | 路径 | 用途 |
|--------|------|------|
| 1 | `openspec/` | 行为规格与变更提案，**实现以 OpenSpec 为准** |
| 2 | `docs/PRD-racket-cut.md` | 产品背景、范围、分期；讨论过的需求沉淀处 |
| 3 | 本文件 `AGENT.md` | 工程约定、技术栈、禁止事项 |
| 4 | 代码实现 | 细节以代码为准；行为变更须先改 OpenSpec/PRD |

新增或变更能力时流程：

1. 更新或新建 `openspec/changes/<change-id>/`（proposal → design → specs → tasks）
2. 把讨论结论同步进 `docs/PRD-racket-cut.md`（或追加版本章节）
3. 按 `tasks.md` 实现并勾选
4. 变更合入后归档/合并到 `openspec/specs/`

## 3. 沟通语言

- 与用户沟通、PRD、OpenSpec、进度汇报：**简体中文**
- 代码标识符、类型名、文件名、枚举 raw value：**英文**
- UI 文案、错误提示：中文

## 4. 技术栈（MVP 锁定）

- **平台**：iOS（先做 iPhone），Swift 5.9+ / SwiftUI
- **媒体**：AVFoundation（播放、构图、导出）
- **持久化**：SwiftData（项目、局界、回合片段）
- **分析**：本地音频能量为主 + 稀疏抽帧运动为辅；**禁止**默认上传云端
- **相册**：Photos / PHPicker + 写回相册权限
- **不做**：Flutter / React Native；第一版不做比分 OCR

工程路径：

```text
racket-cut/
├── AGENT.md
├── README.md
├── docs/PRD-racket-cut.md
├── openspec/
└── RacketCut/                 # Xcode 工程
    └── RacketCut/
        ├── App/
        ├── Models/
        ├── Features/          # Import / Draft / Export / Projects
        ├── Engine/            # Analysis / Export
        └── Shared/
```

## 5. 产品边界（必须遵守）

### 5.1 MVP 要做

- 从相册导入长视频（约 20 分钟+）
- 用户标注局界关键点（如「第1局结束」）
- 局内自动检测对打回合、去掉捡球空档
- 草稿：按分 / 按局视图，片段微调（改 in/out、删、合并）
- 导出：按分多文件 / 按局多文件 / 合并一条；写入系统相册
- 分析与导出进度、失败可重试

### 5.2 MVP 明确不做

- 自动识别比分数字 / 记分牌 OCR / 听报分（归 V2+）
- 配乐、字幕模板、花字、社区分享流水线
- 云端分析、账号体系、付费订阅
- Android / 跨端

## 6. 代码约定

- 功能按 Feature 分目录；媒体重逻辑放 `Engine/`，UI 不直接堆 AVFoundation 细节
- 分析与导出必须在后台队列；主线程只更新进度与结果
- 长视频避免一次性全帧进内存；音频可全量快扫，视频稀疏抽帧
- 时间统一用秒（`TimeInterval` / `Double`）存模型，与 `CMTime` 转换集中在 Shared/Engine
- 用户可见字符串用中文；日志可用英文
- 不引入与 MVP 无关的第三方 SDK；若必须引入，先写 OpenSpec 说明理由
- 不提交密钥、证书、真实用户视频样例到仓库（可用合成测试夹具）
- **必须遵守本文件与 `.cursor/rules/` 中的代码规范**；新增/修改代码须带必要注释（类型/方法职责、非显而易见的算法与业务意图；避免无意义废话注释）

## 7. 质量与验收

对照 OpenSpec 场景与 PRD 验收标准：

- 20–30 分钟录像可本地完成分析并生成草稿
- 标注 1 个局界后结果按 2 局分组
- 三种导出模式可用
- 全程无网络依赖（系统相册读写除外）

## 8. Git 与协作

- **写完代码后默认本地 commit**：附清晰中文注释（说明「为什么」），及时落盘，避免工作区长期堆积未提交改动
- **推远程按批次**：不强制每次本地 commit 都 push；用户要求、里程碑完成或明确说「提交远程」时再 `git push`
- 不要编辑用户未要求的 plan 文件（如 Cursor `.cursor/plans/`）
- 行为变更先改 OpenSpec/PRD，再改代码

## 9. 给 Agent 的操作提示

- 工作目录以本仓库 `racket-cut/` 为产品根（与 `cs-agent` 等项目平级，勿写回其他仓库）
- 开始任务前阅读：`openspec/config.yaml`、当前 change 的 `tasks.md`、相关 `specs/`
- 完成一项勾选 `tasks.md` 对应项；保持 PRD 与实现一致
- 不确定产品语义时问用户，不要擅自加 V2 功能
