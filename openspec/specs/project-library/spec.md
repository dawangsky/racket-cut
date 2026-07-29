## ADDED Requirements

### Requirement: 本地项目列表
系统 SHALL 在本地维护剪辑项目列表，展示标题、创建时间与分析/导出状态。

#### Scenario: 空状态
- **WHEN** 用户首次打开 App 且无项目
- **THEN** 显示空状态与「导入视频」入口

#### Scenario: 持久化
- **WHEN** 用户创建项目后杀掉 App 再打开
- **THEN** 项目仍出现在列表中（SwiftData）

### Requirement: 相册导入
系统 SHALL 允许用户从系统相册选择视频并创建项目；须声明相册读取用途。

#### Scenario: 成功导入
- **WHEN** 用户选定一个视频
- **THEN** 创建 Project，可进入局界标注页，源视频可播放

#### Scenario: 权限拒绝
- **WHEN** 用户拒绝相册权限
- **THEN** 显示中文说明，引导稍后在系统设置中开启
