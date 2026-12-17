import { common } from '@kit.AbilityKit';
import { camera } from '@kit.CameraKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { VoucherFiles } from '../service/VoucherFiles';

const CANVAS = $r('app.color.ledger_canvas');
const ACCENT = $r('app.color.ledger_accent');
const ACCENT_SURFACE = $r('app.color.ledger_accent_surface');
const MUTED = $r('app.color.ledger_muted');

export const VOUCHER_CAMERA_ROUTE = 'voucher-camera';

export interface VoucherCaptureRequest {
  onSaved: (name: string) => void;
}

@Component
export struct VoucherCamera {
  private path?: NavPathStack;
  private request?: VoucherCaptureRequest;
  @State private saving: boolean = false;
  @State private ready: boolean = false;
  @State private capturing: boolean = false;
  @State private previewImage: image.PixelMap | undefined = undefined;
  @State private message: string = '正在启动相机…';
  private bytes?: ArrayBuffer;
  private controller: XComponentController = new XComponentController();
  private input?: camera.CameraInput;
  private session?: camera.PhotoSession;
  private photo?: camera.PhotoOutput;
  private preview?: camera.PreviewOutput;
  private closing: boolean = false;
  private opening?: Promise<void>;
  private captureTimer: number = -1;

  private async start(surfaceId: string): Promise<void> {
    try {
      const manager = camera.getCameraManager(this.getUIContext().getHostContext() as common.UIAbilityContext);
      const devices = manager.getSupportedCameras();
      const back = devices.find((item) => item.cameraPosition === camera.CameraPosition.CAMERA_POSITION_BACK);
      const ordered = back ? [back, ...devices.filter((item) => item !== back)] : devices;
      const mode = camera.SceneMode.NORMAL_PHOTO;
      let device: camera.CameraDevice | undefined;
      let frame: camera.Profile | undefined;
      let still: camera.Profile | undefined;
      for (const candidate of ordered) {
        try {
          const capability = manager.getSupportedOutputCapability(candidate, mode);
          const previews = capability.previewProfiles;
          const jpegs = capability.photoProfiles.filter((profile) =>
            profile.format === camera.CameraFormat.CAMERA_FORMAT_JPEG);
          // DevEco 模拟器以 720p RGBA profile 创建输出，拍照回调返回 JPEG 数据。
          const rgba720 = capability.photoProfiles.find((profile) =>
            profile.format === camera.CameraFormat.CAMERA_FORMAT_RGBA_8888 &&
            profile.size.width === 1280 && profile.size.height === 720);
          const stillProfile = jpegs.find((profile) => profile.size.width >= 960 && profile.size.width <= 1920) ??
            jpegs[0] ?? rgba720;
          if (previews.length && stillProfile) {
            device = candidate;
            frame = previews.find((profile) => profile.size.width === 1280 && profile.size.height === 720) ?? previews[0];
            still = stillProfile;
            break;
          }
          hilog.info(0x201, 'LifeLedger', 'Camera profiles: preview=%{public}d, photo=%{public}s',
            previews.length, capability.photoProfiles.map((profile) => String(profile.format)).join(','));
        } catch (error) {
          hilog.warn(0x201, 'LifeLedger', 'Camera profile query failed: %{public}s', String(error));
        }
      }
      if (!device || !frame || !still) {
        throw new Error('设备没有可用的拍照配置');
      }
      this.input = manager.createCameraInput(device);
      await this.input.open();
      if (this.closing) {
        return;
      }
      this.preview = manager.createPreviewOutput(frame, surfaceId);
      this.photo = manager.createPhotoOutput(still);
      this.photo.on('photoAvailable', (error: BusinessError, shot: camera.Photo) => {
        if ((error && error.code !== 0) || !shot) {
          this.captureFailed();
          return;
        }
        void this.receive(shot);
      });
      this.session = manager.createSession<camera.PhotoSession>(mode);
      this.session.beginConfig();
      this.session.addInput(this.input);
      this.session.addOutput(this.preview);
      this.session.addOutput(this.photo);
      await this.session.commitConfig();
      if (this.closing) {
        return;
      }
      await this.session.start();
      if (!this.closing) {
        this.ready = true;
        this.message = '';
      }
    } catch (error) {
      hilog.warn(0x201, 'LifeLedger', 'Camera start failed: %{public}s', String(error));
      if (!this.closing) {
        this.message = '无法启动相机。返回后可继续记账。';
      }
      await this.releaseCamera();
    }
  }

  private async capture(): Promise<void> {
    if (!this.photo || !this.ready || this.capturing) {
      return;
    }
    this.capturing = true;
    this.message = '';
    clearTimeout(this.captureTimer);
    this.captureTimer = setTimeout(() => {
      // A late photo must never be picked up by a second capture request.
      this.ready = false;
      this.captureFailed();
      if (!this.closing) {
        this.message = '拍照超时。请返回后重新打开相机。';
      }
    }, 8000);
    try {
      await this.photo.capture();
    } catch (error) {
      this.captureFailed();
    }
  }

