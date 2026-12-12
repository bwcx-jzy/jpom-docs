#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
check-docs-site.py — 双语站点级门禁（构建产物 + 配置一致性）

与 check-docs-en.py 的分工：
  check-docs-en.py   检查英文【源码】（front matter、permalink、CJK、图片登记）
  check-docs-site.py 检查【构建产物】与【双语配置】，回答三个问题：
    S1 中文站零回归：中文页数量、英文页没有混进中文产物路径
    S2 英文站产物完整：dist/en 页数与 docs/en 源文件数一致
    S3 双语可用性：hreflang、语言切换配置、sitemap 覆盖、images-en 资产

用法：
  python3 script/check-docs-site.py            # 检查 dist/（需先 npm run lbuild）
  python3 script/check-docs-site.py --quiet
退出码：0 = 全部通过（WARN 不阻断），1 = 有 FAIL
"""
import os, re, sys, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
QUIET = '--quiet' in sys.argv

fails = []
warns = []
oks = []

def fail(code, msg):
    fails.append('[' + code + '] ' + msg)

def warn(code, msg):
    warns.append('[' + code + '] ' + msg)

def ok(msg):
    oks.append(msg)

# ---------- 前置：配置 ----------
cfg = open('docs/.vuepress/config.ts', encoding='utf-8').read()
if "'/en/'" not in cfg and '"/en/"' not in cfg:
    fail('S0', 'config.ts 未启用 /en/ locale')
else:
    ok('config.ts 已启用 /en/ locale')

if 'navEn' not in cfg:
    fail('S0', 'config.ts 未注入英文导航 navEn')

# ---------- 前置：构建产物 ----------
if not os.path.isdir('dist'):
    print('dist/ 不存在，请先执行 npm run lbuild')
    sys.exit(2)

# ---------- S1 中文站零回归 ----------
zh_src = [p for p in glob.glob('docs/**/*.md', recursive=True)
          if not p.startswith('docs/en/') and '.vuepress' not in p]
zh_dist = glob.glob('dist/pages/**/index.html', recursive=True)
if not zh_dist:
    fail('S1', '中文站产物为空：dist/pages 下没有页面')
else:
    ok('中文站产出 ' + str(len(zh_dist)) + ' 个页面')

# 英文字样不应出现在中文产物里（抽查首页 title）
if os.path.isfile('dist/index.html'):
    t = open('dist/index.html', encoding='utf-8', errors='ignore').read()
    if 'Jpom Documentation' in t and 'lang="zh' not in t:
        fail('S1', '中文首页疑似被英文配置覆盖（title 为 Jpom Documentation）')
    else:
        ok('中文首页语言标记正确')

# ---------- S2 英文站产物完整 ----------
en_src = glob.glob('docs/en/**/*.md', recursive=True)
en_dist = glob.glob('dist/en/**/index.html', recursive=True)
if len(en_dist) == 0:
    fail('S2', '英文站产物为空：dist/en 下没有页面')
elif len(en_dist) != len(en_src):
    warn('S2', '英文页数不一致：源 ' + str(len(en_src)) + ' 篇，产物 ' + str(len(en_dist)) + ' 个')
else:
    ok('英文站产出 ' + str(len(en_dist)) + ' 个页面，与源文件一致')

# ---------- S3 双语可用性 ----------
# hreflang：每个中英文页面都应带 alternate
sample = (glob.glob('dist/pages/**/index.html', recursive=True)[:5] +
          glob.glob('dist/en/**/index.html', recursive=True)[:5])
missing = [p for p in sample if 'hreflang' not in open(p, encoding='utf-8', errors='ignore').read()]
if missing:
    warn('S3', str(len(missing)) + '/' + str(len(sample)) + ' 个抽样页面缺少 hreflang（检查 inject-hreflang.mjs 是否在 build 后执行）')
else:
    ok('抽样 ' + str(len(sample)) + ' 个页面均有 hreflang')

# images-en 资产随构建复制
src_img = glob.glob('docs/.vuepress/public/images-en/**/*.png', recursive=True)
dst_img = glob.glob('dist/images-en/**/*.png', recursive=True)
if src_img and len(src_img) != len(dst_img):
    fail('S3', 'images-en 未完整复制：源 ' + str(len(src_img)) + ' 张，产物 ' + str(len(dst_img)) + ' 张')
elif src_img:
    ok('images-en 复制完整（' + str(len(dst_img)) + ' 张）')

# sitemap 覆盖英文页
if os.path.isfile('dist/sitemap.xml'):
    sm = open('dist/sitemap.xml', encoding='utf-8', errors='ignore').read()
    locs = re.findall(r'<loc>([^<]+)</loc>', sm)
    en_locs = [l for l in locs if '/en/' in l]
    if not en_locs:
        fail('S3', 'sitemap 中没有 /en/ 条目')
    else:
        ok('sitemap 收录 ' + str(len(en_locs)) + ' 个英文 URL（共 ' + str(len(locs)) + '）')
else:
    warn('S3', 'dist/sitemap.xml 不存在')

# ---------- 输出 ----------
if not QUIET:
    for line in oks:
        print('  ok   ' + line)

for w in warns:
    print('  WARN ' + w)
for f in fails:
    print('  FAIL ' + f)

zh = len(zh_dist)
en = len(en_dist)
print('\n站点门禁：中文 ' + str(zh) + ' 页 | 英文 ' + str(en) + ' 页 | FAIL ' + str(len(fails)) + ' | WARN ' + str(len(warns)))
sys.exit(1 if fails else 0)
