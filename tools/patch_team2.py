# -*- coding: utf-8 -*-
"""把三人分工表从 01 文末移到 02 开头（每份文档单独起页，避免标题孤行）。"""
import io

base = r'C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat\文档'

TEAM_TABLE = """## 0. 团队与分工

| 成员 | 角色 | 主要负责 | 具体产出 |
| --- | --- | --- | --- |
| 刘梓杰 | 队长 · Agent 链路 | `agent/`、`service/LLMClient` | `AgentEngine` 主链路与异常降级、`ToolRegistry` 工具白名单与参数校验、`LLMClient` 的 function calling、`FallbackPlanner` 本地规则规划器、`ResultComposer` 打分（0.40 空置率 / 0.35 距离 / 0.15 插座 / 0.10 安静度）；进度统筹、代码评审、现场主讲 |
| 林佳伟 | 表现层与交互 | `pages/`、`components/` | 引导页三屏、底部三 Tab 容器与自绘底栏高亮、助手页对话流与结果卡片、找教室页筛选联动、`RoomCard` / `SeatGrid` 组件；配色与真机走查（修掉 8 位色被当成不透明黄的整块荧光、Tab 与筛选 chip 点击不重绘两处问题） |
| 刘粮顼 | 数据、验证与交付 | `model/`、`repository/`、`service/Reminder*`、`tools/` | `Models` 领域模型、`RoomRepository` 的 Mock 课表与占用率、座位图生成规则（8 列、靠窗与插座判定）、`ReminderStore` 与 `NotificationService`、三个自检脚本（座位一致性 / 括号与导入 / 静态检查）、12 张运行截图与文档排版、合并 PDF 与提交包 |

"""

# 1) 01：删掉文末附录与分页标记，改指向
p1 = base + r'\01-选题论证.md'
s = io.open(p1, encoding='utf-8').read()
i = s.find('<!--pagebreak-->')
if i >= 0:
    s = s[:i].rstrip('\n') + '\n'
s = s.replace('（按贡献度排序，分工见文末）', '（分工见《需求文档》第 0 节）')
io.open(p1, 'w', encoding='utf-8', newline='').write(s)

# 2) 02：在正文一级标题前插入团队表
p2 = base + r'\02-需求文档.md'
s2 = io.open(p2, encoding='utf-8').read()
if '## 0. 团队与分工' not in s2:
    pos = s2.find('\n## ')
    s2 = s2[:pos + 1] + TEAM_TABLE + s2[pos + 1:]
    io.open(p2, 'w', encoding='utf-8', newline='').write(s2)

print('01 残留附录:', '附：三人分工' in io.open(p1, encoding='utf-8').read())
print('01 指向已改:', '第 0 节' in io.open(p1, encoding='utf-8').read())
print('02 团队节:', '## 0. 团队与分工' in io.open(p2, encoding='utf-8').read())
