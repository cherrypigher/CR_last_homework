import { bundleManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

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

@Entry
@Component
struct Index {
  @State activeTab: number = LedgerTab.Home;
  @State versionName: string = '';

  aboutToAppear(): void {
    try {
      this.versionName = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)
        .versionName;
    } catch (error) {
      hilog.warn(0x201, 'LifeLedger', 'Unable to read the app version: %{public}s', JSON.stringify(error));
    }
  }

  @Builder
  tabItem(tab: LedgerTab, label: string, icon: Resource) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph(icon)
          .fontSize(22)
          .fontColor([this.activeTab === tab ? ACCENT : MUTED])
      }
      .width(52)
      .height(30)
      .borderRadius(15)
      .backgroundColor(this.activeTab === tab ? ACCENT_SURFACE : Color.Transparent)

      Text(label)
        .fontSize(12)
        .fontWeight(this.activeTab === tab ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.activeTab === tab ? ACCENT : MUTED)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityGroup(true)
    .accessibilityText(label)
  }

  @Builder
  homeSummary() {
    Column({ space: 12 }) {
      Text('账本总览').fontSize(15).fontColor('#B7D4E7')
      Text('暂无账单').fontSize(27).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
      Text('有账单后可查看余额和本月收支。').fontSize(14).fontColor('#D6E3EE')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(24)
    .borderRadius(20)
    .backgroundColor('#223754')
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
  tabPage(tab: LedgerTab, title: string) {
    Scroll() {
      Column({ space: 24 }) {
        Text(title)
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor(INK)
          .width('100%')

        if (tab === LedgerTab.Home) {
          this.homeSummary()
        } else if (tab === LedgerTab.Transactions) {
          this.emptyState('暂无交易记录', '已保存的收支会显示在这里。', $r('sys.symbol.list_bullet'))
        } else if (tab === LedgerTab.Statistics) {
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
    .height('100%')
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.activeTab }) {
      TabContent() {
        this.tabPage(LedgerTab.Home, '智账 LifeLedger')
      }.tabBar(this.tabItem(LedgerTab.Home, '首页', $r('sys.symbol.house')))

      TabContent() {
        this.tabPage(LedgerTab.Transactions, '明细')
      }.tabBar(this.tabItem(LedgerTab.Transactions, '明细', $r('sys.symbol.list_bullet')))

      TabContent() {
        this.tabPage(LedgerTab.Statistics, '统计')
      }.tabBar(this.tabItem(LedgerTab.Statistics, '统计', $r('sys.symbol.histogram')))

      TabContent() {
        this.tabPage(LedgerTab.Profile, '我的')
      }.tabBar(this.tabItem(LedgerTab.Profile, '我的', $r('sys.symbol.person')))
    }
    .width('100%')
    .height('100%')
    .scrollable(false)
    .barMode(BarMode.Fixed)
    .barHeight(62)
    .barBackgroundColor(SURFACE)
    .backgroundColor(CANVAS)
    .onChange((index: number) => {
      this.activeTab = index;
    })
  }
}
