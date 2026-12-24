import { AgentPlan, AgentResult, AgentSource, IntentType } from '../model/Models';
import { LLMClient } from '../service/LLMClient';
import { FallbackPlanner } from './FallbackPlanner';
import { ToolRegistry, ToolOutcome } from './ToolRegistry';
import { Logger } from '../common/Logger';

/**
 * Agent 主链路：意图识别 → 工具调用 → 结果合成；失败即降级。
 * 对外只有一个 run(text)，UI 不需要知道背后是云端还是本地。
 */
export class AgentEngine {
  /** 串行化：上一轮没结束就复用同一个 Promise，避免连点造成重复请求（防抖） */
  private static pending: Promise<AgentResult> | null = null;

  static run(text: string, forceLocal: boolean = false): Promise<AgentResult> {
    if (AgentEngine.pending !== null) {
      Logger.warn('AgentEngine', '上一轮未结束，复用进行中的请求');
      return AgentEngine.pending;
    }
    const task: Promise<AgentResult> = AgentEngine.execute(text, forceLocal).finally(() => {
      AgentEngine.pending = null;
    });
    AgentEngine.pending = task;
    return task;
  }

  private static async execute(text: string, forceLocal: boolean): Promise<AgentResult> {
    let plan: AgentPlan | null = null;
    let source: AgentSource = 'llm';

    if (forceLocal) {
      // 用户手动开了"强制本地模式"：不请求云端，直接走规则规划器（断网演示用）
      Logger.info('AgentEngine', '强制本地模式，跳过 LLM');
    } else {
      try {
        plan = await LLMClient.detectIntent(text);
      } catch (err) {
        Logger.error('AgentEngine', `LLM 异常：${JSON.stringify(err)}`);
        plan = null;
      }
    }

    if (plan === null) {
      plan = FallbackPlanner.plan(text);
      source = 'local';
    }
    return await AgentEngine.runPlan(plan, source);
  }

  private static async runPlan(plan: AgentPlan, source: AgentSource): Promise<AgentResult> {
    if (plan.intent === IntentType.UNKNOWN) {
      const result: AgentResult = {
        intent: IntentType.UNKNOWN,
        answer: '我只会两件事：① 找现在有空位的教室（可以说楼栋、要不要插座、坐多久）；② 设一个换教室提醒。要不要试试"现在找个安静有插座的地方坐两小时"？',
        rooms: [],
        source: source,
        reminderSet: false
      };
      return result;
    }

    const outcome: ToolOutcome = await ToolRegistry.dispatch(plan);
    const result: AgentResult = {
      intent: plan.intent,
      answer: outcome.answer,
      rooms: outcome.rooms,
      source: source,
      reminderSet: outcome.reminderSet
    };
    Logger.info('AgentEngine', `完成：intent=${plan.intent}, rooms=${outcome.rooms.length}, source=${source}`);
    return result;
  }
}
