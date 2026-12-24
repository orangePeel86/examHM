# 空座雷达 SeatRadar

> 鸿蒙 Agentic 开发课程 · 期末综合大作业工程
> 一句话：说一句"想找个安静有插座的地方坐两小时"，Agent 自己查课表、查占用、排距离，给出 3 间能坐的教室，并直接进座位图选座、设换教室提醒。

## 一、怎么跑起来

1. **环境**：DevEco Studio 5.0.0 Release 及以上，SDK `5.0.0(12)`，真机（HarmonyOS NEXT）或 Phone 模拟器。
2. **打开工程**：`File > Open` 选择本目录，等待 `Sync` 完成（首次会拉 `@ohos/hypium`）。
3. **配置大模型（关键）**：打开 `entry/src/main/ets/common/Constants.ets`，把
   ```ts
   static readonly LLM_API_KEY: string = 'sk-REPLACE_WITH_YOUR_KEY';
   ```
   换成你自己的 OpenAI 兼容 Key（默认地址是 DeepSeek，可改成任意兼容网关）。**不改也能跑**——会自动走本地规则规划器，界面顶部显示"本地模式"。
   也可以在「我的」页打开**强制本地模式**开关，不请求云端直接演示降级链路。
4. **签名**：`Project Structure > Signing Configs > 勾选自动生成签名`（需登录已实名认证的华为账号）。
5. **运行**：选中 `entry` 模块，Run。首屏是引导页，点「开始使用」进入三 Tab 主界面；首次点"提醒"会弹通知授权。

## 二、页面结构（4 个路由页 + 2 个组件）

```
Onboarding（引导，3 屏）
  └─ Main（底部三 Tab）
       ├─ 助手   Index      对话 + 结果卡片 + 快捷指令
       ├─ 找教室 ManualPage 楼栋/插座/安静/时长筛选、三种排序、空态
       └─ 我的   ProfilePage 提醒台账（可取消）、强制本地模式、通知权限、关于
  └─ RoomDetailPage（座位图）
       讲台 + 8 列座位网格：可坐/已占/我选的三种状态，插座标记，点选看靠窗与否，一键设 45 分钟提醒
```

共用组件：`components/RoomCard`（空置率进度条 + 剩余座位 + 步行距离）、`components/SeatGrid`（座位网格）。

**两条入口同源**：AI 页和手动页都走 `RoomRepository` + `ResultComposer`，所以"剩 N 座"与座位图里的空位数量严格一致（已用 `tools/check_seats.py` 对 8 间教室 × 24 小时做过镜像校验）。

## 三、目录结构

```
entry/src/main/ets/
├── entryability/EntryAbility.ets     入口 Ability，加载引导页
├── model/Models.ets                  领域模型：Room / Seat / SeatMap / ReminderRecord + @Observed ChatMessage
├── common/                           Constants（密钥/超时）· Logger
├── repository/RoomRepository.ets     IRoomDataSource 实现：Mock 8 间教室 + 课表 + 座位图生成
├── service/
│   ├── LLMClient.ets                 function calling：意图识别 + 槽位抽取
│   ├── NotificationService.ets       通知权限申请 / 定时发布 / 取消
│   └── ReminderStore.ets             提醒台账（写入/取消，UI 用 AppStorage 版本号刷新）
├── agent/
│   ├── AgentEngine.ets               主链路 + 失败降级 + 请求去重 + 强制本地模式
│   ├── ToolRegistry.ets              工具白名单调度 + 参数校验
│   ├── FallbackPlanner.ets           本地规则规划器（降级链路）
│   └── ResultComposer.ets            打分 / 排序 / 理由 / 自然语言合成
├── components/
│   ├── RoomCard.ets                  教室卡（空置率条 + 标签 + 跳座位图）
│   └── SeatGrid.ets                  座位网格（可点选、插座标记、图例配色）
└── pages/
    ├── Onboarding.ets                引导页（3 屏）
    ├── Main.ets                      底部三 Tab 容器
    ├── Index.ets                     助手 Tab（对话）
    ├── ManualPage.ets                找教室 Tab（手动筛选）
    ├── ProfilePage.ets               我的 Tab（提醒 / 设置）
    └── RoomDetailPage.ets            座位图 + 选座 + 提醒
```

