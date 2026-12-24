import notificationManager from '@ohos.notificationManager';
import { Room } from '../model/Models';
import { Constants } from '../common/Constants';
import { Logger } from '../common/Logger';

/**
 * 系统能力：通知。
 * 权限申请只走系统弹窗一次；被拒绝后不再骚扰用户，改由 UI 提供"去设置"入口。
 * deliveryTime 用于定时展示（到点才弹出），避免自己维护 setTimeout 造成页面销毁后回调泄漏。
 */
export class NotificationService {
  static async isEnabled(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (err) {
      Logger.error('Notification', `查询通知状态失败：${JSON.stringify(err)}`);
      return false;
    }
  }

  static async requestPermission(): Promise<boolean> {
    try {
      if (await NotificationService.isEnabled()) {
        return true;
      }
      await notificationManager.requestEnableNotification();
      return await NotificationService.isEnabled();
    } catch (err) {
      Logger.warn('Notification', `授权未通过：${JSON.stringify(err)}`);
      return false;
    }
  }

  /** 到点提醒。rooms 用于在通知正文里直接告诉用户"去哪" */
  static async scheduleReminder(minutes: number, rooms: Room[]): Promise<boolean> {
    const granted: boolean = await NotificationService.requestPermission();
    if (!granted) {
      return false;
    }
    const place: string = rooms.length > 0
      ? `最近空教室：${rooms[0].building} ${rooms[0].roomNo}，剩 ${rooms[0].freeSeats} 座`
      : '教学楼已满座，建议去图书馆';

    const request: notificationManager.NotificationRequest = {
      id: Constants.REMINDER_NOTIFICATION_ID,
      deliveryTime: Date.now() + minutes * 60 * 1000,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: '该换教室了',
          text: place,
          additionalText: '空座雷达'
        }
      }
    };

    try {
      await notificationManager.publish(request);
      Logger.info('Notification', `已设置 ${minutes} 分钟后的提醒`);
      return true;
    } catch (err) {
      Logger.error('Notification', `发布失败：${JSON.stringify(err)}`);
      return false;
    }
  }

  /** 页面销毁时清理未展示的通知，避免留下过期提醒 */
  static async cancelReminder(): Promise<void> {
    try {
      await notificationManager.cancel(Constants.REMINDER_NOTIFICATION_ID);
    } catch (err) {
      Logger.warn('Notification', `取消失败：${JSON.stringify(err)}`);
    }
  }
}
