import { Course, Room, RoomQueryParams, Seat, SeatMap } from '../model/Models';
import { ReservationStore } from '../service/ReservationStore';

/** 数据源抽象：换成真实教务/门禁接口时，只实现这个接口即可，上层一行不动 */
export interface IRoomDataSource {
  query(params: RoomQueryParams): Room[];
  getMyTimetable(): Course[];
  getById(id: string): Room | null;
  seatsOf(id: string): SeatMap | null;
}

interface RoomSeed {
  id: string;
  building: string;
  roomNo: string;
  floor: number;
  capacity: number;
  hasSocket: boolean;
  hasAC: boolean;
  quietLevel: number;
  distanceM: number;
}

/**
 * Mock 数据源。
 * 占用率由一个"与教室 id、楼层、当前小时相关"的确定性函数算出：
 * 同一小时内多次查询结果稳定（不会刷一次变一次），换小时后会变化（演示时能看出动态）。
 * 19:00 之后按教学楼晚自习高峰处理，全部满座 —— 专门用来演示空态分支（TC-04）。
 */
export class RoomRepository implements IRoomDataSource {
  private static readonly SEEDS: RoomSeed[] = [
    {
      id: '3-101', building: '3号楼', roomNo: '101', floor: 1, capacity: 64,
      hasSocket: true, hasAC: true, quietLevel: 3, distanceM: 120
    },
    {
      id: '3-205', building: '3号楼', roomNo: '205', floor: 2, capacity: 48,
      hasSocket: true, hasAC: true, quietLevel: 5, distanceM: 260
    },
    {
      id: '3-302', building: '3号楼', roomNo: '302', floor: 3, capacity: 40,
      hasSocket: false, hasAC: true, quietLevel: 4, distanceM: 340
    },
    {
      id: '3-408', building: '3号楼', roomNo: '408', floor: 4, capacity: 120,
      hasSocket: true, hasAC: false, quietLevel: 2, distanceM: 430
    },
    {
      id: '3-506', building: '3号楼', roomNo: '506', floor: 5, capacity: 32,
      hasSocket: false, hasAC: false, quietLevel: 5, distanceM: 520
    },
    {
      id: '1-201', building: '1号楼', roomNo: '201', floor: 2, capacity: 80,
      hasSocket: true, hasAC: true, quietLevel: 3, distanceM: 680
    },
    {
      id: '1-305', building: '1号楼', roomNo: '305', floor: 3, capacity: 56,
      hasSocket: false, hasAC: true, quietLevel: 4, distanceM: 760
    },
    {
      id: '1-402', building: '1号楼', roomNo: '402', floor: 4, capacity: 24,
      hasSocket: true, hasAC: false, quietLevel: 5, distanceM: 830
    },
    {
      id: '2-101', building: '2号楼', roomNo: '101', floor: 1, capacity: 64,
      hasSocket: true, hasAC: true, quietLevel: 2, distanceM: 300
    },
    {
      id: '2-304', building: '2号楼', roomNo: '304', floor: 3, capacity: 40,
      hasSocket: false, hasAC: true, quietLevel: 4, distanceM: 380
    },
    {
      id: '2-402', building: '2号楼', roomNo: '402', floor: 4, capacity: 32,
      hasSocket: true, hasAC: true, quietLevel: 5, distanceM: 420
    },
    {
      id: '4-102', building: '4号楼', roomNo: '102', floor: 1, capacity: 88,
      hasSocket: true, hasAC: true, quietLevel: 3, distanceM: 900
    },
    {
      id: '4-205', building: '4号楼', roomNo: '205', floor: 2, capacity: 32,
      hasSocket: true, hasAC: false, quietLevel: 5, distanceM: 960
    },
    {
      id: '4-306', building: '4号楼', roomNo: '306', floor: 3, capacity: 48,
      hasSocket: true, hasAC: true, quietLevel: 4, distanceM: 1020
    },
    {
      id: '5-201', building: '5号楼', roomNo: '201', floor: 2, capacity: 72,
      hasSocket: false, hasAC: true, quietLevel: 4, distanceM: 1100
    },
    {
      id: '5-303', building: '5号楼', roomNo: '303', floor: 3, capacity: 40,
      hasSocket: true, hasAC: true, quietLevel: 3, distanceM: 1180
    }
  ];