## 四、Agent 链路（答辩要能指着讲）

```
用户一句话
  → LLMClient.detectIntent()      模型只输出"调哪个工具 + 参数 JSON"
  → ToolRegistry.dispatch()       白名单：queryRooms / setReminder，参数逐个校验
  → RoomRepository.query()        真实数据只从这里来（现在是 Mock，可整体替换）
  → ResultComposer                0.40 空置率 + 0.35 距离 + 0.15 插座 + 0.10 安静度，取 Top3
  → AgentResult → Index 渲染卡片
任一环节异常（无 Key / 断网 / 超时 / 非 200 / 没给 tool_call / 用户手动开本地模式）
  → FallbackPlanner.plan()        只替换"参数从哪来"，共用同一个 ResultComposer
```

**为什么不把"生成答案"交给模型**：模型编造教室和座位数是最致命的幻觉。这里模型只做"翻译"，数字与排序由确定性代码产生，所以联网与降级两条链路的排序完全一致。

**座位图为什么可信**：`seatsOf()` 与 `query()` 共用同一个占用率函数，先按占用数洗牌选座，再渲染，所以"卡片写剩 12 座，座位图里就真有 12 个空位"。

## 五、测试

```bash
# 编译（在工程根目录）
hvigorw --mode module -p product=default assembleHap --no-daemon

# 纯逻辑单测：打分权重 + 规则降级槽位抽取
hvigorw --mode module -p module=entry@ohosTest test --no-daemon

# 离线自检（不需要 DevEco）
python tools/check_static.py    # JSON 合法性 + 括号平衡
python tools/check_ui.py        # 导入路径 / 括号 / 组件引用
python tools/check_seats.py     # 座位图空位数 = 列表空位数（8 间 × 24 小时）
```

手工用例见 `../文档/04-测试与验证.md`（7 条：主流程 / 多轮追问 / 通知 / 空态 / 断网降级 / 手动页一致性 / 座位图选座）。

## 六、已知限制（诚实清单，答辩主动说）

- **占用数据是 Mock**：`occupancyRate()` 用"教室 id + 楼层 + 小时"算确定性占用率，19:00 之后统一按满座处理（专门用来演示空态）。接真实数据只需实现 `IRoomDataSource`。
- **座位图是规则布局**：8 列等宽网格 + 靠墙两列算"靠窗"，不是教务真实平面图；真实数据到位后可换成 `seatsOf()` 返回的点位坐标。
- **未接小艺意图框架 / 服务卡片 / 碰一碰**：需要企业开发者账号与额外配置，属于加分项 P1–P4，方案与理由写在选题论证里。
- **密钥处理**：作业版直接写在 `Constants.ets`，上架前必须改为服务端下发短期 token 或 `Preferences` 读取，且不要提交到 git。
- 本工程由代码生成，**未在 DevEco 中实机编译**，首次 Sync 可能提示个别 API 版本差异（如 `deliveryTime` 需 API 11+），按提示微调即可。

## 七、提交建议

按 `../文档/05-发布准备与答辩.md` 第七节的 8 次提交推进，不要一次性上传；AI 辅助的代码在 commit message 里标注 `[AI辅助: ...]`，答辩时能逐行解释 `AgentEngine.run` 的 `try/catch/finally` 与 `pending` 去重。

## 文档与截图

| 内容 | 位置 |
| --- | --- |
| 选题论证 | docs/01-选题论证.md |
| 需求文档 | docs/02-需求文档.md |
| 技术实现说明 | docs/03-技术实现说明.md |
| 测试与验证 | docs/04-测试与验证.md |
| 发布准备与答辩 | docs/05-发布准备与答辩.md |
| 架构与 Agent 链路图 | docs/架构与Agent链路.html |
| 合并文档（PDF，11 页） | docs/空座雷达-合并文档.pdf |
| 运行截图（12 张） | screenshots/ |
| 运行步骤 / 换机部署 / 模型接入 | 运行说明.md |
| 提交清单 | 交付清单.md |

> 仓库内的 `Constants.ets` 只保留 `sk-REPLACE_WITH_YOUR_KEY` 占位符；真实 Key 请仿照 `运行说明.md` 第 6 节填入本地文件，不要提交。
