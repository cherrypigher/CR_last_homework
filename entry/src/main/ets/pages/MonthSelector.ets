import { shiftMonth } from '../service/MonthlyStatistics';

const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const ACCENT = $r('app.color.ledger_accent');

@Component
export struct MonthSelector {
  @Prop month: string = '';
  @Prop controlPrefix: string = '';
  @Prop disabled: boolean = false;
  onMonthChange: (month: string) => void = () => {};

  @Builder
  monthButton(offset: number, label: string, controlId: string, icon: Resource) {
    Button({ type: ButtonType.Normal }) {
      SymbolGlyph(icon).fontSize(17).fontColor([ACCENT])
    }
    .id(controlId)
    .width(48)
    .height(48)
    .padding(0)
    .borderRadius(14)
    .backgroundColor(SURFACE)
    .accessibilityText(label)
    .enabled(!this.disabled)
    .onClick(() => this.onMonthChange(shiftMonth(this.month, offset)))
  }

  build() {
    Row({ space: 10 }) {
      this.monthButton(-1, '上个月', this.controlPrefix + '_previous_month', $r('sys.symbol.chevron_left'))
      Text(this.month.slice(0, 4) + ' 年 ' + Number(this.month.slice(5, 7)) + ' 月')
        .id(this.controlPrefix + '_month')
        .layoutWeight(1)
        .fontColor(INK)
        .fontSize(19)
        .fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center)
      this.monthButton(1, '下个月', this.controlPrefix + '_next_month', $r('sys.symbol.chevron_right'))
    }
    .width('100%')
  }

}
