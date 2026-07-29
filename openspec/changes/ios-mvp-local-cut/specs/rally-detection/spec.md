## ADDED Requirements

### Requirement: 本地回合检测
系统 SHALL 在设备本地、于各局时间范围内检测对打回合与捡球空档，不得将视频上传到开发者服务器。

#### Scenario: 生成 Rally
- **WHEN** 分析成功完成
- **THEN** 草稿中出现一个或多个 RallyClip，空档默认不出现在导出选中集

#### Scenario: 按局分割
- **WHEN** 存在一个局界将视频分为两段
- **THEN** 每个 Rally 归属正确的局索引

#### Scenario: 进度可见
- **WHEN** 分析进行中
- **THEN** UI 显示进度；用户可在完成后查看结果，失败时可重试

### Requirement: 检测策略
检测 SHALL 以音轨能量为主、稀疏画面运动为辅，并对回合边界施加短 padding。

#### Scenario: Padding
- **WHEN** 检出一段活跃对打
- **THEN** 片段起止相对活跃区向外保留可配置的短 padding（避免切掉发球）
