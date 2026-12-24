import { Reservation } from '../model/Models';
import { AppPrefs } from './AppPrefs';
import { Logger } from '../common/Logger';

const KEY_RESERVATIONS: string = 'reservations2';
const SEP: string = '|';

/**
 * 我的占座台账：让"约座"真的落到一个座位上。
 * 座位图显示「我的座」（深绿）、剩座减 1、卡片同步，并且写进 Preferences——杀掉 App 重进也还在。
 */
export class ReservationStore {
  private static items: Reservation[] = [];
  private static seq: number = 0;

  static list(): Reservation[] {
    return ReservationStore.items;
  }

  static count(): number {
    return ReservationStore.items.length;
  }

  static countFor(roomId: string): number {
    let n: number = 0;
    for (let i = 0; i < ReservationStore.items.length; i++) {
      if (ReservationStore.items[i].roomId === roomId) {
        n++;
      }
    }
    return n;
  }

  static has(roomId: string, seatId: string): boolean {
    for (let i = 0; i < ReservationStore.items.length; i++) {
      const it: Reservation = ReservationStore.items[i];
      if (it.roomId === roomId && it.seatId === seatId) {
        return true;
      }
    }
    return false;
  }

  /** 同一间教室只留一个座位：新占的会顶掉旧的 */
  static add(roomId: string, seatId: string, label: string): Reservation {
    ReservationStore.removeRoom(roomId);
    ReservationStore.seq = ReservationStore.seq + 1;
    const item: Reservation = {
      id: `rsv-${ReservationStore.seq}`,
      roomId: roomId,
      seatId: seatId,
      label: label,
      createdAt: Date.now()
    };
    ReservationStore.items.push(item);
    AppStorage.setOrCreate<number>('reservationVersion', ReservationStore.items.length);
    ReservationStore.save();
    return item;
  }

  static removeRoom(roomId: string): void {
    const kept: Reservation[] = [];
    for (let i = 0; i < ReservationStore.items.length; i++) {
      if (ReservationStore.items[i].roomId !== roomId) {
        kept.push(ReservationStore.items[i]);
      }
    }
    ReservationStore.items = kept;
  }

  static remove(roomId: string): void {
    ReservationStore.removeRoom(roomId);
    AppStorage.setOrCreate<number>('reservationVersion', ReservationStore.items.length);
    ReservationStore.save();
  }

  /** 按「3号楼 302 」这种前缀删除（取消提醒时联动释放座位） */
  static removeByLabelPrefix(prefix: string): void {
    const kept: Reservation[] = [];
    for (let i = 0; i < ReservationStore.items.length; i++) {
      const it: Reservation = ReservationStore.items[i];
      if (!(it.label === prefix || it.label.indexOf(prefix + ' ') === 0)) {
        kept.push(it);
      }
    }
    if (kept.length !== ReservationStore.items.length) {
      ReservationStore.items = kept;
      AppStorage.setOrCreate<number>('reservationVersion', kept.length);
      ReservationStore.save();
    }
  }

  /** 占座记录里的房间名（「3号楼 302 1-6」->「3号楼 302」） */
  static roomLabelOf(roomId: string): string {
    for (let i = 0; i < ReservationStore.items.length; i++) {
      const it: Reservation = ReservationStore.items[i];
      if (it.roomId === roomId) {
        const idx: number = it.label.lastIndexOf(' ');
        return idx > 0 ? it.label.substring(0, idx) : it.label;
      }
    }
    return '';
  }

  static clear(): void {
    ReservationStore.items = [];
    AppStorage.setOrCreate<number>('reservationVersion', 0);
    ReservationStore.save();
  }

  /** 启动时从本地存储恢复 */
  static async load(): Promise<void> {
    const text: string = await AppPrefs.read(KEY_RESERVATIONS);
    if (text.length === 0) {
      return;
    }
    const items: Reservation[] = [];
    const lines: string[] = text.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const parts: string[] = lines[i].split(SEP);
      if (parts.length < 4) {
        continue;
      }
      items.push({
        id: `rsv-${i + 1}`,
        roomId: parts[0],
        seatId: parts[1],
        label: parts[2],
        createdAt: Number(parts[3])
      });
    }
    ReservationStore.items = items;
    ReservationStore.seq = items.length;
    AppStorage.setOrCreate<number>('reservationVersion', items.length);
    Logger.info('ReservationStore', `恢复占座 ${items.length} 条`);
  }

  private static save(): void {
    const lines: string[] = [];
    for (let i = 0; i < ReservationStore.items.length; i++) {
      const it: Reservation = ReservationStore.items[i];
      lines.push(`${it.roomId}${SEP}${it.seatId}${SEP}${it.label}${SEP}${it.createdAt}`);
    }
    AppPrefs.write(KEY_RESERVATIONS, lines.join('\n')).catch((err: Object) => {
      Logger.error('ReservationStore', `保存占座失败：${JSON.stringify(err)}`);
    });
  }
}
