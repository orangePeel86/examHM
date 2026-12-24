/**
 * 领域模型 + 消息模型。
 * 这里只放数据结构（interface / enum / 被观察的消息类），不放任何业务逻辑，
 * 保证 Agent 层、数据层、UI 层都能复用，且纯逻辑可以单测。
 */

export enum Role {
  USER = 'user',
  AGENT = 'agent'
}

/** Agent 支持的三类意图：查教室 / 设提醒 / 未识别 */
export enum IntentType {
  QUERY_ROOMS = 'queryRooms',
  SET_REMINDER = 'setReminder',
  RESERVE_ROOM = 'reserveRoom',
  UNKNOWN = 'unknown'
}

/** 一间教室的当前快照 */
export interface Room {
  id: string;
  building: string;
  roomNo: string;
  floor: number;
  capacity: number;
  freeSeats: number;
  hasSocket: boolean;
  hasAC: boolean;
  quietLevel: number; // 1-5，5 最安静
  distanceM: number;  // 从当前所在楼栋出发的步行距离
}

export interface Course {
  name: string;
  startHour: number;
  endHour: number;
  room: string;
}

/** 工具 queryRooms 的参数 */
export interface RoomQueryParams {
  building: string; // '' 表示不限楼栋
  roomNo: string;   // '' 表示不限房间号
  needSocket: boolean;
  quietOnly: boolean;
  hours: number;
}

/** LLM 或规则规划器产出的"要做什么 + 参数" */
export interface AgentPlan {
  intent: IntentType;
  params: RoomQueryParams;
  remindInMinutes: number;
}

export type AgentSource = 'llm' | 'local';

/** Agent 最终交给 UI 的结果 */
export interface AgentResult {
  intent: IntentType;
  answer: string;
  rooms: Room[];
  source: AgentSource;
  reminderSet: boolean;
}

/** 页面跳转参数 */
export interface RoomDetailParams {
  room: Room;
}

/** 一个座位（座位图的最小单元） */
export interface Seat {
  id: string;        // 例如 3-205-R2C5
  row: number;       // 从 1 开始
  col: number;       // 从 1 开始
  hasSocket: boolean;
  nearWindow: boolean;
  occupied: boolean;
  mine: boolean;      // true = 这个座位是我自己占的
}

/** 座位图：一间教室的全部座位 + 布局元信息 */
export interface SeatMap {
  roomId: string;
  rows: number;
  cols: number;
  seats: Seat[];
  freeCount: number;
}

/** 已设置的提醒（本地记录，用于"我的"页展示与取消） */
export interface ReminderRecord {
  id: string;
  roomLabel: string;
  minutes: number;
  createdAt: number;
  note: string;
}

/**
 * 单条消息。用 @Observed 是为了让"占位气泡 → 结果气泡"的更新只刷新这一条，
 * 而不是把整个消息数组重新构建（配合子组件的 @ObjectLink）。
 */
@Observed
export class ChatMessage {
  id: string;
  role: Role;
  text: string;
  rooms: Room[];
  loading: boolean;

  constructor(id: string, role: Role, text: string, rooms: Room[] = [], loading: boolean = false) {
    this.id = id;
    this.role = role;
    this.text = text;
    this.rooms = rooms;
    this.loading = loading;
  }
}

export function defaultParams(): RoomQueryParams {
  const params: RoomQueryParams = {
    building: '',
    roomNo: '',
    needSocket: false,
    quietOnly: false,
    hours: 2
  };
  return params;
}

/** 我占下的座位（本地台账，Mock 层） */
export interface Reservation {
  id: string;
  roomId: string;
  seatId: string;
  label: string;      // 例如「3号楼 302 2-5」
  createdAt: number;
}