  private captureFailed(): void {
    clearTimeout(this.captureTimer);
    this.capturing = false;
    if (!this.closing) {
      this.message = '没能拍下照片。请重试，或返回继续记账。';
    }
  }

  private async receive(shot: camera.Photo): Promise<void> {
    clearTimeout(this.captureTimer);
    try {
      if (this.closing || !this.capturing) {
        return;
      }
      const component = await shot.main.getComponent(image.ComponentType.JPEG);
      const bytes = component.byteBuffer.slice(0);
      if (!this.closing && this.capturing) {
        const source = image.createImageSource(bytes);
        try {
          const preview = await source.createPixelMap();
          if (this.closing) {
            await preview.release();
            return;
          }
          this.bytes = bytes;
          this.previewImage = preview;
        } finally {
          await source.release();
        }
      }
    } catch (error) {
      this.captureFailed();
    } finally {
      try {
        await shot.release();
      } catch (error) {
        hilog.warn(0x201, 'LifeLedger', 'Photo release failed: %{public}s', String(error));
      } finally {
        this.capturing = false;
      }
    }
  }

  private async releaseCamera(): Promise<void> {
    const session = this.session;
    const preview = this.preview;
    const photo = this.photo;
    const input = this.input;
    this.session = undefined;
    this.preview = undefined;
    this.photo = undefined;
    this.input = undefined;
    try { await session?.stop(); } catch (error) {}
    try { await session?.release(); } catch (error) {}
    try { await preview?.release(); } catch (error) {}
    try { await photo?.release(); } catch (error) {}
    try { await input?.close(); } catch (error) {}
  }

  aboutToDisappear(): void {
    this.closing = true;
    clearTimeout(this.captureTimer);
    if (this.opening) {
      void this.opening.then(() => this.releaseCamera());
    }
    this.retake();
  }

  private async confirmPhoto(): Promise<void> {
    const bytes = this.bytes;
    const request = this.request;
    if (!bytes || !request || this.saving) {
      return;
    }
    this.saving = true;
    this.message = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const files = new VoucherFiles(context.filesDir);
      const name = await files.write(bytes);
      if (this.closing) {
        files.remove(name);
        return;
      }
      request.onSaved(name);
      this.path?.pop();
    } catch (error) {
      hilog.warn(0x201, 'LifeLedger', 'Unable to save voucher photo: %{public}s', String(error));
      if (!this.closing) {
        this.message = '凭证写入失败。可重试，或返回继续记账。';
      }
    } finally {
      this.saving = false;
    }
  }

  private retake(): void {
    const previous = this.previewImage;
    this.previewImage = undefined;
    this.bytes = undefined;
    if (previous) {
      void previous.release();
    }
    if (!this.closing) {
      this.message = '';
    }
  }

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Stack() {
          XComponent({ id: 'voucher_surface', type: XComponentType.SURFACE, controller: this.controller })
            .width('100%')
            .height('100%')
            .onLoad(() => {
              if (!this.opening) {
                this.opening = this.start(this.controller.getXComponentSurfaceId());
              }
            })
          if (this.previewImage) {
            Image(this.previewImage)
              .id('voucher_capture_preview')
              .accessibilityText('已拍摄的凭证')
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Contain)
              .backgroundColor(Color.Black)
          }
        }
        .width('100%')
        .layoutWeight(1)
        .clip(true)
        .borderRadius(16)
        .backgroundColor(Color.Black)

        if (this.message) {
          Text(this.message).id('voucher_camera_message').width('100%').fontSize(14).fontColor(MUTED)
        }

        Row({ space: 12 }) {
          Button(this.previewImage ? '重拍' : '返回')
            .id('voucher_retake_or_back')
            .layoutWeight(1)
            .height(48)
            .fontColor(ACCENT)
            .backgroundColor(ACCENT_SURFACE)
            .enabled(!this.saving)
            .onClick(() => {
              if (this.previewImage) {
                this.retake();
              } else {
                this.path?.pop();
              }
            })
          Button(this.saving ? '写入中…' : (this.previewImage ? '使用照片' : (this.capturing ? '正在拍摄…' : '拍照')))
            .id('voucher_shutter_or_use')
            .layoutWeight(1)
            .height(48)
            .fontColor(Color.White)
            .backgroundColor(ACCENT)
            .enabled(this.ready && !this.capturing && !this.saving)
            .onClick(() => {
              if (this.previewImage) {
                void this.confirmPhoto();
              } else {
                void this.capture();
              }
            })
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .padding(16)
    }
    .title('拍摄账单凭证')
    .backgroundColor(CANVAS)
    .onReady((context: NavDestinationContext) => {
      this.path = context.pathStack;
      this.request = context.pathInfo.param as VoucherCaptureRequest;
    })
    .onBackPressed(() => this.saving)
  }
}
