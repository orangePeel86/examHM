import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { Logger } from '../common/Logger';

const STORE_NAME: string = 'seatradar_store';
const KEY_ONBOARDED: string = 'onboarded';

/**
 * 极轻量的本地存储：引导标记 + 提醒台账 + 占座台账。
 * 用 Preferences（键值对）存字符串，App 杀掉重进也能读回来。
 */
export class AppPrefs {
  private static pref: dataPreferences.Preferences | null = null;

  static async init(context: common.UIAbilityContext): Promise<void> {
    if (AppPrefs.pref !== null) {
      return;
    }
    try {
      AppPrefs.pref = await dataPreferences.getPreferences(context, STORE_NAME);
    } catch (err) {
      Logger.error('AppPrefs', `打开本地存储失败：${JSON.stringify(err)}`);
    }
  }

  static async isOnboarded(context: common.UIAbilityContext): Promise<boolean> {
    try {
      await AppPrefs.init(context);
      if (AppPrefs.pref === null) {
        return false;
      }
      const value: dataPreferences.ValueType = await AppPrefs.pref.get(KEY_ONBOARDED, false);
      return value === true;
    } catch (err) {
      Logger.error('AppPrefs', `读取引导标记失败：${JSON.stringify(err)}`);
      return false;
    }
  }

  static async markOnboarded(context: common.UIAbilityContext): Promise<void> {
    try {
      await AppPrefs.init(context);
      if (AppPrefs.pref === null) {
        return;
      }
      await AppPrefs.pref.put(KEY_ONBOARDED, true);
      await AppPrefs.pref.flush();
    } catch (err) {
      Logger.error('AppPrefs', `写入引导标记失败：${JSON.stringify(err)}`);
    }
  }

  static async read(key: string): Promise<string> {
    try {
      if (AppPrefs.pref === null) {
        return '';
      }
      const value: dataPreferences.ValueType = await AppPrefs.pref.get(key, '');
      if (typeof value === 'string') {
        return value as string;
      }
      return '';
    } catch (err) {
      Logger.error('AppPrefs', `读取 ${key} 失败：${JSON.stringify(err)}`);
      return '';
    }
  }

  static async write(key: string, value: string): Promise<void> {
    try {
      if (AppPrefs.pref === null) {
        return;
      }
      await AppPrefs.pref.put(key, value);
      await AppPrefs.pref.flush();
    } catch (err) {
      Logger.error('AppPrefs', `写入 ${key} 失败：${JSON.stringify(err)}`);
    }
  }
}
