import os
import re
import glob

ROOT = r"D:\Desktop\SeatRadar\entry\src\main\ets"
problems = []
files = glob.glob(os.path.join(ROOT, "**", "*.ets"), recursive=True)
files += glob.glob(r"D:\Desktop\SeatRadar\entry\src\ohosTest\**\*.ets", recursive=True)

for f in files:
    src = open(f, encoding="utf-8").read()
    # 1) 括号平衡（忽略字符串内容）
    cleaned = re.sub(r"//.*", "", src)
    cleaned = re.sub(r"'(?:[^'\\]|\\.)*'", "''", cleaned)
    cleaned = re.sub(r"\"(?:[^\"\\]|\\.)*\"", '""', cleaned)
    cleaned = re.sub(r"`(?:[^`\\]|\\.)*`", "``", cleaned)
    cleaned = re.sub(r"/\*[\s\S]*?\*/", "", cleaned)
    for open_ch, close_ch in (("{", "}"), ("(", ")"), ("[", "]")):
        if cleaned.count(open_ch) != cleaned.count(close_ch):
            problems.append(f"{os.path.basename(f)}: {open_ch}{close_ch} 不平衡 "
                            f"({cleaned.count(open_ch)} vs {cleaned.count(close_ch)})")
    # 2) import 路径存在性
    for m in re.finditer(r"from\s+'(\.[^']+)'", src):
        rel = m.group(1)
        target = os.path.normpath(os.path.join(os.path.dirname(f), rel))
        if not os.path.exists(target + ".ets") and not os.path.exists(target + ".ts"):
            problems.append(f"{os.path.basename(f)}: import 找不到 {rel}")

print("checked files:", len(files))
print("problems:", len(problems))
for p in problems:
    print(" -", p)
