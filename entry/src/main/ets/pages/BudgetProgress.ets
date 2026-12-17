import { formatFen } from '../service/LedgerRules';
import { BudgetStatus, BudgetUsage } from '../service/MonthlyBudgetRules';

const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const TRACK = $r('app.color.ledger_accent_surface');
const ERROR = $r('app.color.ledger_error');

@Component
export struct BudgetProgress {
  @Require @Prop usage: BudgetUsage;
  @Prop controlPrefix: string = '';

  build() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text('已支出 ' + formatFen(this.usage.spentFen))
          .id(this.controlPrefix + '_spent')
          .layoutWeight(1)
          .fontSize(15)
          .fontColor(INK)
        Text(this.usage.status)
          .id(this.controlPrefix + '_status')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.usage.status === BudgetStatus.Unset ? MUTED :
            (this.usage.status === BudgetStatus.Exceeded ? ERROR : ACCENT))
      }
      .width('100%')

      if (this.usage.status !== BudgetStatus.Unset) {
        Progress({ value: this.usage.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .color(this.usage.status === BudgetStatus.Exceeded ? ERROR : ACCENT)
          .backgroundColor(TRACK)
          .style({ strokeWidth: 6, enableSmoothEffect: false })
          .accessibilityLevel('no')
        Text('总预算 ' + formatFen(this.usage.amountFen))
          .id(this.controlPrefix + '_limit')
          .fontSize(13)
          .fontColor(MUTED)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
