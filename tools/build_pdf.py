"""把 5 份 Markdown 文档合成一份可直接提交的 A4 PDF。

用法：python tools/build_pdf.py
输出：../期末大作业-空座雷达（合并文档）.pdf

只处理本项目文档用到的 Markdown 子集：标题、段落、无序/有序列表、表格、
引用、代码块、分隔线、**加粗**、`行内代码`。mermaid 流程图替换为矢量流程图。
"""

import os
import re

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    BaseDocTemplate,
    Frame,
    HRFlowable,
    KeepTogether,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DOC_DIR = os.path.join(os.path.dirname(ROOT), "文档")
OUT = os.path.join(os.path.dirname(ROOT), "期末大作业-空座雷达（合并文档）.pdf")

# 颜色
INK = colors.HexColor("#1F2937")
MUTED = colors.HexColor("#6B7280")
BRAND = colors.HexColor("#1F6FEB")
BRAND_LT = colors.HexColor("#E8F0FE")
LINE = colors.HexColor("#D8DEE9")
WARN = colors.HexColor("#B45309")
WARN_BG = colors.HexColor("#FFFBF0")

FONT_DIR = r"C:\Windows\Fonts"
pdfmetrics.registerFont(TTFont("YaHei", os.path.join(FONT_DIR, "msyh.ttc"), subfontIndex=0))
pdfmetrics.registerFont(TTFont("YaHeiBd", os.path.join(FONT_DIR, "msyhbd.ttc"), subfontIndex=0))
pdfmetrics.registerFontFamily("YaHei", normal="YaHei", bold="YaHeiBd", italic="YaHei", boldItalic="YaHeiBd")

PAGE_W, PAGE_H = A4
MARGIN_X = 19 * mm
MARGIN_TOP = 17 * mm
MARGIN_BOTTOM = 18 * mm
USABLE = PAGE_W - 2 * MARGIN_X

S = {
    "h1": ParagraphStyle("h1", fontName="YaHeiBd", fontSize=17, leading=24, textColor=INK,
                         spaceBefore=0, spaceAfter=2),
    "kicker": ParagraphStyle("kicker", fontName="YaHei", fontSize=8.6, leading=13, textColor=BRAND),
    "h2": ParagraphStyle("h2", fontName="YaHeiBd", fontSize=11.8, leading=18, textColor=BRAND,
                         spaceBefore=9, spaceAfter=3, keepWithNext=1),
    "h3": ParagraphStyle("h3", fontName="YaHeiBd", fontSize=10.2, leading=16, textColor=INK,
                         spaceBefore=5, spaceAfter=3, keepWithNext=1),
    "body": ParagraphStyle("body", fontName="YaHei", fontSize=9.2, leading=14.2, textColor=colors.HexColor("#374151"),
                           alignment=TA_LEFT, wordWrap="CJK", spaceBefore=1.5, spaceAfter=1.5),
    "bullet": ParagraphStyle("bullet", fontName="YaHei", fontSize=9.2, leading=14.0,
                             textColor=colors.HexColor("#374151"), leftIndent=13, bulletIndent=2,
                             spaceBefore=1, spaceAfter=1, alignment=TA_LEFT, wordWrap="CJK"),
    "quote": ParagraphStyle("quote", fontName="YaHei", fontSize=8.6, leading=13.4, textColor=MUTED,
                            leftIndent=8, spaceBefore=2, spaceAfter=4),
    "code": ParagraphStyle("code", fontName="Courier", fontSize=7.6, leading=10.6,
                           textColor=colors.HexColor("#24292F"), leftIndent=6, spaceBefore=3, spaceAfter=5),
    "cell": ParagraphStyle("cell", fontName="YaHei", fontSize=8.1, leading=11.8,
                           textColor=colors.HexColor("#374151"), alignment=TA_LEFT, wordWrap="CJK"),
    "cellh": ParagraphStyle("cellh", fontName="YaHeiBd", fontSize=8.1, leading=11.8, textColor=BRAND,
                            wordWrap="CJK"),
}

SECTIONS = [
    ("一", "选题论证", "01-选题论证.md"),
    ("二", "需求文档", "02-需求文档.md"),
    ("三", "技术实现说明", "03-技术实现说明.md"),
    ("四", "测试与验证", "04-测试与验证.md"),
    ("五", "发布准备与答辩", "05-发布准备与答辩.md"),
    ("六", "体验测试与优化", "06-体验测试与优化.md"),
]


