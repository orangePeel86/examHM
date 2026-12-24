import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { Logger } from '../common/Logger';

const STORE_NAME: string = 'seatradar_store';
const KEY_ONBOARDED: string = 'onboarded';

/** 极轻量的本地配置：目前只存「引导页看过没」 */
export class AppPrefs {
  static async isOnboarded(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const pref: dataPreferences.Preferences = await dataPreferences.getPreferences(context, STORE_NAME);
      const value: dataPreferences.ValueType = await pref.get(KEY_ONBOARDED, false);
      return value === true;
    } catch (err) {
      Logger.error('AppPrefs', `读取引导标记失败：${JSON.stringify(err)}`);
      return false;
    }
  }

  static async markOnboarded(context: common.UIAbilityContext): Promise<void> {
    try {
      const pref: dataPreferences.Preferences = await dataPreferences.getPreferences(context, STORE_NAME);
      await pref.put(KEY_ONBOARDED, true);
      await pref.flush();
    } catch (err) {
      Logger.error('AppPrefs', `写入引导标记失败：${JSON.stringify(err)}`);
    }
  }
}
