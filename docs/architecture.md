# 架构、导航和数据表

## 应用结构

```mermaid
flowchart TD
    Ability["EntryAbility · Stage 入口"] --> Index["Index · 标签页、路由和账本快照"]
    Index --> Pages["ArkUI 页面 · 首页、表单、明细、统计和预算"]
    Index --> Rules["service · 金额、筛选、汇总和预算规则"]
    Pages --> Rules
    Index --> Repository["LedgerRepository"]
    Pages --> Repository
    Repository --> DB[("lifeledger.db · RDB v3")]
    Pages --> Camera["VoucherCamera · 取景和拍照"]
    Camera --> Files["VoucherFiles"]
    Repository --> Files
    Files --> Private["应用私有 filesDir/vouchers"]
```

- `EntryAbility` 加载 `pages/Index`。`Index` 保存当前标签、明细筛选、统计月份和账本快照，并用 `NavPathStack` 管理子页面。
- `LedgerRepository` 初始化 RDB、迁移旧结构，并读写账单和预算。详情按账单 ID 读取，编辑返回详情时再次读取。
- `LedgerRules` 将金额输入转换为整数分。`LedgerOverview`、`MonthlyStatistics` 和 `MonthlyBudgetRules` 用整数分计算首页、统计和预算。分类比例展示到小数点后一位。
- 总余额为全部日期的收入减支出。月度收入、支出和结余只计入当前所选月份的账单。最近五笔和明细均按交易日期、账单 ID 降序排列。

## 页面导航

```mermaid
flowchart LR
    Tabs["底部导航"] --> Home["首页"]
    Tabs --> List["明细"]
    Tabs --> Stats["统计"]
    Tabs --> Me["我的"]
    Tabs --> Form["记账表单"]
    Home --> Detail["账单详情 · ID"]
    List --> Detail
    Detail --> Edit["编辑账单 · 复用表单"]
    Detail --> Preview["凭证原图"]
    Form --> Camera["相机取景、重拍和确认"]
    Edit --> Camera
    Home --> Budget["月度预算"]
    Me --> Budget
```

明细按月份、收支类型和分类组合筛选，关键字匹配备注和分类名称。筛选状态由根页面持有，从详情或编辑返回时保留。编辑和新增共用表单，修改未保存时退出会提示，删除账单需要确认。

从表单申请相机权限，拍照确认后才写入照片文件。表单在拍照期间保留，拒绝授权或照片写入失败后可继续记账。编辑已有凭证时，先提交账单变更再清理旧文件，放弃编辑会保留原凭证。

## RDB 数据表

| 表 | 字段 | 用途 |
| --- | --- | --- |
| `accounts` | `id INTEGER PRIMARY KEY`、`name TEXT` | 预置现金、银行卡、微信、支付宝 |
| `categories` | `id INTEGER PRIMARY KEY`、`name TEXT`、`kind TEXT` | 收入或支出分类，类型取 `income` 或 `expense` |
| `ledger_entries` | `id INTEGER PRIMARY KEY AUTOINCREMENT`、`kind TEXT`、`amount_fen INTEGER`、`category_id INTEGER`、`account_id INTEGER`、`occurred_on TEXT`、`remark TEXT`、`voucher_name TEXT` | 记账记录。分类和账户关联对应表的 ID，日期为 `YYYY-MM-DD`，无凭证时文件名为空串 |
| `monthly_budgets` | `month TEXT PRIMARY KEY`、`amount_fen INTEGER` | 每个 `YYYY-MM` 保存一条月度总预算 |

`amount_fen` 为正整数分，上限是 `Number.MAX_SAFE_INTEGER`。RDB v1 初始化账户、分类和账单。v2 增加 `monthly_budgets`。v3 为账单添加 `voucher_name`，旧账单的该字段默认为空串。凭证以 JPEG 保存于应用沙箱的 `filesDir/vouchers`，账单只持有生成的相对文件名。

预算只汇总同月支出。已设置预算时，使用率低于 80% 显示「正常」，达到 80% 且低于 100% 显示「接近上限」，恰好 100% 显示「已用完」，超过 100% 显示「已超支」。