# ---------- 行内标记 ----------
def inline(text: str) -> str:
    text = text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)

    def code_span(m):
        s = m.group(1)
        face = "YaHei" if re.search(r"[\u4e00-\u9fff]", s) else "Courier"
        return f'<font name="{face}" color="#1F4E79">{s}</font>'

    text = re.sub(r"`([^`]+)`", code_span, text)
    text = re.sub(r"\[([^\]]+)\]\((?:[^)]+)\)", r"\1", text)
    return text


# ---------- 表格 ----------
def build_table(rows):
    header, body = rows[0], rows[1:]
    ncols = len(header)
    ncols = max(ncols, max((len(r) for r in body), default=ncols))

    def normalized(r):
        return [*r, *([""] * (ncols - len(r)))]

    cell_style = S["cell"]
    if ncols >= 5:
        fs = 7.5
    elif ncols == 4:
        fs = 7.8
    else:
        fs = 8.1
    cell_style = ParagraphStyle("c", parent=S["cell"], fontSize=fs, leading=fs * 1.62)
    head_style = ParagraphStyle("ch", parent=S["cellh"], fontSize=fs, leading=fs * 1.62)

    # 按各列「最长单元格」估算所需宽度，再等比缩放到可用宽度；全空列给固定窄宽（如待填的"实际"列）
    maxlens = [max(len(r[i]) if i < len(r) else 0 for r in rows) for i in range(ncols)]
    fixed = 34.0 * sum(1 for m in maxlens if m == 0)
    remain = USABLE - fixed
    need = [0.0 if m == 0 else 10.0 + fs * min(m, 22) for m in maxlens]
    total = sum(need) or 1.0
    widths = [(34.0 if d == 0 else max(46.0, d / total * remain)) for d in need]
    if sum(widths) > USABLE:  # 兜底：等比压缩到可用宽度
        widths = [w * USABLE / sum(widths) for w in widths]

    data = [[Paragraph(inline(c), head_style) for c in normalized(header)]]
    for r in body:
        data.append([Paragraph(inline(c), cell_style) for c in normalized(r)])

    table = Table(data, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), BRAND_LT),
        ("GRID", (0, 0), (-1, -1), 0.4, LINE),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4),
        ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 3.0),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 3.0),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#FAFBFD")]),
    ]))
    # 小表整体不拆页，避免页底只剩表头或一行
    if len(data) <= 7:
        return [KeepTogether([Spacer(1, 3), table, Spacer(1, 4)])]
    return [Spacer(1, 3), table, Spacer(1, 4)]


# ---------- mermaid 替换为矢量流程图 ----------
def flow_diagram():
    steps = [
        "用户一句话",
        "意图识别\nLLMClient\nfunction calling",
        "工具调度\nToolRegistry\n白名单+校验",
        "数据查询\nRoomRepository\n当前占用",
        "结果合成\nResultComposer\n打分·理由",
        "呈现与提醒\n卡片 / 通知",
    ]
    box_w, arrow_w, h = 68, 11, 54
    cells, widths, styles = [], [], []
    col = 0
    for i, label in enumerate(steps):
        cells.append(Paragraph(label.replace("\n", "<br/>").replace("*", ""),
                               ParagraphStyle("f", fontName="YaHei", fontSize=7.1, leading=9.6,
                                              alignment=TA_CENTER, textColor=INK)))
        widths.append(box_w)
        styles += [("BACKGROUND", (col, 0), (col, 0), BRAND_LT), ("BOX", (col, 0), (col, 0), 0.7, BRAND)]
        col += 1
        if i != len(steps) - 1:
            cells.append(Paragraph("→", ParagraphStyle("a", fontName="YaHeiBd", fontSize=10,
                                                       alignment=TA_CENTER, textColor=BRAND)))
            widths.append(arrow_w)
            col += 1

    flow = Table([cells], colWidths=widths, rowHeights=[h], hAlign="LEFT")
    flow.setStyle(TableStyle(styles + [
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("LEFTPADDING", (0, 0), (-1, -1), 2),
        ("RIGHTPADDING", (0, 0), (-1, -1), 2),
    ]))

    note = Table([[Paragraph(
        "降级支路：无 Key / 断网 / 8s 超时 / 没给 tool_call → <b>FallbackPlanner</b> 用关键词 + 数字抽取产出"
        "<b>同构 AgentPlan</b>，下游一行不改。只替换“参数从哪来”，因此两条链路排序一致。",
        ParagraphStyle("n", fontName="YaHei", fontSize=7.4, leading=10.4, textColor=WARN))]],
        colWidths=[USABLE], hAlign="LEFT")
    note.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), WARN_BG),
        ("BOX", (0, 0), (-1, -1), 0.6, colors.HexColor("#F59E0B"), None, (2, 2)),
        ("LEFTPADDING", (0, 0), (-1, -1), 6),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))

    cap = Paragraph("图 1　Agent 链路：意图识别 → 工具调用 → 结果呈现（含降级）",
                    ParagraphStyle("cap", fontName="YaHei", fontSize=7.8, leading=11,
                                   alignment=TA_CENTER, textColor=MUTED))
    return [KeepTogether([Spacer(1, 2), flow, Spacer(1, 3), note, Spacer(1, 1), cap, Spacer(1, 4)])]


