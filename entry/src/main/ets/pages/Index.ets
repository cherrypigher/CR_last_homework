import { bundleManager, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Account, Category, EntryDraft, LedgerEntry, MonthlyBudget } from '../model/Ledger';
import { LedgerRepository } from '../repository/LedgerRepository';
import { EntryFilters, hasEntryFilters } from '../service/EntryFilters';
import { summarizeLedger } from '../service/LedgerOverview';
import { dateKey } from '../service/LedgerRules';
import { summarizeMonth } from '../service/MonthlyStatistics';
import { BudgetPage } from './BudgetPage';
import { EntryDetail } from './EntryDetail';
import { EntryForm } from './EntryForm';
import { LedgerHome } from './LedgerHome';
import { LedgerStatistics } from './LedgerStatistics';
import { TransactionList } from './TransactionList';
import { VoucherCamera, VOUCHER_CAMERA_ROUTE } from './VoucherCamera';
import { VoucherPreview, VOUCHER_PREVIEW_ROUTE } from './VoucherPreview';

enum LedgerTab {
  Home,
  Transactions,
  Statistics,
  Profile
}

const CANVAS = $r('app.color.ledger_canvas');
const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');
const TAB_TITLES: string[] = ['智账 LifeLedger', '明细', '统计', '我的'];
const NEW_ENTRY_ROUTE = 'new-entry';
const ENTRY_DETAIL_ROUTE = 'entry-detail';
const EDIT_ENTRY_ROUTE = 'edit-entry';
const BUDGET_ROUTE = 'budget';

