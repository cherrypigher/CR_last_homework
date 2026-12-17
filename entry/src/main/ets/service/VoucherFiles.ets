import { fileIo, fileUri } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const VOUCHER_NAME = /^voucher-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$/;

export class VoucherFiles {
  private directory: string;

  constructor(filesDir: string) {
    this.directory = filesDir + '/vouchers';
  }

  uri(name: string): string {
    return VOUCHER_NAME.test(name) ? fileUri.getUriFromPath(this.directory + '/' + name) : '';
  }

  async write(jpeg: ArrayBuffer): Promise<string> {
    if (jpeg.byteLength === 0) {
      throw new Error('Empty voucher photo.');
    }
    try {
      await fileIo.mkdir(this.directory);
    } catch (error) {
      // mkdir reports EEXIST even when the existing path is the correct directory.
      if ((error as BusinessError).code !== 13900015 || !(await fileIo.stat(this.directory)).isDirectory()) {
        throw new Error('Unable to open the voucher directory: ' + String(error));
      }
    }
    const name = 'voucher-' + util.generateRandomUUID() + '.jpg';
    const file = await fileIo.open(this.directory + '/' + name, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
    try {
      try {
        if (await fileIo.write(file.fd, jpeg) !== jpeg.byteLength) {
          throw new Error('Incomplete voucher photo write.');
        }
        await fileIo.fsync(file.fd);
      } finally {
        await fileIo.close(file);
      }
    } catch (error) {
      this.remove(name);
      throw new Error('Unable to write the voucher photo: ' + String(error));
    }
    return name;
  }

  remove(name: string): void {
    if (!VOUCHER_NAME.test(name)) {
      return;
    }
    try {
      fileIo.unlinkSync(this.directory + '/' + name);
    } catch (error) {
      hilog.warn(0x201, 'LifeLedger', 'Unable to remove a voucher photo: %{public}s', String(error));
    }
  }
}
