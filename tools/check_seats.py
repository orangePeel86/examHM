"""镜像验证：座位图的空位数必须与列表卡片的 freeSeats 完全一致。"""

SEEDS = [
    ("3-101", "3号楼", "101", 1, 64, True, 120),
    ("3-205", "3号楼", "205", 2, 48, True, 260),
    ("3-302", "3号楼", "302", 3, 40, False, 340),
    ("3-408", "3号楼", "408", 4, 120, True, 430),
    ("3-506", "3号楼", "506", 5, 32, False, 520),
    ("1-201", "1号楼", "201", 2, 80, True, 680),
    ("1-305", "1号楼", "305", 3, 56, False, 760),
    ("1-402", "1号楼", "402", 4, 24, True, 830),
    ("2-101", "2号楼", "101", 1, 64, True, 300),
    ("2-304", "2号楼", "304", 3, 40, False, 380),
    ("2-402", "2号楼", "402", 4, 32, True, 420),
    ("4-102", "4号楼", "102", 1, 88, True, 900),
    ("4-205", "4号楼", "205", 2, 32, True, 960),
    ("4-306", "4号楼", "306", 3, 48, True, 1020),
    ("5-201", "5号楼", "201", 2, 72, False, 1100),
    ("5-303", "5号楼", "303", 3, 40, True, 1180),
]


def occupancy_rate(seed, hour):
    room_no, floor = seed[2], seed[3]
    if hour >= 23 or hour < 7:
        return 0.88
    if hour >= 19:
        return 0.85 + (floor % 3) * 0.04
    if hour < 8:
        return 0.12
    if hour in (12, 13):
        return 0.15
    seed_num = (ord(room_no[2]) + floor * 7 + hour * 13) % 10
    return 0.30 + seed_num * 0.06


def js_round(x):
    # JS Math.round: .5 向上
    import math
    return math.floor(x + 0.5)


def hash_str(text):
    h = 7
    for ch in text:
        h = (h * 31 + ord(ch)) % 2147483647
    return 97 if h <= 0 else h


def shuffled(n, salt):
    arr = list(range(n))
    s = salt % 2147483647
    for i in range(n - 1, 0, -1):
        s = (s * 16807) % 2147483647
        j = s % (i + 1)
        arr[i], arr[j] = arr[j], arr[i]
    return arr


bad = 0
for hour in range(0, 24):
    for seed in SEEDS:
        cap = seed[4]
        rate = occupancy_rate(seed, hour)
        occupied = js_round(cap * rate)
        free_list = max(cap - occupied, 0)

        cols = 8
        rows = -(-cap // cols)
        total = rows * cols
        occupied_seats = js_round(total * rate)
        order = shuffled(total, hash_str(seed[0] + str(hour)))
        taken = [False] * total
        for i in range(min(occupied_seats, total)):
            taken[order[i]] = True
        free_map = sum(1 for t in taken if not t)

        if free_list != free_map:
            bad += 1
            print("不一致", seed[0], hour, free_list, free_map)

print("组合数:", 24 * len(SEEDS), "不一致:", bad)
