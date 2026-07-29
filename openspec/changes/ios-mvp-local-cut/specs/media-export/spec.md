## ADDED Requirements

### Requirement: 导出模式
系统 SHALL 提供三种导出方式供用户选择：按分多个文件、按局多个文件、合并为一条。

#### Scenario: 按分导出
- **WHEN** 用户选择按分导出
- **THEN** 每个选中 Rally 各写入相册一个视频文件

#### Scenario: 按局导出
- **WHEN** 用户选择按局导出
- **THEN** 每一局将局内 Rally 按时间顺序拼接后各写入一个文件

#### Scenario: 合并导出
- **WHEN** 用户选择合并导出
- **THEN** 所有选中 Rally 按时间顺序拼成一条写入相册

### Requirement: 导出进度与重试
导出 SHALL 在本地使用 AVFoundation 构图，显示进度，失败时允许重试。

#### Scenario: 写入相册
- **WHEN** 导出成功
- **THEN** 用户可在系统相册中找到对应视频

#### Scenario: 失败重试
- **WHEN** 导出或写入相册失败
- **THEN** UI 展示错误并可再次发起导出