  private static shared: RoomRepository = new RoomRepository();

  static getInstance(): RoomRepository {
    return RoomRepository.shared;
  }

  query(params: RoomQueryParams): Room[] {
    const hour: number = new Date().getHours();
    const rooms: Room[] = [];
    for (const seed of RoomRepository.SEEDS) {
      if (params.building.length > 0 && seed.building.indexOf(params.building) < 0) {
        continue;
      }
      if (params.roomNo.length > 0 && seed.roomNo !== params.roomNo) {
        continue;
      }
      if (params.needSocket && !seed.hasSocket) {
        continue;
      }
      if (params.quietOnly && seed.quietLevel < 4) {
        continue;
      }
      const occupied: number = Math.round(seed.capacity * RoomRepository.occupancyRate(seed, hour));
      const mine: number = ReservationStore.countFor(seed.id);
      const room: Room = {
        id: seed.id,
        building: seed.building,
        roomNo: seed.roomNo,
        floor: seed.floor,
        capacity: seed.capacity,
        freeSeats: Math.max(seed.capacity - occupied - mine, 0),
        hasSocket: seed.hasSocket,
        hasAC: seed.hasAC,
        quietLevel: seed.quietLevel,
        distanceM: seed.distanceM
      };
      rooms.push(room);
    }
    return rooms;
  }

  /** 按楼栋 + 房间号找一间（占座用）；找不到返回 null，不做兜底猜测 */
  findRoom(building: string, roomNo: string): Room | null {
    const hour: number = new Date().getHours();
    for (const seed of RoomRepository.SEEDS) {
      if (roomNo.length === 0 || seed.roomNo !== roomNo) {
        continue;
      }
      if (building.length > 0 && seed.building.indexOf(building) < 0) {
        continue;
      }
      return RoomRepository.toRoom(seed, hour);
    }
    return null;
  }

  /** 我的课表（Mock）：用来提示"你 18:00 还有课，别坐太远" */
  getMyTimetable(): Course[] {
    const courses: Course[] = [
      { name: '移动应用开发', startHour: 8, endHour: 10, room: '3-410' },
      { name: '数据结构', startHour: 10, endHour: 12, room: '3-208' },
      { name: '鸿蒙应用开发', startHour: 14, endHour: 16, room: '1-302' },
      { name: '形势与政策', startHour: 18, endHour: 19, room: '1-101' }
    ];
    return courses;
  }

  /** 楼栋列表（手动筛选用） */
  buildings(): string[] {
    const list: string[] = [];
    for (const seed of RoomRepository.SEEDS) {
      if (list.indexOf(seed.building) < 0) {
        list.push(seed.building);
      }
    }
    return list;
  }

  /** 按 id 取单间教室（页面直接跳转时用） */
  getById(id: string): Room | null {
    const hour: number = new Date().getHours();
    for (const seed of RoomRepository.SEEDS) {
      if (seed.id === id) {
        return RoomRepository.toRoom(seed, hour);
      }
    }
    return null;
  }

