import { common } from '@kit.AbilityKit';
import { VoucherFiles } from '../service/VoucherFiles';

const CANVAS = $r('app.color.ledger_canvas');
const SURFACE = $r('app.color.ledger_surface');
const MUTED = $r('app.color.ledger_muted');

export const VOUCHER_PREVIEW_ROUTE = 'voucher-preview';

@Component
export struct VoucherImage {
  @Prop @Watch('resetError') name: string = '';
  @Prop controlId: string = '';
  @State private failed: boolean = false;

  private resetError(): void {
    this.failed = false;
  }

  private source(): string {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return new VoucherFiles(context.filesDir).uri(this.name);
  }

  build() {
    Stack() {
      if (this.failed || !this.source()) {
        Text('凭证照片无法读取')
          .id(this.controlId + '_error')
          .fontSize(14)
          .fontColor(MUTED)
      } else {
        Image(this.source())
          .id(this.controlId)
          .accessibilityText('账单凭证照片')
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
          .onError(() => { this.failed = true; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
  }
}

@Component
export struct VoucherPreview {
  @State private name: string = '';

  build() {
    NavDestination() {
      VoucherImage({ name: this.name, controlId: 'voucher_full_image' })
    }
    .title('账单凭证')
    .backgroundColor(CANVAS)
    .onReady((context: NavDestinationContext) => {
      if (typeof context.pathInfo.param === 'string') {
        this.name = context.pathInfo.param;
      }
    })
  }
}
