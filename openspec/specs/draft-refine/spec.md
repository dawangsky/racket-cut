## ADDED Requirements

### Requirement: 草稿视图模式
系统 SHALL 支持在「按分」与「按局」两种列表视图间切换展示分析结果。

#### Scenario: 按分列表
- **WHEN** 用户选择按分
- **THEN** 列表以单个 Rally 为行，并标明所属局

#### Scenario: 按局列表
- **WHEN** 用户选择按局
- **THEN** 列表以局分组，组内为该局 Rally

### Requirement: 片段微调
系统 SHALL 允许用户预览片段并修改起止时间、删除片段、合并相邻片段。

#### Scenario: 修改边界
- **WHEN** 用户调整某 Rally 的 in/out 并保存
- **THEN** 草稿与后续导出使用新边界

#### Scenario: 合并相邻
- **WHEN** 用户合并两个相邻 Rally
- **THEN** 生成覆盖二者时间并集的单一片段，原两条移除
