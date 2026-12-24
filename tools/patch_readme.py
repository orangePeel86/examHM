# -*- coding: utf-8 -*-
"""删除 README 的「六、已知限制」整节，并把原来的「七、提交建议」升为第六章。"""
import io

p = r'D:\Desktop\SeatRadar\README.md'
lines = io.open(p, encoding='utf-8').read().split('\n')

start = next(i for i, l in enumerate(lines) if l.strip() == '## 六、已知限制')
end = next(i for i, l in enumerate(lines) if l.strip() == '## 七、提交建议')

del lines[start:end]
for i, l in enumerate(lines):
    if l.strip() == '## 七、提交建议':
        lines[i] = '## 六、提交建议'

text = '\n'.join(lines)
io.open(p, 'w', encoding='utf-8', newline='').write(text)
print('删掉行数:', end - start)
print('残留「已知限制」:', '已知限制' in text)
print('章节:', [l for l in text.split('\n') if l.startswith('## ')])
