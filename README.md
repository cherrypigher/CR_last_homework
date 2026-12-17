# 智账 LifeLedger

智账 LifeLedger 是一个使用 ArkTS、ArkUI 和 Stage 模型开发的 HarmonyOS 离线个人记账应用。打开底部「记账」即可录入收入或支出。账单、预算和拍照凭证保存在应用本地。

课程仓库 [cherrypigher/CR_last_homework](https://github.com/cherrypigher/CR_last_homework)

## 功能

| 入口 | 功能 |
| --- | --- |
| 首页 | 账户总余额、本月收支与结余、本月预算进度、最近五笔交易 |
| 明细 | 日期倒序、组合筛选、备注或分类搜索、账单详情、编辑与删除 |
| 记账 | 录入收支，选择分类、账户和日期，可填写备注和拍摄凭证 |
| 统计 | 按月查看收支、结余及各类别的支出占比 |
| 我的 | 查看应用版本、进入月度预算管理 |

预置账户为现金、银行卡、微信和支付宝。可从首页或「我的」设置月度总预算。拍照需要相机授权，凭证可在账单详情中查看原图。

## 构建与运行

在 DevEco Studio 中打开项目根目录并同步，选择 `entry` 模块执行 **Build HAP(s)**。也可以在 PowerShell 中运行以下命令，将 `$studio` 改为本机的 DevEco Studio 安装目录。

```powershell
$studio = 'D:\Huawei\devecostudio-windows-6.0.2.670'
$env:DEVECO_SDK_HOME = Join-Path $studio 'sdk'
$env:JAVA_HOME = Join-Path $studio 'jbr'
$env:Path = "$(Join-Path $studio 'tools\node');$env:Path"
& (Join-Path $studio 'tools\ohpm\bin\ohpm.bat') install
& (Join-Path $studio 'tools\hvigor\bin\hvigorw.bat') --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
```

- 应用包名 `com.scnu.lifeledger`，当前版本 `1.0.0`。项目模型版本为 `6.0.0`，目标 API 和最低兼容 API 均为 20。
- 调试产物为 `entry/build/default/outputs/default/entry-default-unsigned.hap`。在 DevEco Studio 选择模拟器和 `entry` 模块即可运行。真机安装需要配置签名。
- 将构建命令中的 `assembleHap` 换成 `test` 可运行本地单测。

## 期末验收

2026 年 12 月 17 日，使用 DevEco Studio `6.0.2.670`、SDK `6.0.2.130`（API 22）构建成功，22 项本地单测全部通过。API 22 手机模拟器用一笔 82.50 元的带凭证支出串联了首页、明细、统计、预算和结束进程后的恢复。API 20 SDK 构建与真机运行待验证。

- [架构、导航和数据表](docs/architecture.md)
- [验收记录与复现步骤](docs/acceptance.md)

| 首页 | 月度统计 | 月度预算 |
| --- | --- | --- |
| ![首页展示收支和最近交易](docs/screenshots/01-home.png) | ![月度统计展示餐饮支出占比](docs/screenshots/04-statistics.png) | ![月度预算显示接近上限](docs/screenshots/05-budget.png) |
