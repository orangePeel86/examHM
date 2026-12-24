import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { BusinessError } from '@ohos.base';
import { Logger } from '../common/Logger';
import { AppPrefs } from '../service/AppPrefs';
import { ReminderStore } from '../service/ReminderStore';
import { ReservationStore } from '../service/ReservationStore';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Logger.info('EntryAbility', 'onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.boot(windowStage).catch((err: Object) => {
      Logger.error('EntryAbility', `启动流程失败：${JSON.stringify(err)}`);
      windowStage.loadContent('pages/Onboarding', (e: BusinessError) => {
        if (e.code) {
          Logger.error('EntryAbility', `加载首页失败：${JSON.stringify(e)}`);
        }
      });
    });
  }

  /** 先恢复本地台账（提醒 / 占座），再按引导标记决定首屏 */
  private async boot(windowStage: window.WindowStage): Promise<void> {
    await AppPrefs.init(this.context);
    await ReminderStore.load();
    await ReservationStore.load();
    const done: boolean = await AppPrefs.isOnboarded(this.context);
    const page: string = done ? 'pages/Main' : 'pages/Onboarding';
    Logger.info('EntryAbility', `恢复台账 提醒${ReminderStore.count()}条/占座${ReservationStore.count()}条，引导已看过=${done}，首屏 ${page}`);
    windowStage.loadContent(page, (err: BusinessError) => {
      if (err.code) {
        Logger.error('EntryAbility', `加载首页失败：${JSON.stringify(err)}`);
        return;
      }
      Logger.info('EntryAbility', '首页加载完成');
    });
  }

  onWindowStageDestroy(): void {
    Logger.info('EntryAbility', 'onWindowStageDestroy');
  }

  onForeground(): void {
    Logger.info('EntryAbility', 'onForeground');
  }

  onBackground(): void {
    Logger.info('EntryAbility', 'onBackground');
  }

  onDestroy(): void {
    Logger.info('EntryAbility', 'onDestroy');
  }
}
