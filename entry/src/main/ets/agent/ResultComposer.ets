import { Room, RoomQueryParams } from '../model/Models';

/**
 * 结果合成器：打分 + 排序 + 理由 + 自然语言总结。
 * 关键设计：数字与排序只在这里产生，模型不参与计算，
 * 因此"联网答案"和"本地降级答案"的排序完全一致，降级不是另一套体验。
 *
 * 权重：空置率 40% / 距离 35% / 插座 15% / 安静度 10%
 */
export class ResultComposer {
  static score(room: Room, params: RoomQueryParams): number {
    const freeRate: number = room.capacity > 0 ? room.freeSeats / room.capacity : 0;
    const distNorm: number = Math.min(room.distanceM / 1000, 1);
    const socketScore: number = room.hasSocket ? 1 : 0;
    const quietScore: number = room.quietLevel / 5;
    return 0.40 * freeRate + 0.35 * (1 - distNorm) + 0.15 * socketScore + 0.10 * quietScore;
  }

  /** 过滤掉满座，按分数取 Top3 */
  static rank(rooms: Room[], params: RoomQueryParams): Room[] {
    const available: Room[] = rooms.filter((room: Room) => room.freeSeats > 0);
    available.sort((a: Room, b: Room) => ResultComposer.score(b, params) - ResultComposer.score(a, params));
    return available.slice(0, 3);
  }

  /** 卡片上的一行事实，不做任何修辞，保证与数据一致 */
  static reason(room: Room): string {
    return `剩 ${room.freeSeats}/${room.capacity} 座 · 步行 ${room.distanceM} 米 · ${room.hasSocket ? '有插座' : '无插座'} · ${room.hasAC ? '有空调' : '无空调'} · 安静度 ${room.quietLevel}/5`;
  }

  static compose(rooms: Room[], params: RoomQueryParams, extraNote: string): string {
    if (rooms.length === 0) {
      const h: number = new Date().getHours();
      const slot: string = (h >= 23 || h < 7) ? '深夜' : (h >= 19 ? '晚自习高峰' : '这会儿');
      return `按 ${params.hours} 小时 + 你的条件筛完，${slot}没有完全符合条件的教室（大多已坐满或在排课）。建议：① 放宽一个条件（去掉插座或安静要求）；② 换个楼栋试试；③ 直接去图书馆 2 楼。`;
    }
    const head: string = `按"空置率 40% / 距离 35% / 插座 15% / 安静度 10%"排了一下，给你 ${rooms.length} 间现在能坐的（按 ${params.hours} 小时空档算）：`;
    const lines: string[] = [];
    for (let i = 0; i < rooms.length; i++) {
      const room: Room = rooms[i];
      lines.push(`${i + 1}. ${room.building} ${room.roomNo} —— ${ResultComposer.reason(room)}`);
    }
    const tail: string = rooms.length > 0 ? `首推 ${rooms[0].building} ${rooms[0].roomNo}，走过去 ${rooms[0].distanceM} 米。` : '';
    return `${head}\n${lines.join('\n')}\n${tail}${extraNote}`;
  }
}
