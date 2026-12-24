import http from '@ohos.net.http';
import { AgentPlan, defaultParams, IntentType, RoomQueryParams } from '../model/Models';
import { Constants } from '../common/Constants';
import { Logger } from '../common/Logger';

/** ===== 与 OpenAI 兼容协议对应的最小类型定义（禁止 any） ===== */
interface LLMFunctionCall {
  name: string;
  arguments: string;
}

interface LLMToolCall {
  id: string;
  type: string;
  function: LLMFunctionCall;
}

interface LLMChatMessage {
  role: string;
  content: string;
  tool_calls?: LLMToolCall[];
}

interface LLMChoice {
  message: LLMChatMessage;
}

interface LLMResponse {
  choices: LLMChoice[];
}

interface LLMFunctionSchema {
  name: string;
  description: string;
  parameters: Object;
}

/** function calling 的 JSON Schema 片段，显式声明避免把裸对象字面量塞给 Object */
interface JSONSchemaProperty {
  type: string;
  description: string;
}

interface QueryRoomsProperties {
  building: JSONSchemaProperty;
  roomNo: JSONSchemaProperty;
  needSocket: JSONSchemaProperty;
  quietOnly: JSONSchemaProperty;
  hours: JSONSchemaProperty;
}

interface QueryRoomsParameters {
  type: string;
  properties: QueryRoomsProperties;
  required: string[];
}

interface SetReminderProperties {
  minutes: JSONSchemaProperty;
}

interface SetReminderParameters {
  type: string;
  properties: SetReminderProperties;
  required: string[];
}

interface LLMToolSchema {
  type: string;
  function: LLMFunctionSchema;
}

interface LLMRequestBody {
  model: string;
  messages: LLMChatMessage[];
  tools: LLMToolSchema[];
  tool_choice: string;
  temperature: number;
}

interface ReserveRoomProperties {
  building: JSONSchemaProperty;
  roomNo: JSONSchemaProperty;
  hours: JSONSchemaProperty;
}

interface ReserveRoomParameters {
  type: string;
  properties: ReserveRoomProperties;
  required: string[];
}

interface ReserveRoomArgs {
  building?: string;
  roomNo?: string;
  hours?: number;
}

interface QueryRoomsArgs {
  building?: string;
  roomNo?: string;
  needSocket?: boolean;
  quietOnly?: boolean;
  hours?: number;
}

interface SetReminderArgs {
  minutes?: number;
}

/**
 * 意图识别 + 槽位抽取（function calling）。
 * 模型只做一件事：把中文翻译成"调哪个工具、带什么参数"的 JSON。
 * 任何异常（无 Key / 断网 / 超时 / 非 200 / JSON 不合法 / 没给工具调用）统一返回 null，
 * 由 AgentEngine 切到 FallbackPlanner —— 降级入口只有一个，容易验证也不会漏。
 */
export class LLMClient {
  private static readonly SYSTEM_PROMPT: string =
    '你是"空座雷达"的规划器。把用户的中文需求转换成一次工具调用。\n' +
    '规则：1) 找教室/自习/座位 → queryRooms；2) 提到"N 分钟后/小时后提醒我" → setReminder；' +
    '3) 提到"约/占座/订座/留个座/帮我排个座"这类要落地的动作 → reserveRoom；' +
    '4) 同时提到多个时，按 setReminder > reserveRoom > queryRooms 选一个，其余条件一次给全；' +
    '5) 楼栋只接受"1号楼"~"5号楼"，没提到就留空字符串；6) 房间号写进 roomNo（如 302、408）；' +
    '7) 不要编造教室、不要输出解释文字，只调用工具。';

