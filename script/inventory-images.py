#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
inventory-images.py — 生成英文站截图清单（M0 产物）

扫描 docs/docs 下所有 md 的图片引用，按「历史版本 / 界面截图 / 第三方控制台 / 图形」分类，输出：
  shot-manifest/en/_inventory.json   机器可读全量清单（供截图执行器与门禁消费）
  shot-manifest/en/_inventory.md     人工审核用分组表

分类规则（保守：不确定一律 unknown，交人工）：
  - 路径含 images/tutorial/ 或所属 md 在历史版本目录        -> skip-history（不进英文站）
  - 目录为 friends/logo/qrcode/souvenir/gift-shop/...       -> skip-decor（装饰图，复用中文图）
  - 文件名含 arch/flow/design/diagram/架构/流程/示意/拓扑     -> diagram
  - 目录为 assets 且文件是 hash 命名（32hex）                -> unknown（需人工确认）
  - 宽 >= 800                                               -> ui
  - 宽 < 800                                                -> small
"""
import os, re, json, struct
from collections import Counter, defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")
PUBLIC = os.path.join(DOCS, ".vuepress", "public")
OUT_DIR = os.path.join(ROOT, "shot-manifest", "en")
SKIP_DIRS = {"node_modules", "dist", "@pages", ".vuepress"}

IMG_RE = re.compile(r"!\[[^\]]*\]\(([^)\s]+)")
HASH_RE = re.compile(r"^[0-9a-f]{32}\.")
DIAGRAM_RE = re.compile(r"(arch|flow|design|diagram|topolog|架构|流程|示意|拓扑|结构)", re.I)
DECOR_DIRS = {"friends", "logo", "qrcode", "souvenir", "gift-shop", "our-users", "seo", "index"}


def img_size(p):
    try:
        with open(p, "rb") as f:
            h = f.read(32)
        if h[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", h[16:24])
        if h[:2] == b"\xff\xd8":
            d = open(p, "rb").read()
            i = 2
            while i < len(d) - 9:
                if d[i] != 0xFF:
                    i += 1
                    continue
                m = d[i + 1]
                if m in (0xC0, 0xC1, 0xC2):
                    hh, w = struct.unpack(">HH", d[i + 5:i + 9])
                    return w, hh
                if m in (0xD8, 0xD9) or 0xD0 <= m <= 0xD7:
                    i += 2
                    continue
                i += 2 + struct.unpack(">H", d[i + 2:i + 4])[0]
    except Exception:
        pass
    return None


def is_history(path):
    if "9999.历史文档" in path:
        return True
    if re.search(r"(9999|9998|0000)\.V2\.", path):
        return True
    return False


def classify(path, w):
    parts = path.strip("/").split("/")
    sub = parts[1] if len(parts) > 2 and parts[0] == "images" else parts[0]
    fn = parts[-1]
    if sub == "tutorial":
        return "skip-history"
    if sub in DECOR_DIRS:
        return "skip-decor"
    if DIAGRAM_RE.search(fn):
        return "diagram"
    if sub == "assets" and HASH_RE.match(fn):
        return "unknown"
    if w is None or w < 800:
        return "small"
    return "ui"


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    entries, seen = [], set()
    for base, dirs, files in os.walk(DOCS):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for f in files:
            if not f.endswith(".md"):
                continue
            md = os.path.join(base, f)
            rel_md = os.path.relpath(md, DOCS).replace(os.sep, "/")
            text = open(md, encoding="utf-8", errors="ignore").read()
            for ref in IMG_RE.findall(text):
                if ref.startswith("http"):
                    continue
                p = "/" + ref.split("#")[0].split("?")[0].lstrip("./")
                fp = PUBLIC + p
                if not os.path.exists(fp):
                    continue
                sz = img_size(fp)
                w = sz[0] if sz else None
                kind = classify(p, w)
                if is_history(rel_md):
                    kind = "skip-history"
                key = (rel_md, p)
                if key in seen:
                    continue
                seen.add(key)
                needs_en = kind not in ("skip-history", "skip-decor", "small")
                entries.append({
                    "doc": "docs/" + rel_md,
                    "zhImage": p,
                    "image": ("/images-en" + p[len("/images"):]) if (needs_en and p.startswith("/images/")) else None,
                    "kind": kind,
                    "width": w,
                    "height": sz[1] if sz else None,
                    "bytes": os.path.getsize(fp),
                })

    stats = Counter(e["kind"] for e in entries)
    by_chapter = defaultdict(Counter)
    for e in entries:
        seg = e["doc"].split("/")
        chapter = seg[2] if len(seg) > 3 else "(root)"
        by_chapter[chapter][e["kind"]] += 1

    json.dump(entries, open(os.path.join(OUT_DIR, "_inventory.json"), "w"), ensure_ascii=False, indent=1)

    order = ["ui", "unknown", "diagram", "small", "skip-decor", "skip-history"]
    meaning = {
        "ui": "Jpom 界面截图 → 必须 en-us 重截",
        "unknown": "hash 命名粘贴图 → 人工判定（界面/架构/报错图）",
        "diagram": "架构/流程图 → 重画英文版或改 Mermaid",
        "small": "小图/图标 → 复用中文图",
        "skip-decor": "装饰/广告/logo → 复用中文图",
        "skip-history": "历史版本页图片 → 不进英文站",
    }
    L = ["# 英文站截图清单（自动分类，待人工确认）", "",
         "> 由 script/inventory-images.py 生成，勿手改本文件；确认结果请改 _inventory.json 的 kind 字段。", "",
         "| 分类 | 数量 | 含义 |", "| --- | --- | --- |"]
    for k in order:
        if stats.get(k):
            L.append("| " + k + " | " + str(stats[k]) + " | " + meaning[k] + " |")
    L.append("| **合计** | **" + str(len(entries)) + "** | 引用点去重后 |")
    L += ["", "## 按章节", "", "| 章节 | " + " | ".join(order) + " | 小计 |",
          "| --- |" + " --- |" * (len(order) + 1)]
    for chapter in sorted(by_chapter, key=lambda c: -sum(by_chapter[c].values())):
        row = by_chapter[chapter]
        L.append("| " + chapter + " | " + " | ".join(str(row.get(k, 0)) for k in order) + " | " + str(sum(row.values())) + " |")
    L += ["", "## 待人工确认（unknown，前 40 条）", "", "| 文档 | 图片 | 尺寸 |", "| --- | --- | --- |"]
    for e in [x for x in entries if x["kind"] == "unknown"][:40]:
        L.append("| " + e["doc"] + " | " + e["zhImage"] + " | " + str(e["width"]) + "x" + str(e["height"]) + " |")
    open(os.path.join(OUT_DIR, "_inventory.md"), "w").write("\n".join(L) + "\n")

    print("total", len(entries))
    for k in order:
        if stats.get(k):
            print("  %-14s %d" % (k, stats[k]))


if __name__ == "__main__":
    main()
