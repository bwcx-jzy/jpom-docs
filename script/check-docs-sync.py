#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
check-docs-sync.py — 中英文档「同步巡检」（按 permalink 配对，不按文件路径）

与另外三个门禁的分工：
  check-docs-en.py   英文【单篇】机械规则（front matter / permalink / 中文残留 / 图片）
  check-terms.mjs    英文【用词】规则（术语禁用译法）
  check-docs-site.py 构建【产物】与双语配置（hreflang / sitemap / images-en）
  check-docs-sync.py 【配对关系】—— 中文改了英文有没有跟上、有没有漏页与孤儿页

检查项：
  Y1 漏页   当前版本中文页没有对应英文页（permalink 在 docs/en 里找不到）
  Y2 孤儿页 英文页的 permalink 在中文侧不存在（多半是 permalink 抄错，或中文页已删）
  Y3 落后   配对页里中文最后一次提交晚于英文最后一次提交（中文更新后可能没同步）

口径（与 gen-translation-backlog.py 一致）：
  - 当前版本正文 = docs/ 下所有 .md，排除 docs/en、.vuepress、@pages、_posts、
    历史版本文档目录（历史文档 / 历史版本）、旧版本更新日志（2.10.x / 2.9.x … 归档页）
  - 英文页 = docs/en/ 下所有 .md 的 permalink

分级：
  Y2 孤儿页      默认即失败（配对关系被破坏，URL 指向错误页面）
  Y1 漏页 / Y3   默认只提示（中文先改、英文后补是正常节奏；--strict 时算失败）

用法：
  python3 script/check-docs-sync.py            # Y2 失败退出 1；Y1/Y3 只提示
  python3 script/check-docs-sync.py --strict   # Y1/Y2/Y3 全部算失败（合并/发版前）
  python3 script/check-docs-sync.py --quiet    # 少打印
"""
import os, re, sys, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

STRICT = '--strict' in sys.argv
QUIET = '--quiet' in sys.argv

PERMA = re.compile(r"^permalink:\s*(\S+)", re.M)
SKIP_DIR = {"docs/en", "docs/.vuepress", "docs/@pages", "node_modules", "dist"}
ARCHIVE_DIR = ("历史文档", "历史版本")
OLD_CHANGELOG = re.compile(r"(2\.(?:[0-9]|10)\.(?:x|[0-9]))")


def permalink(path):
    try:
        text = open(path, encoding="utf-8", errors="ignore").read()
    except OSError:
        return None
    m = PERMA.search(text)
    return m.group(1).strip().strip('"').strip("'") if m else None


def rel(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def is_current_version(path):
    """当前版本正文（参与「漏页」统计）。历史归档与 _posts 不计入。"""
    if "/_posts/" in path or path.startswith("docs/_posts"):
        return False
    if any(d in path for d in ARCHIVE_DIR):
        return False
    if "更新日志" in path:
        name = os.path.basename(path)
        m = OLD_CHANGELOG.search(name)
        if m and not name.startswith("1.最新") and "2.11" not in name:
            return False
    return True


def walk_md(base, skip):
    for root, dirs, files in os.walk(base):
        dirs[:] = sorted(d for d in dirs if os.path.join(root, d).replace(os.sep, "/") not in skip)
        for name in sorted(files):
            if name.endswith(".md"):
                yield os.path.join(root, name)


def last_commit(path):
    try:
        out = subprocess.run(["git", "log", "-1", "--format=%ct", "--", path],
                             capture_output=True, text=True, cwd=ROOT)
        value = out.stdout.strip()
        return int(value) if value else 0
    except (OSError, ValueError):
        return 0


zh_all, zh_current, en_all = {}, {}, {}
for path in walk_md("docs", SKIP_DIR):
    key = permalink(path)
    if not key:
        continue
    zh_all.setdefault(key, path)
    if is_current_version(path):
        zh_current.setdefault(key, path)

# vdoing 在根 locale 自动生成 归档/分类/标签 三个页面（docs/@pages），它们不在中文正文口径里，
# 但英文站有一份对应页（docs/en/archives.md、categories.md、tags.md），配对时算「中文侧存在」，
# 否则会被误判成 Y2 孤儿页。
for path in walk_md("docs/@pages", set()):
    key = permalink(path)
    if key:
        zh_all.setdefault(key, path)

for path in walk_md("docs/en", SKIP_DIR):
    key = permalink(path)
    if key:
        en_all.setdefault(key, path)

y1 = [(k, zh_current[k]) for k in sorted(zh_current) if k not in en_all]
y2 = [(k, en_all[k]) for k in sorted(en_all) if k not in zh_all and k != "/"]
y3 = []
for key in sorted(zh_current):
    if key not in en_all:
        continue
    zh_time = last_commit(zh_current[key])
    en_time = last_commit(en_all[key])
    if zh_time and en_time and zh_time > en_time:
        y3.append((key, zh_current[key], en_all[key], zh_time - en_time))

pairs = len([k for k in zh_current if k in en_all])
fails = len(y2) + (len(y1) + len(y3) if STRICT else 0)

print(("FAIL" if fails else "PASS") + "  配对 " + str(pairs) + " 篇 | 漏页 " + str(len(y1)) +
      " | 孤儿页 " + str(len(y2)) + " | 英文落后 " + str(len(y3)) +
      "（口径：当前版本中文 " + str(len(zh_current)) + " 篇 / 英文 " + str(len(en_all)) + " 篇）")

show = 10 if QUIET else 30
rows = ([("Y1", k, "缺英文页（中文 " + rel(p) + "）") for k, p in y1] +
        [("Y2", k, "中文侧无此 permalink（英文 " + rel(p) + "）") for k, p in y2] +
        [("Y3", k, "中文更新晚 " + str(round(d / 86400, 1)) + " 天（" + rel(z) + " → " + rel(e) + "）")
         for k, z, e, d in y3])
for rule, key, detail in rows[:show]:
    print("  [" + rule + "] " + key + " — " + detail)
if len(rows) > show:
    print("  ... 其余 " + str(len(rows) - show) + " 条省略（去掉 --quiet 看更多）")
if y1:
    print("  提示：补完英文页后执行 python3 script/gen-translation-backlog.py 刷新待译清单；"
          "单篇门禁见 python3 script/check-docs-en.py")
if y2:
    print("  提示：孤儿页多半是 permalink 抄错 —— 英文页 permalink 必须与中文源页逐字相同，且不带 /en 前缀")

sys.exit(1 if fails else 0)
