import { describe, it, expect } from '@ohos/hypium';
import { IntentType, Room, RoomQueryParams, defaultParams } from '../../../main/ets/model/Models';
import { ResultComposer } from '../../../main/ets/agent/ResultComposer';
import { FallbackPlanner } from '../../../main/ets/agent/FallbackPlanner';

/**
 * 纯逻辑单测：不依赖设备、不依赖网络。
 * 覆盖两个最容易出错的地方：打分权重、规则降级的槽位抽取。
 */
export default function agentLogicTest() {
  describe('AgentLogicTest', () => {
    // ---------- ResultComposer：打分与排序 ----------
    it('score_should_prefer_free_and_near_room', 0, () => {
      const params: RoomQueryParams = defaultParams();
      const nearEmpty: Room = {
        id: 'A', building: '3号楼', roomNo: '205', floor: 2, capacity: 48,
        freeSeats: 40, hasSocket: true, hasAC: true, quietLevel: 5, distanceM: 200
      };
      const farFull: Room = {
        id: 'B', building: '1号楼', roomNo: '402', floor: 4, capacity: 48,
        freeSeats: 2, hasSocket: false, hasAC: false, quietLevel: 3, distanceM: 900
      };
      expect(ResultComposer.score(nearEmpty, params) > ResultComposer.score(farFull, params)).assertTrue();
    });

    it('rank_should_drop_full_rooms_and_cap_three', 0, () => {
      const params: RoomQueryParams = defaultParams();
      const rooms: Room[] = [];
      for (let i = 0; i < 5; i++) {
        rooms.push({
          id: `R${i}`, building: '3号楼', roomNo: `10${i}`, floor: 1, capacity: 50,
          freeSeats: i === 0 ? 0 : i * 5, hasSocket: false, hasAC: false, quietLevel: 3, distanceM: 100 + i * 100
        });
      }
      const ranked: Room[] = ResultComposer.rank(rooms, params);
      expect(ranked.length).assertEqual(3);
      expect(ranked[0].freeSeats > 0).assertTrue();
    });

    // ---------- FallbackPlanner：槽位抽取 ----------
    it('extract_remind_minutes_from_chinese', 0, () => {
      expect(FallbackPlanner.extractRemindMinutes('45 分钟后提醒我换教室')).assertEqual(45);
      expect(FallbackPlanner.extractRemindMinutes('一小时后叫我')).assertEqual(60);
      expect(FallbackPlanner.extractRemindMinutes('帮我找个教室')).assertEqual(0);
    });

    it('extract_hours_and_building', 0, () => {
      expect(FallbackPlanner.extractHours('想坐两小时')).assertEqual(2);
      expect(FallbackPlanner.extractHours('坐三小时自习')).assertEqual(3);
      expect(FallbackPlanner.extractBuilding('3 号楼有没有空教室')).assertEqual('3号楼');
      expect(FallbackPlanner.extractBuilding('随便哪栋')).assertEqual('');
    });

    it('plan_should_map_keywords_to_params', 0, () => {
      const plan = FallbackPlanner.plan('现在想找个安静、有插座的地方坐两小时');
      expect(plan.intent).assertEqual(IntentType.QUERY_ROOMS);
      expect(plan.params.needSocket).assertTrue();
      expect(plan.params.quietOnly).assertTrue();
      expect(plan.params.hours).assertEqual(2);
    });

    it('plan_should_return_unknown_for_irrelevant_input', 0, () => {
      const plan = FallbackPlanner.plan('今天天气怎么样');
      expect(plan.intent).assertEqual(IntentType.UNKNOWN);
    });
  });
}
