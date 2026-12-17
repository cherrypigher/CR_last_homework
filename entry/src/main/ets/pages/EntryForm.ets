import { LengthMetrics } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Account, Category, EntryDraft, EntryKind } from '../model/Ledger';
import { dateKey, parseFen } from '../service/LedgerRules';

const CANVAS = $r('app.color.ledger_canvas');
const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');
const ERROR = $r('app.color.ledger_error');

@Component
struct EntryOption {
  @Prop label: string = '';
  @Prop controlId: string = '';
  @Prop selected: boolean = false;
  @Prop disabled: boolean = false;
  onSelect: () => void = () => {};

  build() {
    Button(this.label, { type: ButtonType.Normal })
      .id(this.controlId)
      .height(44)
      .padding({ left: 16, right: 16 })
      .borderRadius(12)
      .backgroundColor(this.selected ? ACCENT_SURFACE : SURFACE)
      .fontColor(this.selected ? ACCENT : INK)
      .fontSize(14)
      .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Regular)
      .accessibilitySelected(this.selected)
      .enabled(!this.disabled)
      .onClick(this.onSelect)
  }
}

@Component
export struct EntryForm {
  @Prop accounts: Account[] = [];
  @Prop categories: Category[] = [];
  onSave: (draft: EntryDraft) => Promise<void> = async () => {};

  @State private kind: EntryKind = EntryKind.Expense;
  @State private amount: string = '';
  @State private categoryId: number = 0;
  @State private accountId: number = 0;
  @State private date: Date = new Date();
  @State private remark: string = '';
  @State private error: string = '';
  @State private saving: boolean = false;

  aboutToAppear(): void {
    this.categoryId = this.categories.find((category: Category) => category.kind === this.kind)?.id ?? 0;
    this.accountId = this.accounts[0]?.id ?? 0;
  }

  private chooseKind(kind: EntryKind): void {
    if (kind === this.kind) {
      return;
    }
    this.kind = kind;
    this.categoryId = this.categories.find((category: Category) => category.kind === kind)?.id ?? 0;
  }

  private chooseDate(): void {
    this.getUIContext().showDatePickerDialog({
      selected: this.date,
      onDateAccept: (date: Date) => {
        this.date = date;
      }
    });
  }

  private async submit(): Promise<void> {
    if (this.saving) {
      return;
    }
    const amountFen = parseFen(this.amount);
    if (!amountFen) {
      this.error = '请输入大于 0 且最多两位小数的金额。';
      return;
    }
    if (!this.categoryId || !this.accountId) {
      this.error = '请选择分类和账户。';
      return;
    }

    this.saving = true;
    this.error = '';
    try {
      await this.onSave({
        kind: this.kind,
        amountFen,
        categoryId: this.categoryId,
        accountId: this.accountId,
        occurredOn: dateKey(this.date),
        remark: this.remark.trim()
      });
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to save a ledger entry: %{public}s', JSON.stringify(error));
      this.error = '保存失败，请重试。';
    } finally {
      this.saving = false;
    }
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 20 }) {
          Row({ space: 8 }) {
            EntryOption({
              label: '支出', controlId: 'entry_expense', selected: this.kind === EntryKind.Expense,
              disabled: this.saving, onSelect: () => this.chooseKind(EntryKind.Expense)
            })
            EntryOption({
              label: '收入', controlId: 'entry_income', selected: this.kind === EntryKind.Income,
              disabled: this.saving, onSelect: () => this.chooseKind(EntryKind.Income)
            })
          }

          Column({ space: 8 }) {
            Text('金额（元）').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            TextInput({ text: this.amount, placeholder: '0.00' })
              .id('entry_amount')
              .type(InputType.NUMBER_DECIMAL)
              .accessibilityText('金额（元）')
              .height(64)
              .backgroundColor(SURFACE)
              .fontColor(INK)
              .placeholderColor(MUTED)
              .fontSize(32)
              .borderRadius(14)
              .enabled(!this.saving)
              .onChange((value: string) => {
                this.amount = value;
                this.error = '';
              })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('分类').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
              ForEach(this.categories.filter((category: Category) => category.kind === this.kind),
                (category: Category) => {
                  EntryOption({
                    label: category.name, controlId: 'entry_category_' + category.id,
                    selected: this.categoryId === category.id, disabled: this.saving,
                    onSelect: () => { this.categoryId = category.id; }
                  })
                }, (category: Category) => category.id.toString())
            }
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('账户').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
              ForEach(this.accounts, (account: Account) => {
                EntryOption({
                  label: account.name, controlId: 'entry_account_' + account.id,
                  selected: this.accountId === account.id, disabled: this.saving,
                  onSelect: () => { this.accountId = account.id; }
                })
              }, (account: Account) => account.id.toString())
            }
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('日期').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            EntryOption({
              label: dateKey(this.date), controlId: 'entry_date', disabled: this.saving,
              onSelect: () => this.chooseDate()
            })
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('备注（选填）').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            TextInput({ text: this.remark, placeholder: '记录这笔账单的用途' })
              .id('entry_remark')
              .accessibilityText('备注')
              .height(48)
              .backgroundColor(SURFACE)
              .fontColor(INK)
              .placeholderColor(MUTED)
              .borderRadius(12)
              .enabled(!this.saving)
              .onChange((value: string) => { this.remark = value; })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          if (this.error) {
            Text(this.error)
              .id('entry_error')
              .fontSize(14)
              .fontColor(ERROR)
          }

          Button(this.saving ? '保存中…' : '保存账单', { type: ButtonType.Normal })
            .id('entry_save')
            .width('100%')
            .height(48)
            .borderRadius(14)
            .backgroundColor(ACCENT_SURFACE)
            .fontColor(ACCENT)
            .fontWeight(FontWeight.Medium)
            .enabled(!this.saving)
            .onClick(() => { void this.submit(); })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ top: 16, right: 24, bottom: 24, left: 24 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title('新增账单')
    .backgroundColor(CANVAS)
    .onBackPressed(() => this.saving)
  }
}
