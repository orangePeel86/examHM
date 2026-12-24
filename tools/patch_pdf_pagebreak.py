# -*- coding: utf-8 -*-
"""给 build_pdf.py 增加 <!--pagebreak--> 标记支持（强制分页）。"""
import io

p = r'C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat\SeatRadar\tools\build_pdf.py'
s = io.open(p, encoding='utf-8').read()

marker = 'if stripped.startswith("```"):'
insert = '''if stripped.startswith("<!--pagebreak"):
            flush()
            out.append(PageBreak())
            i += 1
            continue

        '''
assert marker in s
if '<!--pagebreak' not in s:
    s = s.replace(marker, insert + marker, 1)
    io.open(p, 'w', encoding='utf-8', newline='').write(s)

print('已支持 pagebreak 标记:', s.count('<!--pagebreak') >= 1)
