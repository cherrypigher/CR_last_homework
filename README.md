# 智账 LifeLedger

智账 LifeLedger 是面向 HarmonyOS 的离线个人记账课程项目。当前版本提供 Stage 应用入口、首页、明细、统计和「我的」四个标签页，以及账本初始空状态。应用包名为 `com.scnu.lifeledger`。

## 构建与运行

在 DevEco Studio 中打开项目根目录并同步，选择 `entry` 模块执行 **Build HAP(s)**。也可在 PowerShell 中执行以下命令，将 `$studio` 改为本机的 DevEco Studio 安装目录。

```powershell
$studio = 'D:\Huawei\devecostudio-windows-6.0.2.670'
$env:DEVECO_SDK_HOME = Join-Path $studio 'sdk'
$env:JAVA_HOME = Join-Path $studio 'jbr'
$env:Path = "$(Join-Path $studio 'tools\node');$env:Path"
& (Join-Path $studio 'tools\ohpm\bin\ohpm.bat') install
& (Join-Path $studio 'tools\hvigor\bin\hvigorw.bat') --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
```

调试产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。在 DevEco Studio 中选择已连接的 HarmonyOS 模拟器运行 `entry`，即可启动应用。

## 第一轮验收

- 应用目标和最低兼容版本均为 HarmonyOS 6.0 API 20，工程模型版本为 `6.0.0`。
- 2026-12-17 使用 Windows DevEco Studio `6.0.2.670` 和编译 SDK `6.0.2.130`（API 22）完成 HAP 构建。包内目标和最低兼容 API 均为 20。
- 在 API 22 手机模拟器安装并启动应用，验证了首页、明细、统计和「我的」的切换与选中状态。「我的」读取了当前版本 `1.0.0`。
- 本机尚无完整的 HarmonyOS 6.0 API 20 SDK，使用该 SDK 的构建和 API 20 设备运行待验证。
