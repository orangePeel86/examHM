# -*- coding: utf-8 -*-
"""修正运行说明里「验证完还原占位符」这句，避免与包内保留 Key 矛盾。"""
import io

p = r'C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat\运行说明.md'
s = io.open(p, encoding='utf-8').read()
old = '验证完用 `tools/flip_key.py` 还原占位符即可。'
new = '验证完用 `tools/flip_key.py`（不带参数）就能还原占位符；当前提交版本保留可用 Key 供演示，不需要还原。'
assert old in s, '找不到目标句子'
io.open(p, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
print('已修正:', new in io.open(p, encoding='utf-8').read())
