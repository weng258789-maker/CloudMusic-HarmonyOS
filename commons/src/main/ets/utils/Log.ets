import { hilog } from '@kit.PerformanceAnalysisKit';
export class Log {
  static info(tag: string, message: string): void { hilog.info(0x0001, 'CloudMusic.' + tag, '%{public}s', message); }
  static error(tag: string, message: string): void { hilog.error(0x0001, 'CloudMusic.' + tag, '%{public}s', message); }
}