@Entry
@Component
struct Index {
  @State activeTab: number = LedgerTab.Home;
  @State versionName: string = '';
  @State private loading: boolean = true;
  @State private loadError: string = '';
  @State private accounts: Account[] = [];
  @State private categories: Category[] = [];
  @State private entries: LedgerEntry[] = [];
  @State private budgets: MonthlyBudget[] = [];
  @State private currentMonth: string = dateKey(new Date()).slice(0, 7);
  @State private statisticsMonth: string = '';
  @State private filters: EntryFilters = new EntryFilters();
  private repository?: LedgerRepository;
  private path: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    try {
      this.versionName = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)
        .versionName;
    } catch (error) {
      hilog.warn(0x201, 'LifeLedger', 'Unable to read the app version: %{public}s', JSON.stringify(error));
    }
    void this.loadLedger();
  }

  onPageShow(): void {
    this.updateCurrentMonth();
  }

  private updateCurrentMonth(): void {
    this.currentMonth = dateKey(new Date()).slice(0, 7);
  }

  private async loadLedger(): Promise<void> {
    this.loading = true;
    this.loadError = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const repository = await LedgerRepository.open(context);
      const snapshot = await repository.read();
      this.accounts = snapshot.accounts;
      this.categories = snapshot.categories;
      this.entries = snapshot.entries;
      this.budgets = snapshot.budgets;
      this.repository = repository;
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to open the ledger: %{public}s', JSON.stringify(error));
      this.loadError = '无法打开本地账本。';
    } finally {
      this.loading = false;
    }
  }

  private openBudget(): void {
    if (this.repository && this.path.size() === 0) {
      this.updateCurrentMonth();
      this.path.pushPath({ name: BUDGET_ROUTE });
    }
  }

  private async saveBudget(budget: MonthlyBudget): Promise<void> {
    const repository = this.repository;
    if (!repository) {
      throw new Error('Ledger repository is unavailable.');
    }
    await repository.saveBudget(budget);
    this.budgets = this.budgets.filter((item: MonthlyBudget) => item.month !== budget.month).concat(budget);
  }

  private openEntryForm(): void {
    if (this.repository && this.path.size() === 0) {
      this.path.pushPath({ name: NEW_ENTRY_ROUTE });
    }
  }

  private openEntryDetail(id: number): void {
    if (this.repository && this.path.size() === 0) {
      this.path.pushPath({ name: ENTRY_DETAIL_ROUTE, param: id });
    }
  }

  private openEditForm(entry: LedgerEntry): void {
    if (this.path.size() === 1) {
      this.path.pushPath({ name: EDIT_ENTRY_ROUTE, param: entry });
    }
  }

  private async saveEntry(draft: EntryDraft, id?: number): Promise<void> {
    const repository = this.repository;
    if (!repository) {
      throw new Error('Ledger repository is unavailable.');
    }
    const saved = id === undefined ? await repository.add(draft) : await repository.update(id, draft);
    const remaining = id === undefined ? this.entries : this.entries.filter((entry: LedgerEntry) => entry.id !== id);
    this.entries = remaining.concat(saved).sort((first: LedgerEntry, second: LedgerEntry) =>
      second.occurredOn.localeCompare(first.occurredOn) || second.id - first.id);
    this.updateCurrentMonth();
  }

  private async deleteEntry(id: number): Promise<void> {
    const repository = this.repository;
    if (!repository) {
      throw new Error('Ledger repository is unavailable.');
    }
    await repository.remove(id);
    this.entries = this.entries.filter((entry: LedgerEntry) => entry.id !== id);
    this.updateCurrentMonth();
    this.path.pop();
  }

  @Builder
  tabItem(tab: LedgerTab, label: string, icon: Resource) {
    Button({ type: ButtonType.Normal, stateEffect: false }) {
      Column({ space: 3 }) {
        Stack({ alignContent: Alignment.Center }) {
          SymbolGlyph(icon)
            .fontSize(22)
            .fontColor([this.activeTab === tab ? ACCENT : MUTED])
        }
        .width(46)
        .height(30)
        .borderRadius(15)
        .backgroundColor(this.activeTab === tab ? ACCENT_SURFACE : Color.Transparent)

        Text(label)
          .fontSize(12)
          .fontWeight(this.activeTab === tab ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.activeTab === tab ? ACCENT : MUTED)
      }
    }
    .id('ledger_tab_' + tab)
    .layoutWeight(1)
    .height(62)
    .padding(0)
    .backgroundColor(Color.Transparent)
    .accessibilityText(label)
    .accessibilitySelected(this.activeTab === tab)
    .onClick(() => {
      this.updateCurrentMonth();
      this.activeTab = tab;
    })
  }

  @Builder
  newEntryButton() {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 3 }) {
        Stack({ alignContent: Alignment.Center }) {
          SymbolGlyph($r('sys.symbol.plus')).fontSize(23).fontColor([ACCENT])
        }
        .width(42)
        .height(34)
        .borderRadius(14)
        .backgroundColor(ACCENT_SURFACE)

        Text('记账').fontSize(12).fontWeight(FontWeight.Medium).fontColor(ACCENT)
      }
    }
    .id('accounting_add')
    .layoutWeight(1)
    .height(62)
    .padding(0)
    .backgroundColor(Color.Transparent)
    .accessibilityText('新增账单')
    .enabled(!this.loading && this.loadError === '')
    .onClick(() => this.openEntryForm())
  }

  @Builder
  emptyState(message: string, detail: string, icon: Resource) {
    Column({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph(icon).fontSize(26).fontColor([ACCENT])
      }
      .width(48)
      .height(48)
      .borderRadius(16)
      .backgroundColor(ACCENT_SURFACE)

      Text(message).fontSize(18).fontWeight(FontWeight.Medium).fontColor(INK)
      Text(detail).fontSize(14).fontColor(MUTED).textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ top: 34, bottom: 34, left: 20, right: 20 })
    .borderRadius(20)
    .backgroundColor(SURFACE)
  }

  @Builder
  profileSummary() {
    Row({ space: 12 }) {
      Image($r('app.media.lifeledger_icon'))
        .width(48)
        .height(48)
        .borderRadius(14)
        .accessibilityLevel('no')

      Column({ space: 4 }) {
        Text('智账 LifeLedger').fontSize(18).fontWeight(FontWeight.Medium).fontColor(INK)
        Text(this.versionName ? '版本 ' + this.versionName : '版本信息暂不可用').fontSize(14).fontColor(MUTED)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(20)
    .borderRadius(20)
    .backgroundColor(SURFACE)
  }

  @Builder
  tabPage() {
    Scroll() {
      Column({ space: 24 }) {
        Text(TAB_TITLES[this.activeTab])
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor(INK)
          .width('100%')

        if (this.activeTab !== LedgerTab.Profile && this.loading) {
          Text('正在打开账本…').fontSize(15).fontColor(MUTED)
        } else if (this.activeTab !== LedgerTab.Profile && this.loadError) {
          Text(this.loadError).fontSize(15).fontColor(INK)
          Button('重试').onClick(() => { void this.loadLedger(); })
        } else if (this.activeTab === LedgerTab.Home) {
          LedgerHome({
            overview: summarizeLedger(this.entries, this.currentMonth),
            month: this.currentMonth,
            accounts: this.accounts,
            categories: this.categories,
            budgetFen: this.budgets.find((budget: MonthlyBudget) => budget.month === this.currentMonth)?.amountFen ?? 0,
            onOpenBudget: () => this.openBudget(),
            onOpen: (id: number) => this.openEntryDetail(id)
          })
        } else if (this.activeTab === LedgerTab.Transactions) {
          if (this.entries.length === 0 && !hasEntryFilters(this.filters)) {
            this.emptyState('暂无交易记录', '点下方「记账」，记录一笔收入或支出。', $r('sys.symbol.list_bullet'))
          } else {
            TransactionList({
              entries: this.entries,
              accounts: this.accounts,
              categories: this.categories,
              filters: this.filters,
              onOpen: (id: number) => this.openEntryDetail(id)
            })
          }
        } else if (this.activeTab === LedgerTab.Statistics) {
          LedgerStatistics({
            month: this.statisticsMonth || this.currentMonth,
            summary: summarizeMonth(this.entries, this.statisticsMonth || this.currentMonth),
            categories: this.categories,
            onMonthChange: (month: string) => { this.statisticsMonth = month; }
          })
        } else {
          this.profileSummary()
          Button('管理预算', { type: ButtonType.Normal })
            .id('profile_open_budget')
            .width('100%')
            .height(48)
            .borderRadius(14)
            .fontColor(ACCENT)
            .backgroundColor(ACCENT_SURFACE)
            .enabled(!this.loading && this.loadError === '')
            .onClick(() => this.openBudget())
        }
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 26, bottom: 24 })
    }
    .align(Alignment.Top)
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  destination(name: string) {
    if (name === NEW_ENTRY_ROUTE || name === EDIT_ENTRY_ROUTE) {
      EntryForm({
        accounts: this.accounts,
        categories: this.categories,
        editing: name === EDIT_ENTRY_ROUTE,
        onSave: (draft: EntryDraft, id?: number) => this.saveEntry(draft, id)
      })
    } else if (name === VOUCHER_CAMERA_ROUTE) {
      VoucherCamera()
    } else if (name === VOUCHER_PREVIEW_ROUTE) {
      VoucherPreview()
    } else if (name === BUDGET_ROUTE) {
      BudgetPage({
        initialMonth: this.currentMonth,
        budgets: this.budgets,
        entries: this.entries,
        onSave: (budget: MonthlyBudget) => this.saveBudget(budget)
      })
    } else if (name === ENTRY_DETAIL_ROUTE) {
      EntryDetail({
        accounts: this.accounts,
        categories: this.categories,
        repository: this.repository,
        onEdit: (entry: LedgerEntry) => this.openEditForm(entry),
        onDelete: (id: number) => this.deleteEntry(id)
      })
    }
  }

  build() {
    Navigation(this.path) {
      Column() {
        this.tabPage()
        Row() {
          this.tabItem(LedgerTab.Home, '首页', $r('sys.symbol.house'))
          this.tabItem(LedgerTab.Transactions, '明细', $r('sys.symbol.list_bullet'))
          this.newEntryButton()
          this.tabItem(LedgerTab.Statistics, '统计', $r('sys.symbol.histogram'))
          this.tabItem(LedgerTab.Profile, '我的', $r('sys.symbol.person'))
        }
        .width('100%')
        .backgroundColor(SURFACE)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(CANVAS)
    }
    .width('100%')
    .height('100%')
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.destination)
  }
}
