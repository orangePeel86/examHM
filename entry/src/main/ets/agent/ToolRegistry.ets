import { AgentPlan, IntentType, Room, RoomQueryParams, Seat } from '../model/Models';
import { RoomRepository } from '../repository/RoomRepository';
import { ResultComposer } from './ResultComposer';
import { NotificationService } from '../service/NotificationService';
import { ReminderStore } from '../service/ReminderStore';
import { ReservationStore } from '../service/ReservationStore';
import { Logger } from '../common/Logger';

export interface ToolOutcome {
  rooms: Room[];
  reminderSet: boolean;
  answer: string;
}

/**
 * 工具注册与调度。
 * 显式 switch 白名单（只有 queryRooms / setReminder 两个），参数逐个校验与归一化。
 * 刻意不用反射或动态 Map：答辩时能一眼看清"Agent 到底能做什么"，也不会被模型注入越权调用。
 */
export class ToolRegistry {
  static async dispatch(plan: AgentPlan): Promise<ToolOutcome> {
    const params: RoomQueryParams = ToolRegistry.normalize(plan.params);
    const repository: RoomRepository = RoomRepository.getInstance();
    const rooms: Room[] = ResultComposer.rank(repository.query(params), params);
    const note: string = ToolRegistry.timetableNote(params.hours);

    if (plan.intent === IntentType.RESERVE_ROOM) {
      return ToolRegistry.reserve(params, rooms);
    }

    if (plan.intent === IntentType.SET_REMINDER) {
      const minutes: number = ToolRegistry.normalizeMinutes(plan.remindInMinutes);
      const ok: boolean = await NotificationService.scheduleReminder(minutes, rooms);
      const body: string = ResultComposer.compose(rooms, params, note);
      const answer: string = ok
        ? `已设置 ${minutes} 分钟后的换教室提醒，到点会弹通知。\n${body}`
        : `提醒没设置成功（通知权限被关闭了）。请到「设置 > 通知 > 空座雷达」打开通知后重试。\n${body}`;
      return { rooms: rooms, reminderSet: ok, answer: answer };
    }

    return {
      rooms: rooms,
      reminderSet: false,
      answer: ResultComposer.compose(rooms, params, note)
    };
  }

  /** 参数校验：模型可能给出离谱的时间窗/楼栋，这里统一收口，非法就回落默认值 */
  private static normalize(params: RoomQueryParams): RoomQueryParams {
    const building: string = ToolRegistry.safeText(params.building);
    const hours: number = (params.hours >= 0.5 && params.hours <= 6) ? params.hours : 2;
    const roomNo: string = ToolRegistry.normalizeRoomNo(params.roomNo);
    const normalized: RoomQueryParams = {
      building: building.includes('号楼') ? building : '',
      roomNo: roomNo,
      needSocket: params.needSocket === true,
      quietOnly: params.quietOnly === true,
      hours: hours
    };
    return normalized;
  }

  /**
   * 占座工具：只有"本地登记"这一层能力，绝不假装锁座。
   * 找到房间 -> 写进提醒台账（我的页可见）+ 明确说清 Mock 边界；找不到 -> 说清没有这间，并给最近的候选。
   */
  private static reserve(params: RoomQueryParams, candidates: Room[]): ToolOutcome {
    const repository: RoomRepository = RoomRepository.getInstance();
    const target: Room | null = repository.findRoom(params.building, params.roomNo);
    if (target === null) {
      const body: string = ResultComposer.compose(candidates, params, '');
      const asked: string = `${params.building}${params.roomNo}`;
      return {
        rooms: candidates,
        reminderSet: false,
        answer: `没找到「${asked}」这间教室，我不会瞎编一间给你。\n${body}`
      };
    }
    const startHour: number = new Date().getHours();
    const endHour: number = startHour + Math.round(params.hours);
    const span: string = `${ToolRegistry.hh(startHour)}:00–${ToolRegistry.hh(endHour)}:00`;
    const label: string = `${target.building} ${target.roomNo}`;
    const seat: Seat | null = repository.firstFreeSeat(target.id);
    let seatCode: string = '';
    if (seat !== null) {
      seatCode = ToolRegistry.seatCode(seat.row, seat.col);
      ReservationStore.add(target.id, seat.id, `${label} ${seatCode}`);
    }
    const seatNote: string = seatCode.length > 0
      ? `占座 ${span} · 已占 ${seatCode} 号座`
      : `占座 ${span}（Mock 登记）`;
    ReminderStore.removeByLabel(label);
    ReminderStore.add(label, Math.round(params.hours * 60), seatNote);
    AppStorage.setOrCreate<number>('reminderVersion', ReminderStore.count());
    Logger.info('ToolRegistry', `占座登记：${label} ${span}`);
    const left: number = seatCode.length > 0 ? Math.max(target.freeSeats - 1, 0) : target.freeSeats;
    const seatLine: string = seatCode.length > 0
      ? `座位图上已经把你放到 ${seatCode} 号座（深绿色那格），点卡片进去能看见。`
      : `这间教室现在没有空位了，只能先登记提醒。`;
    const answer: string = `已把「${label}」登记进你的占座台账：今天 ${span}，${params.hours} 小时，` +
      `现在剩 ${left}/${target.capacity} 座，步行 ${target.distanceM} 米。\n` +
      `${seatLine}\n` +
      `说清楚边界：这是本地登记（Mock），没接教务选座接口，所以不算真锁座；` +
      `离座后记得在「我的」里取消。`;
    const roomAfter: Room = {
      id: target.id, building: target.building, roomNo: target.roomNo, floor: target.floor,
      capacity: target.capacity, freeSeats: left, hasSocket: target.hasSocket,
      hasAC: target.hasAC, quietLevel: target.quietLevel, distanceM: target.distanceM
    };
    return { rooms: [roomAfter], reminderSet: false, answer: answer };
  }

  private static seatCode(row: number, col: number): string {
    return `${row}-${col}`;
  }

  private static hh(hour: number): string {
    const h: number = hour % 24;
    return h < 10 ? `0${h}` : `${h}`;
  }

  private static normalizeMinutes(minutes: number): number {
    if (Number.isNaN(minutes) || minutes <= 0) {
      return 45;
    }
    return Math.min(Math.round(minutes), 240);
  }

  /** 房间号只留数字：模型可能给"302 室"/"3-302"/"302号" */
  private static normalizeRoomNo(value: string): string {
    const text: string = ToolRegistry.safeText(value);
    let digits: string = '';
    for (let i = 0; i < text.length; i++) {
      const ch: string = text.charAt(i);
      if (ch >= '0' && ch <= '9') {
        digits = digits + ch;
      }
    }
    return digits.length >= 3 ? digits.substring(digits.length - 3) : '';
  }

  private static safeText(value: string): string {
    if (value === undefined || value === null) {
      return '';
    }
    return value;
  }

  /** 课表联动：如果空档内还有自己的课，顺带提醒一句 */
  private static timetableNote(hours: number): string {
    const now: number = new Date().getHours();
    const courses = RoomRepository.getInstance().getMyTimetable();
    for (const course of courses) {
      if (course.startHour >= now && course.startHour <= now + hours) {
        return `\n另外：你 ${course.startHour}:00 在 ${course.room} 有「${course.name}」，建议提前 10 分钟出发。`;
      }
    }
    return '';
  }
}
