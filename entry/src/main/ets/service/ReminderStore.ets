import { ReminderRecord } from '../model/Models';

/**
 * 提醒的本地台账。
 * 只负责"记下来 / 列表 / 取消"，不碰系统通知（发通知是 NotificationService 的事）。
 * 页面通过 AppStorage 的 reminderVersion 感知变化，避免把数组塞进 @State 里做深拷贝。
 */
export class ReminderStore {
  private static items: ReminderRecord[] = [];
  private static seq: number = 0;

  static list(): ReminderRecord[] {
    return ReminderStore.items;
  }

  static add(roomLabel: string, minutes: number, note: string): ReminderRecord {
    ReminderStore.seq++;
    const record: ReminderRecord = {
      id: `r_${Date.now()}_${ReminderStore.seq}`,
      roomLabel: roomLabel,
      minutes: minutes,
      note: note,
      createdAt: Date.now()
    };
    ReminderStore.items.unshift(record);
    return record;
  }

  static remove(id: string): void {
    const kept: ReminderRecord[] = [];
    for (const item of ReminderStore.items) {
      if (item.id !== id) {
        kept.push(item);
      }
    }
    ReminderStore.items = kept;
  }

  static clear(): void {
    ReminderStore.items = [];
  }

  static count(): number {
    return ReminderStore.items.length;
  }
}
