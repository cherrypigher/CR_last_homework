import { bundleManager, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Account, Category, EntryDraft, EntryKind, LedgerEntry } from '../model/Ledger';
import { LedgerRepository } from '../repository/LedgerRepository';
import { formatFen } from '../service/LedgerRules';
import { EntryForm } from './EntryForm';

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
      this.repository = repository;
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to open the ledger: %{public}s', JSON.stringify(error));
      this.loadError = '无法打开本地账本。';
    } finally {
      this.loading = false;
    }
  }

  private openEntryForm(): void {
    if (this.repository && this.path.size() === 0) {
      this.path.pushPath({ name: NEW_ENTRY_ROUTE });
    }
  }

  private async saveEntry(draft: EntryDraft): Promise<void> {
    const repository = this.repository;
    if (!repository) {
      throw new Error('Ledger repository is unavailable.');
    }
    const saved = await repository.add(draft);
    this.entries = this.entries.concat(saved).sort((first: LedgerEntry, second: LedgerEntry) =>
      second.occurredOn.localeCompare(first.occurredOn) || second.id - first.id);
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
    .onClick(() => { this.activeTab = tab; })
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
  homeSummary() {
    Column({ space: 12 }) {
      Text('账本总览').fontSize(15).fontColor('#B7D4E7')
      Text(this.entries.length === 0 ? '暂无账单' : '已记录 ' + this.entries.length + ' 笔')
        .fontSize(27).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
      Text(this.entries.length === 0 ? '点下方「记账」，添加第一笔收支。' : '在明细中查看已保存的收支。')
        .fontSize(14).fontColor('#D6E3EE')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(24)
    .borderRadius(20)
    .backgroundColor('#223754')
  }

  @Builder
  transactionRow(entry: LedgerEntry) {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(this.categories.find((category: Category) => category.id === entry.categoryId)?.name ?? '其他分类')
          .fontSize(17).fontWeight(FontWeight.Medium).fontColor(INK)
        Text(entry.occurredOn + '  ' +
          (this.accounts.find((account: Account) => account.id === entry.accountId)?.name ?? '未知账户'))
          .fontSize(13).fontColor(MUTED)
        if (entry.remark) {
          Text(entry.remark).fontSize(14).fontColor(MUTED)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text((entry.kind === EntryKind.Income ? '+' : '−') + formatFen(entry.amountFen))
        .fontSize(16).fontWeight(FontWeight.Medium).fontColor(entry.kind === EntryKind.Income ? ACCENT : INK)
    }
    .width('100%')
    .padding(16)
    .borderRadius(14)
    .backgroundColor(SURFACE)
    .id('ledger_entry_' + entry.id)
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

        if ((this.activeTab === LedgerTab.Home || this.activeTab === LedgerTab.Transactions) && this.loading) {
          Text('正在打开账本…').fontSize(15).fontColor(MUTED)
        } else if ((this.activeTab === LedgerTab.Home || this.activeTab === LedgerTab.Transactions) && this.loadError) {
          Text(this.loadError).fontSize(15).fontColor(INK)
          Button('重试').onClick(() => { void this.loadLedger(); })
        } else if (this.activeTab === LedgerTab.Home) {
          this.homeSummary()
        } else if (this.activeTab === LedgerTab.Transactions) {
          if (this.entries.length === 0) {
            this.emptyState('暂无交易记录', '点下方「记账」，记录一笔收入或支出。', $r('sys.symbol.list_bullet'))
          } else {
            Column({ space: 10 }) {
              ForEach(this.entries, (entry: LedgerEntry) => {
                this.transactionRow(entry)
              }, (entry: LedgerEntry) => entry.id.toString())
            }
            .width('100%')
          }
        } else if (this.activeTab === LedgerTab.Statistics) {
          this.emptyState('暂无统计数据', '有支出记录后可查看分类占比。', $r('sys.symbol.histogram'))
        } else {
          this.profileSummary()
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
    if (name === NEW_ENTRY_ROUTE) {
      EntryForm({
        accounts: this.accounts,
        categories: this.categories,
        onSave: (draft: EntryDraft) => this.saveEntry(draft)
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
