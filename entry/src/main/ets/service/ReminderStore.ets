import { ReminderRecord } from '../model/Models';
import { AppPrefs } from './AppPrefs';
import { Logger } from '../common/Logger';

const KEY_REMINDERS: string = 'reminders2';
const SEP: string = '|';

/**
 * 提醒的本地台账：记下来 / 列表 / 取消，并落盘到 Preferences，杀掉 App 重进仍能看到。
 * 页面通过 AppStorage 的 reminderVersion 感知变化。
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
    AppStorage.setOrCreate<number>('reminderVersion', ReminderStore.items.length);
    ReminderStore.save();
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
    ReminderStore.save();
  }

  /** 按房间名去重 / 联动删除（同一间教室只留一条提醒） */
  static removeByLabel(label: string): number {
    const kept: ReminderRecord[] = [];
    let removed: number = 0;
    for (let i = 0; i < ReminderStore.items.length; i++) {
      const it: ReminderRecord = ReminderStore.items[i];
      if (it.roomLabel === label) {
        removed++;
      } else {
        kept.push(it);
      }
    }
    if (removed > 0) {
      ReminderStore.items = kept;
      AppStorage.setOrCreate<number>('reminderVersion', kept.length);
      ReminderStore.save();
    }
    return removed;
  }

  static clear(): void {
    ReminderStore.items = [];
    ReminderStore.save();
  }

  static count(): number {
    return ReminderStore.items.length;
  }

  /** 启动时从本地存储恢复 */
  static async load(): Promise<void> {
    const text: string = await AppPrefs.read(KEY_REMINDERS);
    if (text.length === 0) {
      return;
    }
    const items: ReminderRecord[] = [];
    const lines: string[] = text.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const parts: string[] = lines[i].split(SEP);
      if (parts.length < 5) {
        continue;
      }
      items.push({
        id: parts[0],
        roomLabel: parts[1],
        minutes: Number(parts[2]),
        createdAt: Number(parts[3]),
        note: parts[4]
      });
    }
    ReminderStore.items = items;
    AppStorage.setOrCreate<number>('reminderVersion', items.length);
    Logger.info('ReminderStore', `恢复提醒 ${items.length} 条`);
  }

  private static save(): void {
    const lines: string[] = [];
    for (let i = 0; i < ReminderStore.items.length; i++) {
      const it: ReminderRecord = ReminderStore.items[i];
      lines.push(`${it.id}${SEP}${it.roomLabel}${SEP}${it.minutes}${SEP}${it.createdAt}${SEP}${it.note}`);
    }
    AppPrefs.write(KEY_REMINDERS, lines.join('\n')).catch((err: Object) => {
      Logger.error('ReminderStore', `保存提醒失败：${JSON.stringify(err)}`);
    });
  }
}
