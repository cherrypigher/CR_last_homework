import { Account, Category, LedgerEntry } from '../model/Ledger';
import { LedgerOverview } from '../service/LedgerOverview';
import { formatFen } from '../service/LedgerRules';
import { budgetUsage } from '../service/MonthlyBudgetRules';
import { BudgetProgress } from './BudgetProgress';
import { TransactionRow, transactionRowKey } from './TransactionRow';

const STATEMENT = '#223754';
const STATEMENT_LABEL = '#D6E3EE';
const STATEMENT_RULE = '#637790';
const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');

@Component
struct MonthlyTotal {
  @Prop label: string = '';
  @Prop amount: string = '';
  @Prop controlId: string = '';

  build() {
    Column({ space: 5 }) {
      Text(this.label).fontSize(13).fontColor(STATEMENT_LABEL)
      Text(this.amount)
        .id(this.controlId)
        .width('100%')
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .minFontSize(12)
        .maxFontSize(18)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }
}

@Component
export struct LedgerHome {
  @Require @Prop overview: LedgerOverview;
  @Prop month: string = '';
  @Prop accounts: Account[] = [];
  @Prop categories: Category[] = [];
  @Prop budgetFen: number = 0;
  onOpenBudget: () => void = () => {};
  onOpen: (id: number) => void = () => {};

  @Builder
  statement() {
    Column({ space: 15 }) {
      Column({ space: 6 }) {
        Text('账户总余额').fontSize(15).fontColor(STATEMENT_LABEL)
        Text(formatFen(this.overview.balanceFen))
          .id('home_balance')
          .width('100%')
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .minFontSize(18)
          .maxFontSize(38)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Divider().color(STATEMENT_RULE)

      Text(this.month.slice(0, 4) + ' 年 ' + Number(this.month.slice(5, 7)) + ' 月')
        .id('home_month')
        .fontSize(13)
        .fontColor(STATEMENT_LABEL)
      Row({ space: 12 }) {
        MonthlyTotal({ label: '本月收入', amount: formatFen(this.overview.incomeFen), controlId: 'home_month_income' })
        MonthlyTotal({ label: '本月支出', amount: formatFen(this.overview.expenseFen), controlId: 'home_month_expense' })
        MonthlyTotal({ label: '本月结余', amount: formatFen(this.overview.netFen), controlId: 'home_month_net' })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .borderRadius(20)
    .backgroundColor(STATEMENT)
  }

  @Builder
  budgetCard() {
    Column({ space: 6 }) {
      Row() {
        Text('本月预算').fontSize(18).fontWeight(FontWeight.Bold).fontColor(INK).layoutWeight(1)
        Button('管理预算', { type: ButtonType.Normal })
          .id('home_open_budget')
          .height(44)
          .padding({ left: 8, right: 0 })
          .backgroundColor(Color.Transparent)
          .fontColor(ACCENT)
          .fontSize(14)
          .onClick(() => this.onOpenBudget())
      }
      .width('100%')
      BudgetProgress({ controlPrefix: 'home_budget', usage: budgetUsage(this.budgetFen, this.overview.expenseFen) })
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 6, bottom: 16 })
    .borderRadius(18)
    .backgroundColor(SURFACE)
  }

  @Builder
  recentTransactions() {
    Column({ space: 10 }) {
      Text('最近交易').fontSize(20).fontWeight(FontWeight.Bold).fontColor(INK)
      if (this.overview.recent.length === 0) {
        Column({ space: 6 }) {
          Text('暂无交易').fontSize(17).fontWeight(FontWeight.Medium).fontColor(INK)
          Text('点下方「记账」，添加第一笔收入或支出。').fontSize(14).fontColor(MUTED)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(18)
        .borderRadius(14)
        .backgroundColor(SURFACE)
      } else {
        ForEach(this.overview.recent, (entry: LedgerEntry) => {
          TransactionRow({
            entry,
            categoryName: this.categories.find((category: Category) => category.id === entry.categoryId)?.name,
            accountName: this.accounts.find((account: Account) => account.id === entry.accountId)?.name,
            controlId: 'home_entry_' + entry.id,
            onOpen: (id: number) => this.onOpen(id)
          })
        }, transactionRowKey)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 22 }) {
      this.statement()
      this.budgetCard()
      this.recentTransactions()
    }
    .width('100%')
  }
}
