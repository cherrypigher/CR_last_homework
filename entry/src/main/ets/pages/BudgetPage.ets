import { hilog } from '@kit.PerformanceAnalysisKit';
import { LedgerEntry, MonthlyBudget } from '../model/Ledger';
import { editableAmount } from '../service/EntryFormRules';
import { parseFen } from '../service/LedgerRules';
import { budgetUsage } from '../service/MonthlyBudgetRules';
import { summarizeMonth } from '../service/MonthlyStatistics';
import { BudgetProgress } from './BudgetProgress';
import { MonthSelector } from './MonthSelector';

const CANVAS = $r('app.color.ledger_canvas');
const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');
const ERROR = $r('app.color.ledger_error');

@Component
export struct BudgetPage {
  @Require @Prop initialMonth: string;
  @Prop budgets: MonthlyBudget[] = [];
  @Prop entries: LedgerEntry[] = [];
  onSave: (budget: MonthlyBudget) => Promise<void> = async () => {};

  @State private month: string = '';
  @State private amount: string = '';
  @State private saving: boolean = false;
  @State private saved: boolean = false;
  @State private error: string = '';

  aboutToAppear(): void {
    this.changeMonth(this.initialMonth);
  }

  private savedAmount(month: string): number {
    return this.budgets.find((budget: MonthlyBudget) => budget.month === month)?.amountFen ?? 0;
  }

  private changeMonth(month: string): void {
    this.month = month;
    const amountFen = this.savedAmount(month);
    this.amount = amountFen > 0 ? editableAmount(amountFen) : '';
    this.saved = false;
    this.error = '';
  }

  private async submit(): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saved = false;
    const amountFen = parseFen(this.amount);
    if (!amountFen) {
      this.error = '请输入大于 0 且最多两位小数的金额。';
      return;
    }
    this.saving = true;
    this.error = '';
    try {
      await this.onSave({ month: this.month, amountFen });
      this.amount = editableAmount(amountFen);
      this.saved = true;
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to save monthly budget: %{public}s', JSON.stringify(error));
      this.error = '保存预算失败，请重试。';
    } finally {
      this.saving = false;
    }
  }

  @Builder
  budgetForm() {
    Column({ space: 12 }) {
      Text('总预算（元）').fontSize(16).fontWeight(FontWeight.Medium).fontColor(INK)
      TextInput({ text: this.amount, placeholder: '输入预算金额' })
        .id('budget_amount_input')
        .accessibilityText('总预算（元）')
        .type(InputType.NUMBER_DECIMAL)
        .width('100%')
        .height(52)
        .backgroundColor(CANVAS)
        .borderRadius(12)
        .fontSize(20)
        .fontColor(INK)
        .placeholderColor(MUTED)
        .enabled(!this.saving)
        .onChange((amount: string) => {
          if (amount !== this.amount) {
            this.amount = amount;
            this.saved = false;
            this.error = '';
          }
        })
      if (this.error) {
        Text(this.error).id('budget_error').fontSize(14).fontColor(ERROR)
      }
      if (this.saved) {
        Text('预算已保存').id('budget_saved').fontSize(14).fontColor(ACCENT)
      }
      Button(this.saving ? '保存中…' : '保存预算', { type: ButtonType.Normal })
        .id('budget_save')
        .width('100%')
        .height(48)
        .borderRadius(12)
        .backgroundColor(ACCENT_SURFACE)
        .fontColor(ACCENT)
        .fontWeight(FontWeight.Medium)
        .enabled(!this.saving)
        .onClick(() => { void this.submit(); })
    }
    .width('100%')
    .padding(18)
    .borderRadius(18)
    .backgroundColor(SURFACE)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 16 }) {
          MonthSelector({
            month: this.month,
            controlPrefix: 'budget',
            disabled: this.saving,
            onMonthChange: (month: string) => this.changeMonth(month)
          })
          Column() {
            BudgetProgress({
              controlPrefix: 'budget',
              usage: budgetUsage(this.savedAmount(this.month), summarizeMonth(this.entries, this.month).expenseFen)
            })
          }
          .width('100%')
          .padding(18)
          .borderRadius(18)
          .backgroundColor(SURFACE)
          this.budgetForm()
        }
        .width('100%')
        .padding({ top: 16, left: 24, right: 24, bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
    }
    .title('月度预算')
    .backgroundColor(CANVAS)
    .onBackPressed(() => this.saving)
  }
}
