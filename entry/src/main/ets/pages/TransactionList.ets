import { Account, Category, EntryKind, LedgerEntry } from '../model/Ledger';
import { EntryFilters, entryMonths, filterEntries } from '../service/EntryFilters';
import { formatFen } from '../service/LedgerRules';

const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');

const KINDS: (EntryKind | undefined)[] = [undefined, EntryKind.Expense, EntryKind.Income];
const KIND_OPTIONS: SelectOption[] = [{ value: '全部类型' }, { value: '支出' }, { value: '收入' }];

@Component
export struct TransactionList {
  @Prop entries: LedgerEntry[] = [];
  @Prop accounts: Account[] = [];
  @Prop categories: Category[] = [];
  @Link filters: EntryFilters;
  onOpen: (id: number) => void = () => {};

  private hasActiveFilters(): boolean {
    return this.filters.month !== '' || this.filters.kind !== undefined || this.filters.categoryId !== 0 ||
      this.filters.keyword.length > 0;
  }

  private categoryLabel(category: Category): string {
    if (this.filters.kind !== undefined ||
      !this.categories.some((other: Category) => other.id !== category.id && other.name === category.name)) {
      return category.name;
    }
    return category.name + (category.kind === EntryKind.Income ? '（收入）' : '（支出）');
  }

  private chooseKind(index: number): void {
    this.filters.kind = KINDS[index];
    if (this.filters.kind !== undefined && this.filters.categoryId !== 0 &&
      this.categories.find((category: Category) => category.id === this.filters.categoryId)?.kind !== this.filters.kind) {
      this.filters.categoryId = 0;
    }
  }

  private visibleCategories(): Category[] {
    return this.categories.filter((category: Category) =>
      this.filters.kind === undefined || category.kind === this.filters.kind);
  }

  private visibleEntries(): LedgerEntry[] {
    return filterEntries(this.entries, this.categories, this.filters);
  }

  @Builder
  monthFilter() {
    Select([{ value: '全部月份' } as SelectOption].concat(entryMonths(this.entries).map((month: string): SelectOption =>
      ({ value: month }))))
      .id('ledger_filter_month')
      .selected(entryMonths(this.entries).indexOf(this.filters.month) + 1)
      .value(this.filters.month || '月份')
      .font({ size: 14 })
      .fontColor(INK)
      .backgroundColor(this.filters.month ? ACCENT_SURFACE : SURFACE)
      .height(44)
      .layoutWeight(1.15)
      .accessibilityDescription('按月份筛选')
      .onSelect((index: number) => { this.filters.month = entryMonths(this.entries)[index - 1] ?? ''; })
  }

  @Builder
  categoryFilter() {
    Select([{ value: '全部分类' } as SelectOption].concat(this.visibleCategories().map((category: Category): SelectOption =>
      ({ value: this.categoryLabel(category) }))))
      .id('ledger_filter_category')
      .selected(this.visibleCategories().findIndex((category: Category) => category.id === this.filters.categoryId) + 1)
      .value(this.categories.find((category: Category) => category.id === this.filters.categoryId)?.name ?? '分类')
      .font({ size: 14 })
      .fontColor(INK)
      .backgroundColor(this.filters.categoryId ? ACCENT_SURFACE : SURFACE)
      .height(44)
      .layoutWeight(1)
      .accessibilityDescription('按分类筛选')
      .onSelect((index: number) => { this.filters.categoryId = this.visibleCategories()[index - 1]?.id ?? 0; })
  }

  @Builder
  transactionRow(entry: LedgerEntry) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 10 }) {
        Column({ space: 4 }) {
          Text(this.categories.find((category: Category) => category.id === entry.categoryId)?.name ?? '其他分类')
            .fontSize(17).fontWeight(FontWeight.Medium).fontColor(INK)
          Text(entry.occurredOn + '  ' +
            (this.accounts.find((account: Account) => account.id === entry.accountId)?.name ?? '未知账户'))
            .fontSize(13).fontColor(MUTED)
          if (entry.remark) {
            Text(entry.remark).fontSize(14).fontColor(MUTED).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text((entry.kind === EntryKind.Income ? '+' : '−') + formatFen(entry.amountFen))
          .fontSize(16).fontWeight(FontWeight.Medium).fontColor(entry.kind === EntryKind.Income ? ACCENT : INK)
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(13).fontColor([MUTED]).accessibilityLevel('no')
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .padding(0)
    .borderRadius(14)
    .backgroundColor(SURFACE)
    .id('ledger_entry_' + entry.id)
    .accessibilityDescription('查看账单详情')
    .onClick(() => this.onOpen(entry.id))
  }

  @Builder
  results() {
    Row() {
      Text(this.visibleEntries().length + ' 笔账单').id('ledger_result_count').fontSize(14).fontColor(MUTED)
      if (this.hasActiveFilters()) {
        Blank()
        Button('清除筛选', { type: ButtonType.Normal })
          .id('ledger_filter_reset')
          .height(44)
          .backgroundColor(Color.Transparent)
          .fontSize(14)
          .fontColor(ACCENT)
          .onClick(() => { this.filters = new EntryFilters(); })
      }
    }
    .width('100%')
    .height(44)

    if (this.visibleEntries().length > 0) {
      Column({ space: 10 }) {
        ForEach(this.visibleEntries(), (entry: LedgerEntry) => {
          this.transactionRow(entry)
        }, (entry: LedgerEntry) => entry.id.toString())
      }
      .width('100%')
    } else {
      Column({ space: 8 }) {
        Text('没有符合条件的账单').fontSize(17).fontWeight(FontWeight.Medium).fontColor(INK)
        Text('试试清除筛选或换个关键词。').fontSize(14).fontColor(MUTED).textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding(24)
      .borderRadius(14)
      .backgroundColor(SURFACE)
    }
  }

  build() {
    Column({ space: 8 }) {
      Search({ value: this.filters.keyword, placeholder: '搜索备注或分类' })
        .id('ledger_search')
        .width('100%')
        .height(48)
        .backgroundColor(SURFACE)
        .fontColor(INK)
        .placeholderColor(MUTED)
        .onChange((value: string) => { this.filters.keyword = value; })

      Row({ space: 8 }) {
        this.monthFilter()

        Select(KIND_OPTIONS)
          .id('ledger_filter_kind')
          .selected(KINDS.indexOf(this.filters.kind))
          .value(this.filters.kind === undefined ? '类型' : KIND_OPTIONS[KINDS.indexOf(this.filters.kind)].value)
          .font({ size: 14 })
          .fontColor(INK)
          .backgroundColor(this.filters.kind !== undefined ? ACCENT_SURFACE : SURFACE)
          .height(44)
          .layoutWeight(1)
          .accessibilityDescription('按收支类型筛选')
          .onSelect((index: number) => this.chooseKind(index))

        this.categoryFilter()
      }
      .width('100%')

      this.results()
    }
    .width('100%')
  }
}