  static async detectIntent(text: string): Promise<AgentPlan | null> {
    if (Constants.LLM_API_KEY.indexOf('REPLACE') >= 0) {
      Logger.warn('LLMClient', '未配置 API Key，直接走本地规则规划器');
      return null;
    }

    const httpRequest = http.createHttp();
    try {
      const response = await httpRequest.request(Constants.LLM_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${Constants.LLM_API_KEY}`
        },
        extraData: JSON.stringify(LLMClient.buildBody(text)),
        connectTimeout: Constants.CONNECT_TIMEOUT_MS,
        readTimeout: Constants.READ_TIMEOUT_MS,
        expectDataType: http.HttpDataType.STRING
      });

      if (response.responseCode !== 200) {
        Logger.warn('LLMClient', `HTTP ${response.responseCode}，切换本地模式`);
        return null;
      }
      const raw: string = response.result as string;
      return LLMClient.parse(raw);
    } catch (err) {
      Logger.error('LLMClient', `请求失败，切换本地模式：${JSON.stringify(err)}`);
      return null;
    } finally {
      httpRequest.destroy();
    }
  }

  private static buildBody(text: string): LLMRequestBody {
    const messages: LLMChatMessage[] = [
      { role: 'system', content: LLMClient.SYSTEM_PROMPT },
      { role: 'user', content: text }
    ];
    const queryParams: QueryRoomsParameters = {
      type: 'object',
      properties: {
        building: { type: 'string', description: '楼栋，如"3号楼"，未指定填空字符串' },
        roomNo: { type: 'string', description: '房间号，如"302"，未指定填空字符串' },
        needSocket: { type: 'boolean', description: '是否需要插座/充电' },
        quietOnly: { type: 'boolean', description: '是否要求安静（用户说人少/安静/自习）' },
        hours: { type: 'number', description: '要坐多久，单位小时，默认 2' }
      },
      required: ['hours']
    };
    const reminderParams: SetReminderParameters = {
      type: 'object',
      properties: {
        minutes: { type: 'number', description: '多少分钟后提醒，如"45分钟后"填 45' }
      },
      required: ['minutes']
    };

    const queryTool: LLMToolSchema = {
      type: 'function',
      function: {
        name: 'queryRooms',
        description: '查询指定楼栋、指定时长内仍有余座的教室',
        parameters: queryParams
      }
    };
    const reminderTool: LLMToolSchema = {
      type: 'function',
      function: {
        name: 'setReminder',
        description: '在 N 分钟后提醒用户换教室',
        parameters: reminderParams
      }
    };
    const reserveParams: ReserveRoomParameters = {
      type: 'object',
      properties: {
        building: { type: 'string', description: '楼栋，如"3号楼"，未指定填空字符串' },
        roomNo: { type: 'string', description: '房间号，如"302"' },
        hours: { type: 'number', description: '要坐/占多久，单位小时，默认 2' }
      },
      required: ['hours']
    };
    const reserveTool: LLMToolSchema = {
      type: 'function',
      function: {
        name: 'reserveRoom',
        description: '帮用户在指定教室登记占座（本地台账），用户说"约/占座/订座"时调用',
        parameters: reserveParams
      }
    };
    const tools: LLMToolSchema[] = [queryTool, reminderTool, reserveTool];
    const body: LLMRequestBody = {
      model: Constants.LLM_MODEL,
      messages: messages,
      tools: tools,
      tool_choice: 'auto',
      temperature: 0
    };
    return body;
  }

  private static parse(raw: string): AgentPlan | null {
    try {
      const data: LLMResponse = JSON.parse(raw) as LLMResponse;
      if (data.choices === undefined || data.choices.length === 0) {
        return null;
      }
      const calls: LLMToolCall[] | undefined = data.choices[0].message.tool_calls;
      if (calls === undefined || calls.length === 0) {
        return null;
      }
      const call: LLMToolCall = calls[0];
      if (call.function.name === 'queryRooms') {
        const args: QueryRoomsArgs = JSON.parse(call.function.arguments) as QueryRoomsArgs;
        const params: RoomQueryParams = defaultParams();
        params.building = args.building === undefined ? '' : args.building;
        params.roomNo = args.roomNo === undefined ? '' : args.roomNo;
        params.needSocket = args.needSocket === true;
        params.quietOnly = args.quietOnly === true;
        if (typeof args.hours === 'number' && args.hours > 0 && args.hours <= 6) {
          params.hours = args.hours;
        }
        const plan: AgentPlan = { intent: IntentType.QUERY_ROOMS, params: params, remindInMinutes: 0 };
        return plan;
      }
      if (call.function.name === 'reserveRoom') {
        const args: ReserveRoomArgs = JSON.parse(call.function.arguments) as ReserveRoomArgs;
        const params: RoomQueryParams = defaultParams();
        params.building = args.building === undefined ? '' : args.building;
        params.roomNo = args.roomNo === undefined ? '' : args.roomNo;
        if (typeof args.hours === 'number' && args.hours > 0 && args.hours <= 6) {
          params.hours = args.hours;
        }
        const plan: AgentPlan = { intent: IntentType.RESERVE_ROOM, params: params, remindInMinutes: 0 };
        return plan;
      }
      if (call.function.name === 'setReminder') {
        const args: SetReminderArgs = JSON.parse(call.function.arguments) as SetReminderArgs;
        const minutes: number = args.minutes === undefined ? 45 : args.minutes;
        const plan: AgentPlan = {
          intent: IntentType.SET_REMINDER,
          params: defaultParams(),
          remindInMinutes: minutes
        };
        return plan;
      }
      return null;
    } catch (err) {
      Logger.error('LLMClient', `解析失败：${JSON.stringify(err)}`);
      return null;
    }
  }
}
