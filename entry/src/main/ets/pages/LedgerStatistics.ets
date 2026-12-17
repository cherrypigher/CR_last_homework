import { Category } from '../model/Ledger';
import { formatFen } from '../service/LedgerRules';
import { CategoryExpense, MonthlyStatistics } from '../service/MonthlyStatistics';
import { MonthSelector } from './MonthSelector';

const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const TRACK = $r('app.color.ledger_accent_surface');

@Component
struct MonthAmount {
  @Prop label: string = '';
  @Prop amount: string = '';
  @Prop controlId: string = '';
  @Prop primary: boolean = false;

  build() {
    Column({ space: 6 }) {
      Text(this.label).fontSize(13).fontColor(MUTED)
      Text(this.amount)
        .id(this.controlId)
        .width('100%')
        .fontColor(this.primary ? ACCENT : INK)
        .fontWeight(FontWeight.Medium)
        .minFontSize(12)
        .maxFontSize(21)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }
}

@Component
export struct LedgerStatistics {
  @Require @Prop summary: MonthlyStatistics;
  @Prop month: string = '';
  @Prop categories: Category[] = [];
  onMonthChange: (month: string) => void = () => {};

  @Builder
  totals() {
    Row({ space: 12 }) {
      MonthAmount({ label: '收入', amount: formatFen(this.summary.incomeFen), controlId: 'stats_income', primary: true })
      MonthAmount({ label: '支出', amount: formatFen(this.summary.expenseFen), controlId: 'stats_expense' })
      MonthAmount({ label: '结余', amount: formatFen(this.summary.netFen), controlId: 'stats_net' })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 18, right: 16, bottom: 18, left: 16 })
    .borderRadius(18)
    .backgroundColor(SURFACE)
  }

  @Builder
  categoryExpense(row: CategoryExpense) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(this.categories.find((category: Category) => category.id === row.categoryId)?.name ?? '其他分类')
          .layoutWeight(1)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(INK)
        Text(formatFen(row.amountFen))
          .id('stats_category_amount_' + row.categoryId)
          .fontSize(15)
          .fontColor(INK)
        Text((row.shareTenths / 10).toFixed(1) + '%')
          .id('stats_category_share_' + row.categoryId)
          .width(62)
          .fontSize(14)
          .fontColor(MUTED)
          .textAlign(TextAlign.End)
      }
      .width('100%')

      Progress({ value: row.shareTenths, total: 1000, type: ProgressType.Linear })
        .width('100%')
        .color(ACCENT)
        .backgroundColor(TRACK)
        .style({ strokeWidth: 6, enableSmoothEffect: false })
        .accessibilityLevel('no')
    }
    .width('100%')
    .id('stats_category_' + row.categoryId)
  }

  @Builder
  expenseBreakdown() {
    Column({ space: 12 }) {
      Text('分类支出占比').fontSize(20).fontWeight(FontWeight.Bold).fontColor(INK)
      Column({ space: 18 }) {
        if (this.summary.categories.length > 0) {
          ForEach(this.summary.categories, (row: CategoryExpense) => {
            this.categoryExpense(row)
          }, (row: CategoryExpense) => row.categoryId + ':' + row.amountFen.toString() + ':' + row.shareTenths)
        } else {
          Text(this.summary.entryCount === 0 ? '本月暂无账单' : '本月暂无支出')
            .id('stats_empty')
            .width('100%')
            .fontSize(15)
            .fontColor(MUTED)
        }
      }
      .width('100%')
      .padding(18)
      .borderRadius(18)
      .backgroundColor(SURFACE)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 16 }) {
      MonthSelector({
        month: this.month,
        controlPrefix: 'stats',
        onMonthChange: (month: string) => this.onMonthChange(month)
      })
      this.totals()
      this.expenseBreakdown()
    }
    .width('100%')
  }
}
