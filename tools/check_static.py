import glob
import json
import re

ROOT = r"C:\Users\橘子皮\Doubao\chats\2026-12-21\new-chat\SeatRadar"

ok = True
for p in glob.glob(ROOT + r"\**\*.json", recursive=True):
    try:
        json.load(open(p, encoding="utf-8"))
    except Exception as e:
        ok = False
        print("JSON ERROR", p, e)

# json5 files: brace balance only (comments allowed)
for p in glob.glob(ROOT + r"\**\*.json5", recursive=True):
    s = re.sub(r"//.*", "", open(p, encoding="utf-8").read())
    for a, b in [("{", "}"), ("[", "]")]:
        if s.count(a) != s.count(b):
            ok = False
            print("UNBALANCED", p, a, s.count(a), s.count(b))

for p in glob.glob(ROOT + r"\**\*.ets", recursive=True):
    s = open(p, encoding="utf-8").read()
    s = re.sub(r"//.*", "", s)
    s = re.sub(r"/(?:\*.*?\*/)", "", s, flags=re.S)
    s = re.sub(r"'(?:\\.|[^'\\])*'", "''", s)
    s = re.sub(r'"(?:\\.|[^"\\])*"', '""', s)
    for a, b in [("{", "}"), ("(", ")"), ("[", "]")]:
        if s.count(a) != s.count(b):
            ok = False
            print("UNBALANCED", p, a, s.count(a), s.count(b))

print("ets files:", len(glob.glob(ROOT + r"\**\*.ets", recursive=True)))
print("RESULT:", "OK" if ok else "PROBLEMS FOUND")
