#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
gen-translation-backlog.py — 生成英文站待翻译清单（全量口径）

口径：
  1) 当前版本中文正文 = docs/ 下所有 .md，排除：
     - docs/en、docs/.vuepress、docs/@pages、docs/_posts
     - 历史版本文档目录（*历史文档*、*历史版本*）
     - 旧版本更新日志（更新日志目录下文件名含 2.10 / 2.9 / 2.8 / 2.7 等的页面）
       这些是历史归档，不属于当前版本文档
  2) 英文页 = docs/en/ 下所有 .md 的 permalink
  3) 未覆盖的按原文行数从大到小排序（大的先做）
输出：i18n/translation-backlog.md
"""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

SKIP_DIR = ("docs/en", "docs/.vuepress", "docs/@pages", "docs/_posts",
            "历史文档", "历史版本")
OLD_CHANGELOG = re.compile(r"(2\.(?:[0-9]|10)\.(?:x|[0-9]))")

def skipped(p):
    if any(s in p for s in SKIP_DIR):
        return True
    # 旧版本更新日志：更新日志目录下、文件名带 2.10 / 2.9 / 2.8 ...
    if "更新日志" in p:
        name = os.path.basename(p)
        m = OLD_CHANGELOG.search(name)
        if m and not name.startswith("1.最新") and "2.11" not in name:
            return True
    return False

def permalink(path):
    t = open(path, encoding="utf-8", errors="ignore").read()
    m = re.search(r"^permalink:\s*(\S+)", t, re.M)
    return m.group(1).strip().strip('"') if m else None

en = set()
for root, dirs, files in os.walk("docs/en"):
    for f in files:
        if f.endswith(".md"):
            p = permalink(os.path.join(root, f))
            if p:
                en.add(p)

rows = []
total = 0
for root, dirs, files in os.walk("docs"):
    for f in files:
        if not f.endswith(".md"):
            continue
        p = os.path.join(root, f)
        if skipped(p):
            continue
        perma = permalink(p)
        if not perma:
            continue
        total += 1
        if perma in en:
            continue
        n = sum(1 for _ in open(p, encoding="utf-8", errors="ignore"))
        rows.append((n, perma, p))

rows.sort(reverse=True)
L = ["# 英文站待翻译清单（全量口径）", "",
     "> 由 script/gen-translation-backlog.py 生成。口径：当前版本中文正文（排除历史版本文档与旧版本更新日志）对比 docs/en 已有页面。",
     "> 排序按原文行数从大到小 —— 先补信息量最大的页面。",
     "",
     "| 原文行数 | 英文 URL | 中文原文 |",
     "| --- | --- | --- |"]
for n, perma, p in rows:
    L.append("| " + str(n) + " | /en" + perma + " | " + p + " |")
L.append("")
L.append("当前版本正文共 **" + str(total) + "** 篇，已完成 **" + str(total - len(rows)) +
         "** 篇，待翻译 **" + str(len(rows)) + "** 篇。")
open("i18n/translation-backlog.md", "w", encoding="utf-8").write("\n".join(L) + "\n")
print("total " + str(total) + " | done " + str(total - len(rows)) + " | todo " + str(len(rows)))