def bind_headings(flow):
    """把小标题与其后的表格/代码块绑在一起，避免标题孤零零留在页底。"""
    res, i = [], 0
    while i < len(flow):
        it = flow[i]
        style_name = getattr(getattr(it, "style", None), "name", "")
        if isinstance(it, Paragraph) and style_name in ("h2", "h3"):
            j = i + 1
            while j < len(flow) and isinstance(flow[j], Spacer):
                j += 1
            nxt = flow[j] if j < len(flow) else None
            if isinstance(nxt, KeepTogether):
                inner = getattr(nxt, "_content", [])
                nxt = next((x for x in inner if isinstance(x, Table)), None)
            if isinstance(nxt, Table):
                nrows = len(getattr(nxt, "_cellvalues", []))
                if 0 < nrows <= 12:
                    res.append(KeepTogether([it] + flow[i + 1:j + 1]))
                    i = j + 1
                    continue
        res.append(it)
        i += 1
    return res


# ---------- Markdown → flowables ----------
def parse_markdown(text):
    lines = text.splitlines()
    out = []
    i = 0
    para = []

    def flush():
        if para:
            out.append(Paragraph(inline(" ".join(para)), S["body"]))
            para.clear()

    while i < len(lines):
        raw = lines[i]
        line = raw.rstrip()
        stripped = line.strip()

        if stripped.startswith("```"):
            flush()
            fence = stripped[3:].strip()
            block = []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                block.append(lines[i])
                i += 1
            i += 1
            if fence.startswith("mermaid"):
                out.extend(flow_diagram())
            else:
                rows = []
                for l in block:
                    safe = (l.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;") or " ")
                    face = "YaHei" if re.search(r"[\u4e00-\u9fff]", l) else "Courier"
                    style = ParagraphStyle("cl", parent=S["code"], fontName=face, leading=11.2)
                    rows.append([Paragraph(safe, style)])
                box = Table(rows, colWidths=[USABLE], hAlign="LEFT")
                box.setStyle(TableStyle([
                    ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#F6F8FA")),
                    ("BOX", (0, 0), (-1, -1), 0.4, LINE),
                    ("LEFTPADDING", (0, 0), (-1, -1), 6),
                    ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                    ("TOPPADDING", (0, 0), (0, 0), 5),
                    ("TOPPADDING", (0, 1), (-1, -1), 0),
                    ("BOTTOMPADDING", (0, 0), (0, -2), 0),
                    ("BOTTOMPADDING", (0, -1), (-1, -1), 5),
                ]))
                box.spaceBefore = 4
                box.spaceAfter = 6
                out.append(box)
            continue

        if stripped.startswith("|"):
            flush()
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
                    rows.append(cells)
                i += 1
            if rows:
                out.extend(build_table(rows))
            continue

        if not stripped:
            flush()
            i += 1
            continue

        if stripped.startswith("---") and set(stripped) <= {"-", " "}:
            flush()
            out.append(Spacer(1, 4))
            out.append(HRFlowable(width="100%", thickness=0.6, color=LINE, spaceBefore=1, spaceAfter=6))
            i += 1
            continue

        if stripped.startswith("### "):
            flush()
            out.append(Paragraph(inline(stripped[4:]), S["h3"]))
            i += 1
            continue

        if stripped.startswith("## "):
            flush()
            out.append(Paragraph(inline(stripped[3:]), S["h2"]))
            i += 1
            continue

        if stripped.startswith("# "):
            flush()
            out.append(Paragraph(inline(stripped[2:]), S["h1"]))
            i += 1
            continue

        if stripped.startswith(">"):
            flush()
            body = stripped.lstrip("> ").strip()
            if body:
                out.append(Paragraph("｜" + inline(body), S["quote"]))
            i += 1
            continue

        m = re.match(r"^(\s*)[-*]\s+(.*)$", raw)
        if m:
            flush()
            out.append(Paragraph(inline(m.group(2)), S["bullet"], bulletText="·"))
            i += 1
            continue

        m = re.match(r"^(\s*)(\d+)[.)]\s+(.*)$", raw)
        if m:
            flush()
            style = ParagraphStyle("ol", parent=S["bullet"], leftIndent=17)
            out.append(Paragraph(inline(m.group(3)), style, bulletText=f"{m.group(2)}."))
            i += 1
            continue

        para.append(stripped)
        i += 1

    flush()
    return out


# ---------- 封面 ----------
def cover():
    story = [Spacer(1, 44)]
    story.append(Paragraph("鸿蒙 Agentic 开发课程 · 期末综合大作业", S["kicker"]))
    story.append(Spacer(1, 6))
    story.append(HRFlowable(width="100%", thickness=0.8, color=BRAND, spaceAfter=16))

    story.append(Paragraph("空座雷达 SeatRadar",
                           ParagraphStyle("t", fontName="YaHeiBd", fontSize=31, leading=42, textColor=INK)))
    story.append(Paragraph("从需求到上架 —— 基于 HarmonyOS NEXT 的校园空教室自习 Agent",
                           ParagraphStyle("st", fontName="YaHei", fontSize=11.6, leading=19, textColor=MUTED,
                                          spaceBefore=6)))
    story.append(Spacer(1, 26))

    rows = [["姓名", "", "学号", ""], ["班级", "", "日期", "2026 年 12 月"]]
    t = Table([[Paragraph(f"<font color='#6B7280'>{c}</font>", S["cell"]) if i % 2 == 0
                else Paragraph(c, S["cell"]) for i, c in enumerate(r)] for r in rows],
              colWidths=[38, USABLE * 0.34, 38, USABLE * 0.34 - 76], hAlign="LEFT")
    t.setStyle(TableStyle([
        ("LINEBELOW", (1, 0), (1, -1), 0.5, LINE),
        ("LINEBELOW", (3, 0), (3, -1), 0.5, LINE),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 8),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("LEFTPADDING", (0, 0), (-1, -1), 0),
    ]))
    story.append(t)
    story.append(Spacer(1, 30))

    story.append(Paragraph("本文档包含", ParagraphStyle("l", fontName="YaHeiBd", fontSize=9.6,
                                                       textColor=INK, spaceAfter=6)))
    items = [
        ["一", "选题论证：为什么这个题要用鸿蒙，而不是 Android / iOS / 小程序", "25 分"],
        ["二", "需求文档：用户画像、核心场景、MVP 与加分项", "10 分"],
        ["三", "技术实现说明：分层架构、Agent 链路、状态管理方案", "10 分"],
        ["四", "测试与验证：17 条用例、异常与边界处理", "10 分"],
        ["五", "发布准备与答辩：签名打包、上架文案、5 分钟演示脚本", "20 分"],
        ["六", "体验测试与优化：8 个问题的复现、修复与回归验证", "—"],
    ]
    data = []
    for no, name, score in items:
        data.append([Paragraph(no, ParagraphStyle("no", fontName="YaHeiBd", fontSize=9, textColor=BRAND,
                                                  alignment=TA_CENTER)),
                     Paragraph(name, S["cell"]),
                     Paragraph(score, ParagraphStyle("sc", fontName="YaHei", fontSize=8.4,
                                                     textColor=MUTED, alignment=TA_CENTER))])
    tt = Table(data, colWidths=[22, USABLE - 92, 70], hAlign="LEFT")
    tt.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("LINEBELOW", (0, 0), (-1, -2), 0.35, colors.HexColor("#EEF1F6")),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
        ("LEFTPADDING", (0, 0), (0, -1), 0),
    ]))
    story.append(tt)

    story.append(Spacer(1, 24))
    story.append(Paragraph(
        "配套产物：可运行 ArkTS 工程（26 个 ets，含 ohosTest 单测与分层 Service）、应用图标、"
        "架构与链路图（HTML）。工程运行说明见 SeatRadar/README.md。", S["quote"]))
    story.append(PageBreak())
    return story


