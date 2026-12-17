import { hilog } from '@kit.PerformanceAnalysisKit';
import { Account, Category, EntryKind, LedgerEntry } from '../model/Ledger';
import { LedgerRepository } from '../repository/LedgerRepository';
import { formatFen } from '../service/LedgerRules';

import { VoucherImage, VOUCHER_PREVIEW_ROUTE } from './VoucherPreview';

const CANVAS = $r('app.color.ledger_canvas');
const SURFACE = $r('app.color.ledger_surface');
const INK = $r('app.color.ledger_ink');
const MUTED = $r('app.color.ledger_muted');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');
const ERROR = $r('app.color.ledger_error');

@Component
export struct EntryDetail {
  @Prop accounts: Account[] = [];
  @Prop categories: Category[] = [];
  repository?: LedgerRepository;
  onEdit: (entry: LedgerEntry) => void = () => {};
  onDelete: (id: number) => Promise<void> = async () => {};
  @State private entry?: LedgerEntry = undefined;
  @State private loading: boolean = true;
  @State private failed: boolean = false;
  @State private deleting: boolean = false;
  @State private deleteError: string = '';
  private entryId: number = 0;
  private path?: NavPathStack;

  private async loadEntry(): Promise<void> {
    this.loading = true;
    this.failed = false;
    try {
      this.entry = await this.repository?.findById(this.entryId);
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to read entry: %{public}s', JSON.stringify(error));
      this.failed = true;
    } finally {
      this.loading = false;
    }
  }

  private confirmDelete(): void {
    this.getUIContext().showAlertDialog({
      title: '删除这笔账单？',
      message: '删除后无法恢复。',
      autoCancel: false,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认删除', fontColor: ERROR, action: () => { void this.deleteEntry(); } }
    });
  }

  private async deleteEntry(): Promise<void> {
    if (this.deleting) {
      return;
    }
    this.deleting = true;
    this.deleteError = '';
    try {
      await this.onDelete(this.entryId);
    } catch (error) {
      hilog.error(0x201, 'LifeLedger', 'Unable to delete entry: %{public}s', JSON.stringify(error));
      this.deleteError = '删除失败，请重试。';
    } finally {
      this.deleting = false;
    }
  }

  @Builder
  actions() {
    Row({ space: 12 }) {
      Button('编辑账单', { type: ButtonType.Normal })
        .id('detail_edit')
        .layoutWeight(1)
        .height(48)
        .borderRadius(14)
        .backgroundColor(ACCENT_SURFACE)
        .fontColor(ACCENT)
        .enabled(!this.deleting)
        .onClick(() => {
          if (this.entry) {
            this.onEdit(this.entry);
          }
        })
      Button(this.deleting ? '删除中…' : '删除账单', { type: ButtonType.Normal })
        .id('detail_delete')
        .layoutWeight(1)
        .height(48)
        .borderRadius(14)
        .backgroundColor(SURFACE)
        .fontColor(ERROR)
        .enabled(!this.deleting)
        .onClick(() => this.confirmDelete())
    }
    .width('100%')
    if (this.deleteError) {
      Text(this.deleteError).fontSize(14).fontColor(ERROR)
    }
  }

  @Builder
  field(label: string, value: () => string) {
    Column({ space: 6 }) {
      Text(label).fontSize(13).fontColor(MUTED)
      Text(value()).fontSize(16).fontColor(INK).width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  voucher() {
    Column({ space: 8 }) {
      Text('拍照凭证').fontSize(13).fontColor(MUTED)
      Button({ type: ButtonType.Normal }) {
        VoucherImage({ name: this.entry?.voucherName ?? '', controlId: 'detail_voucher_image' })
      }
      .id('detail_voucher_preview')
      .accessibilityText('查看账单凭证')
      .width('100%')
      .height(176)
      .padding(0)
      .borderRadius(12)
      .clip(true)
      .enabled(!this.deleting)
      .onClick(() => {
        const name = this.entry?.voucherName;
        if (name) {
          this.path?.pushPath({ name: VOUCHER_PREVIEW_ROUTE, param: name });
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  details() {
    Column({ space: 20 }) {
      Column({ space: 6 }) {
        Text(this.entry?.kind === EntryKind.Income ? '收入' : '支出').fontSize(15).fontColor(MUTED)
        Text((this.entry?.kind === EntryKind.Income ? '+' : '−') + formatFen(this.entry?.amountFen ?? 0))
          .id('detail_amount')
          .fontSize(34)
          .minFontSize(20)
          .maxFontSize(34)
          .maxLines(1)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.entry?.kind === EntryKind.Income ? ACCENT : INK)
          .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Divider().color(CANVAS)
      this.field('分类', () =>
        this.categories.find((category: Category) => category.id === this.entry?.categoryId)?.name ?? '其他分类')
      this.field('账户', () =>
        this.accounts.find((account: Account) => account.id === this.entry?.accountId)?.name ?? '未知账户')
      this.field('交易日期', () => this.entry?.occurredOn ?? '')
      this.field('备注', () => this.entry?.remark || '无备注')
      if (this.entry?.voucherName) {
        this.voucher()
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(20)
    .borderRadius(20)
    .backgroundColor(SURFACE)
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 12 }) {
          if (this.loading) {
            Text('正在读取账单…').fontSize(15).fontColor(MUTED)
          } else if (this.failed) {
            Text('无法读取这笔账单。').fontSize(15).fontColor(INK)
            Button('重试').onClick(() => { void this.loadEntry(); })
          } else if (this.entry) {
            this.details()
            this.actions()
          } else {
            Text('找不到这笔账单。').fontSize(15).fontColor(INK)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ top: 16, right: 24, bottom: 24, left: 24 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title('账单详情')
    .backgroundColor(CANVAS)
    .onReady((context: NavDestinationContext) => {
      this.path = context.pathStack;
      if (typeof context.pathInfo.param === 'number' && Number.isSafeInteger(context.pathInfo.param) &&
        context.pathInfo.param > 0) {
        this.entryId = context.pathInfo.param;
      } else {
        this.loading = false;
      }
    })
    .onShown(() => {
      if (this.entryId > 0) {
        this.deleteError = '';
        void this.loadEntry();
      }
    })
    .onBackPressed(() => this.deleting)
  }
}
