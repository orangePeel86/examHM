# -*- coding: utf-8 -*-
"""补三人团队与分工：改 01 封面块、05 的“本人”表述、交付清单。"""
import io

base = r'C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat'

# ---------- 01 选题论证：题目下方补团队 ----------
p1 = base + r'\文档\01-选题论证.md'
s = io.open(p1, encoding='utf-8').read()
old = '> 交付物 2｜25 分｜一页以内'
new = ('> 交付物 2｜25 分｜一页以内\n'
       '>\n'
       '> 团队（3 人）：刘梓杰（队长）、林佳伟、刘粮顼')
assert old in s
s = s.replace(old, new, 1)

if '## 附：三人分工' not in s:
    s = s.rstrip('\n') + """

## 附：三人分工

| 成员 | 角色 | 主要负责 | 具体产出 |
| --- | --- | --- | --- |
| 刘梓杰 | 队长 · Agent 链路 | `agent/`、`service/LLMClient` | `AgentEngine` 主链路与异常降级、`ToolRegistry` 工具白名单与参数校验、`LLMClient` 的 function calling、`FallbackPlanner` 本地规则规划器、`ResultComposer` 打分（0.40 空置率 / 0.35 距离 / 0.15 插座 / 0.10 安静度）；进度统筹、代码评审、现场主讲 |
| 林佳伟 | 表现层与交互 | `pages/`、`components/` | 引导页三屏、底部三 Tab 容器与自绘底栏高亮、助手页对话流与结果卡片、找教室页筛选联动、`RoomCard` / `SeatGrid` 组件；配色与真机走查（修掉 8 位色被当成不透明黄的整块荧光、Tab 与筛选 chip 点击不重绘两处问题） |
| 刘粮顼 | 数据、验证与交付 | `model/`、`repository/`、`service/Reminder*`、`tools/` | `Models` 领域模型、`RoomRepository` 的 Mock 课表与占用率、座位图生成规则（8 列、靠窗与插座判定）、`ReminderStore` 与 `NotificationService`、三个自检脚本（座位一致性 / 括号与导入 / 静态检查）、12 张运行截图与文档排版、合并 PDF 与提交包 |
"""
io.open(p1, 'w', encoding='utf-8', newline='').write(s)

# ---------- 05 发布准备：把“本人”换成队长 ----------
p5 = base + r'\文档\05-发布准备与答辩.md'
s5 = io.open(p5, encoding='utf-8').read()
before = s5
s5 = s5.replace('Agent 链路、打分逻辑、降级策略为本人设计与逐行调试',
                'Agent 链路、打分逻辑、降级策略由刘梓杰（队长）设计与逐行调试')
io.open(p5, 'w', encoding='utf-8', newline='').write(s5)

# ---------- 交付清单：加团队分工、去掉与事实不符的旧话 ----------
p6 = base + r'\交付清单.md'
s6 = io.open(p6, encoding='utf-8').read()
lines = s6.split('\n')
# 去掉“工程由代码生成、未在 DevEco 实机编译”那条
lines = [l for l in lines if '未在 DevEco 实机编译' not in l]
s6 = '\n'.join(lines)

team = """
## 团队（3 人）

| 成员 | 角色 | 分工 |
| --- | --- | --- |
| 刘梓杰 | 队长 | Agent 主链路（`AgentEngine` / `ToolRegistry` / `LLMClient` / `FallbackPlanner` / `ResultComposer`）、打分与降级策略、进度统筹、现场主讲 |
| 林佳伟 | 表现层 | 引导页三屏、三 Tab 容器与底栏高亮、助手页对话流、找教室筛选联动、`RoomCard` / `SeatGrid`、配色与真机走查 |
| 刘粮顼 | 数据与验证 | 领域模型与 `RoomRepository`、座位图生成规则、提醒台账与通知服务、三个自检脚本、截图与文档排版、合并 PDF 与提交包 |
"""
if '## 团队（3 人）' not in s6:
    s6 = s6.rstrip('\n') + '\n' + team
io.open(p6, 'w', encoding='utf-8', newline='').write(s6)

print('01 团队块:', '团队（3 人）：刘梓杰' in io.open(p1, encoding='utf-8').read())
print('01 分工节:', '## 附：三人分工' in io.open(p1, encoding='utf-8').read())
print('05 改写:', '刘梓杰（队长）设计与逐行调试' in io.open(p5, encoding='utf-8').read(), '本人残留:', '本人' in io.open(p5, encoding='utf-8').read())
print('交付清单团队表:', '## 团队（3 人）' in io.open(p6, encoding='utf-8').read(), '| 旧断言已删:', '未在 DevEco 实机编译' not in io.open(p6, encoding='utf-8').read())