# ---------- 页脚 ----------
def on_cover(canvas, doc):
    canvas.saveState()
    canvas.setFillColor(colors.HexColor("#F4F6FA"))
    canvas.rect(0, PAGE_H - 10 * mm, PAGE_W, 10 * mm, stroke=0, fill=1)
    canvas.restoreState()


def on_page(canvas, doc):
    canvas.saveState()
    canvas.setStrokeColor(LINE)
    canvas.setLineWidth(0.5)
    canvas.line(MARGIN_X, PAGE_H - MARGIN_TOP + 6, PAGE_W - MARGIN_X, PAGE_H - MARGIN_TOP + 6)
    canvas.setFont("YaHei", 7.6)
    canvas.setFillColor(MUTED)
    canvas.drawString(MARGIN_X, PAGE_H - MARGIN_TOP + 10, "空座雷达 SeatRadar · 期末综合大作业")
    canvas.drawRightString(PAGE_W - MARGIN_X, PAGE_H - MARGIN_TOP + 10, "HarmonyOS NEXT · ArkTS")
    canvas.line(MARGIN_X, MARGIN_BOTTOM - 4, PAGE_W - MARGIN_X, MARGIN_BOTTOM - 4)
    canvas.drawCentredString(PAGE_W / 2, MARGIN_BOTTOM - 14, f"第 {doc.page - 1} 页")
    canvas.restoreState()


