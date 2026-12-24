import { AgentPlan, IntentType, Room, RoomQueryParams } from '../model/Models';
import { RoomRepository } from '../repository/RoomRepository';
import { ResultComposer } from './ResultComposer';
import { NotificationService } from '../service/NotificationService';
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
    const normalized: RoomQueryParams = {
      building: building.includes('号楼') ? building : '',
      needSocket: params.needSocket === true,
      quietOnly: params.quietOnly === true,
      hours: hours
    };
    return normalized;
  }

  private static normalizeMinutes(minutes: number): number {
    if (Number.isNaN(minutes) || minutes <= 0) {
      return 45;
    }
    return Math.min(Math.round(minutes), 240);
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
