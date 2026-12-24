import { AgentPlan, defaultParams, IntentType, RoomQueryParams } from '../model/Models';
import { Logger } from '../common/Logger';

/**
 * 本地规则规划器（降级链路）。
 * 触发条件：未配置 Key / 无网络 / 请求超时 / 模型没给出工具调用。
 * 产出与 LLM 完全同构的 AgentPlan，因此后续 ToolRegistry + ResultComposer 一行都不用改。
 *
 * 为什么不用"关键词命中就直接给固定文案"：那样降级后排序会和联网不一致，
 * 用户会觉得两套产品。这里只替换"参数从哪来"，不算数、不写死结果。
 */
export class FallbackPlanner {
  private static readonly CN_NUM: string[] = ['零', '一', '两', '三', '四', '五', '六', '七', '八', '九'];

  static plan(text: string): AgentPlan {
    const minutes: number = FallbackPlanner.extractRemindMinutes(text);
    if (minutes > 0) {
      const plan: AgentPlan = {
        intent: IntentType.SET_REMINDER,
        params: defaultParams(),
        remindInMinutes: minutes
      };
      return plan;
    }

    const wantedRoom: string = FallbackPlanner.extractRoomNo(text);
    const wantsReserve: boolean = text.includes('约') || text.includes('占座') || text.includes('占个')
      || text.includes('订') || text.includes('留个座') || text.includes('留座');
    if (wantedRoom.length > 0 && wantsReserve) {
      const rp: RoomQueryParams = defaultParams();
      rp.building = FallbackPlanner.extractBuilding(text);
      rp.roomNo = wantedRoom;
      rp.hours = FallbackPlanner.extractHours(text);
      const reservePlan: AgentPlan = {
        intent: IntentType.RESERVE_ROOM,
        params: rp,
        remindInMinutes: 0
      };
      Logger.info('FallbackPlanner', `本地规划：reserve ${rp.building}${rp.roomNo}`);
      return reservePlan;
    }

    if (!FallbackPlanner.looksLikeRoomQuery(text)) {
      const unknown: AgentPlan = {
        intent: IntentType.UNKNOWN,
        params: defaultParams(),
        remindInMinutes: 0
      };
      return unknown;
    }

    const params: RoomQueryParams = defaultParams();
    params.building = FallbackPlanner.extractBuilding(text);
    params.needSocket = text.includes('插座') || text.includes('充电') || text.includes('电源');
    params.quietOnly = text.includes('安静') || text.includes('人少');
    params.hours = FallbackPlanner.extractHours(text);
    const plan: AgentPlan = {
      intent: IntentType.QUERY_ROOMS,
      params: params,
      remindInMinutes: 0
    };
    Logger.info('FallbackPlanner', `本地规划：building=${params.building}, socket=${params.needSocket}, quiet=${params.quietOnly}, hours=${params.hours}`);
    return plan;
  }

  /** 抓三位房间号（"约302"/"3号楼408"），识别不到返回空串 */
  static extractRoomNo(text: string): string {
    for (let i = 0; i + 2 < text.length; i++) {
      const a: string = text.charAt(i);
      const b: string = text.charAt(i + 1);
      const c: string = text.charAt(i + 2);
      if (a >= '0' && a <= '9' && b >= '0' && b <= '9' && c >= '0' && c <= '9') {
        return text.substring(i, i + 3);
      }
    }
    return '';
  }

  /** "45 分钟后提醒我" / "1 小时后提醒" → 分钟数；识别不到返回 0 */
  static extractRemindMinutes(text: string): number {
    const minIdx: number = text.indexOf('分钟');
    if (minIdx > 0) {
      const value: number = FallbackPlanner.numberBefore(text, minIdx);
      if (value > 0) {
        return value;
      }
    }
    const hourIdx: number = text.indexOf('小时');
    if (hourIdx > 0 && (text.includes('提醒') || text.includes('叫我'))) {
      const value: number = FallbackPlanner.numberBefore(text, hourIdx);
      if (value > 0) {
        return value * 60;
      }
    }
    return 0;
  }

  static extractHours(text: string): number {
    const idx: number = text.indexOf('小时');
    if (idx > 0) {
      const value: number = FallbackPlanner.numberBefore(text, idx);
      if (value > 0 && value <= 6) {
        return value;
      }
    }
    return 2;
  }

  static extractBuilding(text: string): string {
    const compact: string = text.split(' ').join('').split('　').join('');
    const buildings: string[] = ['1', '2', '3', '4', '5'];
    for (const no of buildings) {
      if (compact.includes(`${no}号楼`) || compact.includes(`${no}-`)) {
        return `${no}号楼`;
      }
    }
    const cn: string[] = ['一', '二', '三', '四', '五'];
    for (let i = 0; i < cn.length; i++) {
      if (compact.includes(`${cn[i]}号楼`)) {
        return `${i + 1}号楼`;
      }
    }
    return '';
  }

  private static looksLikeRoomQuery(text: string): boolean {
    const keys: string[] = ['教室', '自习', '座位', '空', '安静', '插座', '去哪', '坐'];
    for (const key of keys) {
      if (text.includes(key)) {
        return true;
      }
    }
    return false;
  }

  /** 取某个关键词前面的数字（支持阿拉伯数字与"一两三四五"，允许数字与关键词之间有空格） */
  private static numberBefore(text: string, keywordIndex: number): number {
    let end: number = keywordIndex;
    while (end > 0) {
      const prevCode: number = text.charCodeAt(end - 1);
      if (prevCode === 32 || prevCode === 12288) {
        end--;
        continue;
      }
      break;
    }
    let start: number = end;
    while (start > 0) {
      const code: number = text.charCodeAt(start - 1);
      if (code >= 48 && code <= 57) {
        start--;
        continue;
      }
      break;
    }
    if (start < end) {
      const digits: string = text.substring(start, end);
      const value: number = parseInt(digits, 10);
      return Number.isNaN(value) ? 0 : value;
    }
    if (end > 0) {
      const prev: string = text.charAt(end - 1);
      const pos: number = FallbackPlanner.CN_NUM.indexOf(prev);
      if (pos > 0) {
        return pos;
      }
    }
    return 0;
  }
}
