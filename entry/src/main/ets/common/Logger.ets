import hilog from '@ohos.hilog';

/** 统一日志出口，避免散落 hilog 调用，也方便发版时整体收敛 */
export class Logger {
  private static readonly DOMAIN: number = 0x0001;
  private static readonly PREFIX: string = 'SeatRadar';

  static info(tag: string, message: string): void {
    hilog.info(Logger.DOMAIN, `${Logger.PREFIX}/${tag}`, '%{public}s', message);
  }

  static warn(tag: string, message: string): void {
    hilog.warn(Logger.DOMAIN, `${Logger.PREFIX}/${tag}`, '%{public}s', message);
  }

  static error(tag: string, message: string): void {
    hilog.error(Logger.DOMAIN, `${Logger.PREFIX}/${tag}`, '%{public}s', message);
  }
}
