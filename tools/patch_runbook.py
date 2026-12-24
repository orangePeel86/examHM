# -*- coding: utf-8 -*-
"""给运行说明追加第 7 节：换机部署清单 + API 连接状态说明。"""
import io

p = r'C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat\运行说明.md'
s = io.open(p, encoding='utf-8').read()

if '## 7. 换一台电脑能不能直接跑' not in s:
    s += """
## 7. 换一台电脑能不能直接跑

结论：**能**，工程里没有绑死本机的路径、IP 或签名，API Key 也写在代码里。但要满足下面 3 个前提。

### 7.1 换机清单

| 项 | 现状 | 换机时要做什么 |
| --- | --- | --- |
| 代码路径 | `ets/` 下没有任何 `D:\\`、`127.0.0.1`、`localhost` 硬编码 | 不用改，整个 `SeatRadar/` 拷过去即可 |
| SDK 路径 | `local.properties` 为空 | 用 DevEco 打开工程，会自动生成并指向那台机器的 SDK |
| 依赖 | 只有 `@ohos/hypium 1.0.19`（devDependencies） | 首次打开让 ohpm 同步一次，没网就先连上网再打开 |
| SDK 版本 | `compatibleSdkVersion 5.0.0(12)` | 对方 SDK 必须 ≥ API 12，低于 12 编译不过 |
| 签名 | `signingConfigs: []`（空） | **IDE 直接点 Run 会报 `[E001005] Device not found`**，两条路见 7.2 |
| API Key | 已内置在 `Constants.ets` | 不用改，网络通就能演示 |

### 7.2 两条能跑起来的路

1. **自动签名（图形化，推荐给老师/同学）**：DevEco → File → Project Structure → Signing Configs → 勾选 Automatically generate signature → 登录华为账号 → 选真机或模拟器 → Run。
2. **命令行装未签名包（本项目已验证的方式）**：先起模拟器，再
   ```
   E:\\DevEco Studio\\sdk\\default\\openharmony\\toolchains\\hdc.exe install -r entry\\build\\default\\outputs\\default\\entry-default-unsigned.hap
   hdc shell aa start -a EntryAbility -b com.seatradar.app
   ```
   编译命令见第 2 节，装包细节见第 3 节。

### 7.3 API 不是“一直连着”的状态

- 它是**逐条请求**：说一句话 → 发一次 POST（连接超时 4s、读超时 8s）→ 返回即结束。不保持长连接、无登录态、不跨启动复用。
- 断网 / Key 被删 / 账户欠费或额度耗尽 → 立刻降级成本地规则，胶囊显示「本次降级 · 本地」，结果照样出，但这一步没走模型。
- 每次打开 App 都不等于“已连上”，**必须真发一句话、看到胶囊变「在线」，才算这次用上了模型**。
- Key 本身不会自动过期，只要账户有余额就一直有效；演示完建议去控制台重置一次，防外传。
"""
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

print('第7节已写入:', '## 7. 换一台电脑能不能直接跑' in io.open(p, encoding='utf-8').read())
