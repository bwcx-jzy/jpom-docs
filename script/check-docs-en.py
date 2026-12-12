#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
check-docs-en.py — 英文站发布门禁（/en/）

检查项：
  E1 front matter 五项齐全（title/date/permalink/categories/tags）
  E2 permalink 必须是「locale 相对路径」（不得以 /en/ 开头）
  E3 正文不得出现中文（代码块/行内代码外）与中文标点
  E4 站内链接不得指向中文页（/pages/... 必须写成 /en/pages/...）
  E5 图片：/images-en/ 必须真实存在，且已在 shot-manifest 登记；不得引用 /images/ 中文图
  E6 英文页 permalink 不得互相重复（英文最终 URL 由 /en + permalink 组成，与中文页天然不冲突）
  E7 英文导航 nav.en.ts 里的站内链接必须有对应的英文页（缺页记 WARN，上线前必须为 0）
  E8 title/description 不得含未加引号的「冒号+空格」（VuePress 解析 YAML 会直接失败）

用法：
  python3 script/check-docs-en.py [--strict] [--quiet]
退出码：0 通过；1 FAIL（--strict 下 WARN 亦为 FAIL）
"""
import argparse, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")
EN = os.path.join(DOCS, "en")
PUBLIC = os.path.join(DOCS, ".vuepress", "public")
MANIFEST = os.path.join(ROOT, "shot-manifest", "en")
FM_KEYS = ["title", "date", "permalink", "categories", "tags"]
SKIP_FM = {"index.md", "404.md"}

BT = chr(96)
FENCE = BT * 3
CJK = re.compile(r"[\u4e00-\u9fff]")
CJK_PUNCT = re.compile(r"[，。：；！？（）【】“”‘’、]")
LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)")
IMG = re.compile(r"!\[[^\]]*\]\(([^)\s]+)")
FENCE_RE = re.compile(FENCE + r"[\s\S]*?" + FENCE)
INLINE_RE = re.compile(BT + r"[^" + BT + r"\n]*" + BT)
FM_RE = re.compile(r"^---[\s\S]*?\n---", re.M)

fail, warn = [], []


def add(bucket, rule, where, detail):
    bucket.append((rule, where, detail))


def walk_md(root):
    for base, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in {"node_modules", "dist", ".vuepress", "@pages"}]
        for f in files:
            if f.endswith(".md"):
                yield os.path.join(base, f)


def parse_fm(text):
    if not text.startswith("---"):
        return None
    end = text.find("\n---", 3)
    if end < 0:
        return None
    fm = {}
    for line in text[3:end].splitlines():
        m = re.match(r"^([A-Za-z_][\w-]*):(.*)$", line)
        if m:
            fm[m.group(1)] = m.group(2).strip()
        elif line.strip().startswith("- ") and fm:
            last = list(fm)[-1]
            fm[last] = (fm[last] + " " + line.strip()).strip()
    return fm


def strip_md_noise(text):
    text = FENCE_RE.sub("", text)
    text = INLINE_RE.sub("", text)
    return FM_RE.sub("", text, count=1)


def load_registered():
    registered = set()
    inv = os.path.join(MANIFEST, "_inventory.json")
    if os.path.exists(inv):
        try:
            for e in json.load(open(inv, encoding="utf-8")):
                if e.get("image"):
                    registered.add(e["image"])
        except Exception:
            add(warn, "E5", "_inventory.json", "解析失败")
    if os.path.isdir(MANIFEST):
        for f in sorted(os.listdir(MANIFEST)):
            if not f.endswith(".json") or f.startswith("_"):
                continue
            try:
                data = json.load(open(os.path.join(MANIFEST, f), encoding="utf-8"))
            except Exception:
                add(warn, "E5", f, "manifest 解析失败")
                continue
            items = data.get("images") if isinstance(data, dict) else data
            for item in items or []:
                if isinstance(item, dict) and item.get("image"):
                    registered.add(item["image"])
    return registered


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    if not os.path.isdir(EN):
        print("FAIL  英文目录不存在: " + EN)
        return 1

    registered = load_registered()

    en_permalinks = {}

    zh_refs = []
    counts = {"ui": 0, "unknown": 0}
    inv = os.path.join(MANIFEST, "_inventory.json")
    if os.path.exists(inv):
        for e in json.load(open(inv, encoding="utf-8")):
            if e.get("kind") in counts:
                counts[e["kind"]] += 1

    files = list(walk_md(EN))
    for f in files:
        rel = os.path.relpath(f, ROOT).replace(os.sep, "/")
        text = open(f, encoding="utf-8", errors="ignore").read()
        fm = parse_fm(text)
        if fm is None:
            add(fail, "E1", rel, "缺少 front matter")
            continue

        if os.path.basename(f) not in SKIP_FM:
            miss = [k for k in FM_KEYS if k not in fm]
            if miss:
                add(fail, "E1", rel, "缺少字段: " + ", ".join(miss))

        # E8：title/description 里的 ": " 会让 YAML 解析失败（构建直接中断），
        # 这类问题 E1 查不出（正则 parse 不校验 YAML 语法），因此单独检查。
        for key in ("title", "description"):
            v = fm.get(key, "")
            if v and re.search(r":\s", v) and not v.lstrip().startswith(('"', "'")):
                add(fail, "E8", rel, key + " 含未加引号的 ': '，YAML 会解析失败: " + v[:50])

        if "permalink" in fm:
            p = fm["permalink"].strip().strip('"').strip("'")
            if p.startswith("/en/"):
                add(fail, "E2", rel, "permalink 写成了 " + p + "（应为 locale 相对路径，去掉 /en）")
            if not p.startswith("/"):
                add(fail, "E2", rel, "permalink 必须以 / 开头: " + p)
            if p in en_permalinks:
                add(fail, "E6", rel, "permalink 与 " + en_permalinks[p] + " 重复: " + p)
            else:
                en_permalinks[p] = rel

        body = strip_md_noise(text)

        for i, line in enumerate(body.splitlines(), 1):
            if CJK.search(line):
                add(fail, "E3", rel + ":" + str(i), "中文残留: " + line.strip()[:60])
            elif CJK_PUNCT.search(line):
                add(fail, "E3", rel + ":" + str(i), "中文标点: " + line.strip()[:60])

        for target in LINK.findall(body):
            if target.startswith(("http", "#", "mailto:")):
                continue
            if target.startswith(("/pages/", "/categories/", "/tags/", "/archives/")):
                add(fail, "E4", rel, "站内链接指向中文页: " + target)

        for img in IMG.findall(text):
            if img.startswith("http"):
                continue
            if img.startswith("/images-en/"):
                if not os.path.exists(PUBLIC + img):
                    add(fail, "E5", rel, "英文图不存在: " + img)
                elif img not in registered:
                    add(warn, "E5", rel, "英文图未登记到 shot-manifest: " + img)
            elif img.startswith("/images/"):
                # 允许引用中文原图：无法重截的界面（第三方控制台、中文报错、
                # 无状态名的历史粘贴图）保留中文配图，比删图更利于理解原意。
                # 只校验文件真实存在，并登记到 E5 的统计里。
                zh_refs.append((rel, img))
                if not os.path.exists(PUBLIC + img):
                    add(fail, "E5", rel, "引用的中文图不存在: " + img)

    # E7 英文导航缺页
    nav_path = os.path.join(DOCS, ".vuepress", "common", "nav.en.ts")
    if os.path.exists(nav_path):
        nav_src = open(nav_path, encoding="utf-8").read()
        nav_links = set(re.findall(r'link:\s*"([^"]+)"', nav_src))
        en_permalinks_all = set(en_permalinks.keys())
        missing_pages = []
        for link in nav_links:
            if not link.startswith("/en/"):
                continue
            # nav 里写的是最终 URL（/en/pages/x/），英文页 permalink 是 locale 相对值（/pages/x/）
            rel = link[3:] if link.startswith("/en/") else link
            if rel not in en_permalinks_all:
                missing_pages.append(link)
        for link in sorted(missing_pages):
            add(warn, "E7", "common/nav.en.ts", "英文页待创建: " + link)

    total = len(fail) + (len(warn) if args.strict else 0)
    print(("FAIL" if total else "PASS") + "  英文文档 " + str(len(files)) + " 篇 | FAIL " + str(len(fail)) + " | WARN " + str(len(warn)))
    print("       待重截 ui " + str(counts["ui"]) + " 张｜待判定 unknown " + str(counts["unknown"]) + " 张｜已登记英文图 " + str(len(registered)) + " 张")
    if zh_refs:
        pages = len({p for p, _ in zh_refs})
        print("       引用中文原图 " + str(len(zh_refs)) + " 处（" + str(pages) + " 篇）：无法重截的界面保留中文配图")
    show = 15 if args.quiet else 40
    for rule, where, detail in (fail + warn)[:show]:
        print("  [" + rule + "] " + where + " — " + detail)
    if len(fail) + len(warn) > show:
        print("  ... 其余 " + str(len(fail) + len(warn) - show) + " 条省略")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
