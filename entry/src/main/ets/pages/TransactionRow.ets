import { EntryKind, LedgerEntry } from '../model/Ledger';
import { formatFen } from '../service/LedgerRules';

const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');

// Rebuild a row when the record is edited without changing its ID.
export function transactionRowKey(entry: LedgerEntry): string {
  return JSON.stringify(entry);
}

@Component
export struct TransactionRow {
  @Require @Prop entry: LedgerEntry;
  @Prop accountName: string = '未知账户';
  @Prop categoryName: string = '其他分类';
  @Prop controlId: string = '';
  onOpen: (id: number) => void = () => {};

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 10 }) {
        Column({ space: 4 }) {
          Text(this.categoryName).fontSize(17).fontWeight(FontWeight.Medium).fontColor(INK)
          Text(this.entry.occurredOn + '  ' + this.accountName).fontSize(13).fontColor(MUTED)
          if (this.entry.remark) {
            Text(this.entry.remark).fontSize(14).fontColor(MUTED)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text((this.entry.kind === EntryKind.Income ? '+' : '−') + formatFen(this.entry.amountFen))
          .fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.entry.kind === EntryKind.Income ? ACCENT : INK)
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(13).fontColor([MUTED]).accessibilityLevel('no')
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .padding(0)
    .borderRadius(14)
    .backgroundColor(SURFACE)
    .id(this.controlId)
    .accessibilityDescription('查看账单详情')
    .onClick(() => this.onOpen(this.entry.id))
  }
}