def main():
    doc = BaseDocTemplate(OUT, pagesize=A4,
                          leftMargin=MARGIN_X, rightMargin=MARGIN_X,
                          topMargin=MARGIN_TOP, bottomMargin=MARGIN_BOTTOM,
                          title="空座雷达 SeatRadar · 期末综合大作业",
                          author="", subject="HarmonyOS NEXT Agentic 应用全流程实战")
    frame = Frame(MARGIN_X, MARGIN_BOTTOM, USABLE, PAGE_H - MARGIN_TOP - MARGIN_BOTTOM, id="main",
                  leftPadding=0, rightPadding=0, topPadding=0, bottomPadding=0)
    doc.addPageTemplates([
        PageTemplate(id="cover", frames=[frame], onPage=on_cover),
        PageTemplate(id="body", frames=[frame], onPage=on_page),
    ])

    story = cover()
    for idx, (no, title, filename) in enumerate(SECTIONS):
        path = os.path.join(DOC_DIR, filename)
        with open(path, encoding="utf-8") as f:
            text = f.read()
        # 丢掉原 md 的一级标题与紧随的引用行（分值标注单独渲染）
        lines = text.splitlines()
        body_start = 0
        while body_start < len(lines) and not lines[body_start].strip().startswith("# "):
            body_start += 1
        if body_start < len(lines):
            body_start += 1
        rest = "\n".join(lines[body_start:])

        kicker = ""
        m = re.search(r"^>\s*(.+)$", rest, flags=re.M)
        if m:
            kicker = m.group(1).strip()
            rest = rest.replace(m.group(0), "", 1)

        story.append(Paragraph(f"{no}、{title}", S["h1"]))
        if kicker:
            story.append(Paragraph(kicker, S["quote"]))
        story.append(HRFlowable(width="100%", thickness=0.7, color=BRAND, spaceBefore=2, spaceAfter=8))
        story.extend(parse_markdown(rest))
        if idx < 3:
            story.append(PageBreak())
        if idx < len(SECTIONS) - 1:
            story.append(Spacer(1, 12))

    # 封面用 cover 模板，正文用 body 模板：在第一个分页符后切模板
    from reportlab.platypus import NextPageTemplate

    flow = [NextPageTemplate("cover")]
    switched = False
    for item in story:
        if isinstance(item, PageBreak) and not switched:
            flow.append(NextPageTemplate("body"))
            switched = True
        flow.append(item)

    doc.build(flow)
    print(f"written: {OUT}")


if __name__ == "__main__":
    main()
