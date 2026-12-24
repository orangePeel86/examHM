import { Reservation } from '../model/Models';

/**
 * 我的占座台账（进程内 + 页面间共享）。
 * 作用：让"约座"真的落到一个座位上——座位图变成「我的座」、剩座减 1、房间卡片同步，
 * 而不是只在聊天里回一句话。重启 App 会清空（未接教务选座接口，避免假装真锁座）。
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

  static clear(): void {
    ReservationStore.items = [];
  }
}
