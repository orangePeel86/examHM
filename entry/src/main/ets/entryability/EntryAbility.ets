import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { BusinessError } from '@ohos.base';
import { Logger } from '../common/Logger';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Logger.info('EntryAbility', 'onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Onboarding', (err: BusinessError) => {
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
