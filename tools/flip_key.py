# -*- coding: utf-8 -*-
"""临时切换 Constants 里的 API Key：带参数=写入，无参数=还原占位符。"""
import io
import sys

p = r'D:\Desktop\SeatRadar\entry\src\main\ets\common\Constants.ets'
s = io.open(p, encoding='utf-8').read()
out = []
for ln in s.split('\n'):
    if ln.strip().startswith('static readonly LLM_API_KEY'):
        indent = ln[:len(ln) - len(ln.lstrip())]
        key = sys.argv[1] if len(sys.argv) > 1 else 'sk-REPLACE_WITH_YOUR_KEY'
        out.append(indent + "static readonly LLM_API_KEY: string = '" + key + "';")
    else:
        out.append(ln)
io.open(p, 'w', encoding='utf-8', newline='').write('\n'.join(out))
cur = [l for l in out if 'LLM_API_KEY: string' in l][0]
print('已写入，长度 =', len(cur.split("'")[1]))