  /**
   * 座位图。布局固定 8 列（靠窗在两端），行数 = 容量 / 8，
   * 占用座位数与列表里的 freeSeats 严格一致：先按占用数洗牌选座，保证"卡片写剩 12 座，座位图就真有 12 个空位"。
   */
  seatsOf(id: string): SeatMap | null {
    const hour: number = new Date().getHours();
    let target: RoomSeed | null = null;
    for (const seed of RoomRepository.SEEDS) {
      if (seed.id === id) {
        target = seed;
        break;
      }
    }
    if (target === null) {
      return null;
    }
    const cols: number = 8;
    const rows: number = Math.ceil(target.capacity / cols);
    const total: number = rows * cols;
    const rate: number = RoomRepository.occupancyRate(target, hour);
    const occupiedCount: number = Math.round(total * rate);
    const order: number[] = RoomRepository.shuffledOrder(total, RoomRepository.hash(target.id + hour));
    const taken: boolean[] = [];
    for (let i = 0; i < total; i++) {
      taken.push(false);
    }
    for (let i = 0; i < Math.min(occupiedCount, total); i++) {
      taken[order[i]] = true;
    }

    const seats: Seat[] = [];
    let free: number = 0;
    for (let i = 0; i < total; i++) {
      const row: number = Math.floor(i / cols) + 1;
      const col: number = (i % cols) + 1;
      const nearWindow: boolean = col === 1 || col === cols;
      // 有插座的教室：靠墙两侧 + 每隔一排，贴近真实布线
      const hasSocket: boolean = target.hasSocket && (nearWindow || row % 2 === 1);
      const seatId: string = `${target.id}-R${row}C${col}`;
      const mine: boolean = ReservationStore.has(target.id, seatId);
      if (!taken[i] && !mine) {
        free++;
      }
      seats.push({
        id: seatId,
        row: row,
        col: col,
        hasSocket: hasSocket,
        nearWindow: nearWindow,
        occupied: taken[i],
        mine: mine
      });
    }
    return { roomId: target.id, rows: rows, cols: cols, seats: seats, freeCount: free };
  }

  /** 给占座工具找第一个可坐的座位 */
  firstFreeSeat(id: string): Seat | null {
    const map: SeatMap | null = this.seatsOf(id);
    if (map === null) {
      return null;
    }
    for (let i = 0; i < map.seats.length; i++) {
      const seat: Seat = map.seats[i];
      if (!seat.occupied && !seat.mine) {
        return seat;
      }
    }
    return null;
  }

  private static toRoom(seed: RoomSeed, hour: number): Room {
    const occupied: number = Math.round(seed.capacity * RoomRepository.occupancyRate(seed, hour));
    const mine: number = ReservationStore.countFor(seed.id);
    return {
      id: seed.id,
      building: seed.building,
      roomNo: seed.roomNo,
      floor: seed.floor,
      capacity: seed.capacity,
      freeSeats: Math.max(seed.capacity - occupied - mine, 0),
      hasSocket: seed.hasSocket,
      hasAC: seed.hasAC,
      quietLevel: seed.quietLevel,
      distanceM: seed.distanceM
    };
  }

  private static hash(text: string): number {
    let h: number = 7;
    for (let i = 0; i < text.length; i++) {
      h = (h * 31 + text.charCodeAt(i)) % 2147483647;
    }
    return h <= 0 ? 97 : h;
  }

  /** 确定性洗牌（同一教室同一小时结果稳定，换个小时会变） */
  private static shuffledOrder(n: number, salt: number): number[] {
    const arr: number[] = [];
    for (let i = 0; i < n; i++) {
      arr.push(i);
    }
    let s: number = salt % 2147483647;
    if (s <= 0) {
      s += 2147483646;
    }
    for (let i = n - 1; i > 0; i--) {
      s = (s * 16807) % 2147483647;
      const j: number = s % (i + 1);
      const tmp: number = arr[i];
      arr[i] = arr[j];
      arr[j] = tmp;
    }
    return arr;
  }

  private static occupancyRate(seed: RoomSeed, hour: number): number {
    if (hour >= 23 || hour < 7) {
      return 0.88; // 深夜：只剩零星座位（不再一刀切满座，保证任何时段都能演示）
    }
    if (hour >= 19) {
      return 0.85 + (seed.floor % 3) * 0.04; // 晚自习高峰：很挤，但仍留少量空位
    }
    if (hour < 8) {
      return 0.12;
    }
    if (hour === 12 || hour === 13) {
      return 0.15;
    }
    // 伪随机但确定性：同一教室同一小时结果稳定
    const seedNum: number = (seed.roomNo.charCodeAt(2) + seed.floor * 7 + hour * 13) % 10;
    return 0.30 + seedNum * 0.06;
  }
}
