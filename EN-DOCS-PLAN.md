# Jpom 文档站英文版（/en/）实施计划

> 目标：让 `jpom.top` 具备与中文站**等价**的英文文档站，覆盖正文、导航、搜索、截图与图片资产。
> 本文档为任务书兼执行手册；不含站点源码，不参与 VuePress 构建。
> 编制时间：2026-12-12 ｜ 基线数据均为本机实测（命令见附录 A）。

---

## 0. 三个结论先回答

1. **现在确实没有英文文档**：`docs/.vuepress/config.ts` 的 `locales` 只注册 `"/"`（zh-CN），`'/en/'` 整块被注释；无 `docs/docs/en/` 目录；导航 `common/nav.ts` 全中文；git 历史上只有 2024-05-31 一版 `README-en.md`，已被删除。
2. **产品侧已经具备英文能力，截图不是"翻译图片"而是"切语言重截"**：`web-vue/src/i18n/locales/en_us.json` 与 `zh_cn.json` **键数完全一致 3620/3620，缺键 0、空值 0、残留中文值 0**；后端 `common/src/main/resources/i18n/messages_en_US.properties` 齐全。=> 在英文界面下重截是唯一正确做法，而且不需要等产品补翻译。
3. **重截可以自动化，不需要人工一张张点**：`dev-scripts/e2e` 已有 `playwright-core` + 真实 Chrome + 登录态复用 + scenario 框架 + `page.screenshot()`；`dev-scripts/testdata/` 已有幂等 seed 脚本可造全功能数据。=> 截图改成 **数据种子 + 语言切换 + 脚本批量截图 + manifest 校验** 的流水线，工程量从"794 次手工操作"降到"1 套脚本 + N 个页面操作编排"。

---

## 1. 现状基线（实测）

| 维度 | 数值 | 说明 |
| --- | --- | --- |
| Markdown 总数 | 289 篇 | 全部含中文，无英文页 |
| 中文正文总量 | 513,061 字 | 按 CJK 字符统计 |
| 图片文件 | 1,005 张（`public/images` 994 + `_media` 27） | 约 200MB |
| 被 md 引用的图片 | 821 张（去重） | 引用点 1,004 处 / 190 篇 |
| 引用缺失 | 0 | 现有站内图片链完整 |
| 孤图 | 211 张 | 未被引用，英文站无需处理 |
| 宽 ≥800px（疑似界面截图） | 794 张 | 需重截候选 |
| 历史版本文档 | 42 篇 / 351 张图 / 3.05 万字 | `9999.历史文档` + `V2.6/2.8/2.10` 子目录，图全部来自 `images/tutorial/` |
| **当前版本文档** | **247 篇 / 653 张图 / 48.3 万字** | 英文站真实范围 |
| 前端语言包 | en_us 3620 键，覆盖率 100% | 含 antd / dayjs locale |
| 后端语言包 | messages_en_US.properties | 构建日志、提示、异常文案 |

**由此确定的英文站范围**：247 篇、约 48.3 万字、653 张图。历史版本 42 篇不进英文站（中文站保留，英文站导航不暴露）。

---

## 2. 截图方案（核心决策）

### 2.1 三类图片，三种处理，不能一刀切

| 类型 | 判定 | 数量（估） | 处理方式 |
| --- | --- | --- | --- |
| **A. Jpom 界面截图** | 画面主体是 Jpom 自身界面（登录、节点、构建、SSH、Docker、DSL、监控…） | ~520 | **在 en-us 界面下用脚本重截**，一一覆盖同名文件 |
| **B. 第三方控制台截图** | 阿里云 CDN、宝塔、GitHub、Jenkins、IDEA 等 | ~35 | 用第三方英文控制台重截；无法切语言的（如特定中文后台）改为**裁剪掉文字区**或换英文同类界面 |
| **C. 架构图/流程图/示意图** | 无 UI 边框，纯图形与文字标注 | ~100 | **重画英文版**，或直接改写成 Mermaid 代码块（中英共用一份源码，长期零成本） |

> 判定依据：`images/tutorial/` 351 张全部属历史版本（不处理）；`images/assets/` 166 张是编辑器粘贴上传的 hash 命名图，需按引用位置逐张确认类型；`images/build-docs/`、`file-center/`、`node-project/` 等按章节命名的目录均为 A 类。

### 2.2 为什么必须重截，而不是"把中文图里的字改掉"

- 界面截图的文字是**渲染像素**，改字等于重画，成本高于重截且必然失真（字体、抗锯齿、布局）。
- 中英文界面**布局宽度不同**（英文更长），同一功能在 en-us 下按钮/列宽会变，硬改字会和正文描述错位。
- 英文图需要和英文正文的术语一致（`Build List`、`Node Project`、`Workspace`），必须来自同一份 `en_us.json`，否则术语漂移。

### 2.3 数据要先"补齐"，再截图 —— 这是你说的关键点，落地成 manifest

截图不是"打开页面按快门"。每张图对应 **一个确定的界面状态**，状态由数据 + 操作决定。所以先建 **shot manifest**（截图清单，唯一事实源）：

```jsonc
// docs/shot-manifest/en/10-sampleshot.json
{
  "doc": "docs/文档/040.节点&项目/10.项目管理.md",
  "images": [
    {
      "image": "/images-en/node-project/01-project-list.png",
      "zhImage": "/images/node-project/01-project-list.png",
      "kind": "ui",                    // ui | thirdparty | diagram
      "route": "/node/project/list",
      "locale": "en-US",
      "dataset": "en-demo-basic",       // 指向 testdata 种子
      "preconditions": ["node demo-node-01 online", "project demo-app running"],
      "steps": [
        "wait table rows >= 3",
        "click tab 'Status' -> select 'Running'",
        "hover row 1 action column"
      ],
      "viewport": { "width": 1600, "height": 1000 },
      "clip": null,                     // 或 {"x":..,"y":..,"width":..,"height":..}
      "assert": ["document.documentElement.lang === 'en-US'", "no CJK in screenshot region"]
    }
  ]
}
```

**数据集规范（英文演示数据，必须全站统一）**

| 实体 | 中文现状（示例） | 英文数据集 |
| --- | --- | --- |
| 节点 | 本机 / 演示节点 | `local-node` / `demo-node-01` |
| 项目 | demo-app 发布构建 | `demo-app` / `demo-api` / `demo-web` |
| 分组 | 演示 | `Demo` |
| 构建 | demo-app 发布构建 | `demo-app release`（build #1 成功、#2 失败，状态覆盖） |
| 资产 | SSH-测试机 | `ssh-demo-01`（online）/`ssh-demo-offline`（offline） |
| 工作空间 | 默认空间 | `Default Workspace` |

造数据直接复用 `dev-scripts/testdata/seed-*.mjs`（幂等），新增一个 `seed-docs-shots.mjs` 组合调用，保证"跑一次 = 截图所需的全状态集合"。

### 2.4 截图流水线（可直接照此实现）

新增 `dev-scripts/e2e/scenarios/docs-shots.mjs`：

```js
// 职责：按 manifest 驱动 en-us 界面截图，输出到 docs/docs/.vuepress/public/images-en/
import { chromium } from 'playwright-core'
import { loadSession } from '../lib/auth.mjs'   // 复用既有登录态
import manifest from '../fixtures/docs-shots.manifest.mjs'

export default async function run(ctx) {
  const { baseUrl, outDir } = ctx
  const session = await loadSession(ctx)        // 复用 storageState，失效才 UI 登录
  const page = session.page

  // 一次性把账号语言切成英文（用户设置项），并验证 html lang
  await page.goto(`${baseUrl}/#/manage/user`)
  await page.evaluate(() => window.localStorage.setItem('jpom-locale', 'en-us'))
  await ensureEnglish(page)                     // 断言 html[lang] === 'en-US'

  for (const entry of manifest) {
    for (const shot of entry.images) {
      if (shot.kind !== 'ui') continue
      await page.goto(`${baseUrl}/#${shot.route}`)
      await page.waitForLoadState('networkidle')
      await applySteps(page, shot.steps)         // 每个页面的状态编排
      await assertShot(page, shot.assert)
      await page.setViewportSize(shot.viewport)
      await page.screenshot({ path: `${outDir}${shot.image}`, clip: shot.clip || undefined })
    }
  }
}
```

**命名与路径约定（关键，保证可回退与可校验）**

- 英文图统一放 `public/images-en/<同中文子目录>/<同文件名>`，**文件名与中文图完全一致** => 正文只需把 `/images/` 换成 `/images-en/`，可用脚本批量替换，diff 可审。
- 中文图**原封不动**（中文站不受影响，回退零成本）。
- 每张图输出后做机械校验：`宽高比与中文图一致 ±2%`、`文件 > 8KB`、`画面 OCR 无 CJK 字符`（`tesseract` 可选，做抽样即可）。

### 2.5 截图工作量折算

| 阶段 | 内容 | 估算 |
| --- | --- | --- |
| 数据准备 | `seed-docs-shots.mjs` 造全状态英文数据 | 2 人日 |
| 页面编排 | 约 60 个功能页面 × 平均 8 个状态 | 6–8 人日 |
| 批量执行 + 人工挑图 | 653 张跑 2–3 轮，人工检查构图/敏感信息 | 3 人日 |
| C 类图形改 Mermaid/重画 | 约 100 张 | 4 人日 |
| B 类第三方 | 约 35 张 | 2 人日 |
| **合计** | | **≈ 17–19 人日**（不含翻译） |

对比纯手工：653 张 × 15 分钟 = 163 小时 ≈ 20 人日，且不可重复、下次改版要重来。脚本化后改版只需重跑。

---

## 3. 任务目标与里程碑

### M0 范围冻结与基线（0.5 周）
- 冻结 `/en/` 范围：247 篇当前文档；历史版本、`_posts`、`推广文章` 不进英文站。
- 产出《术语表》初版（Node / Project / Build / Pipeline / Workspace / Asset / DSL / Agent…），作为翻译与截图	extbf{唯一}用词来源，与 `en_us.json` 现有译法对齐（先导出语言包中对应 key 的英文值作为锚点）。
- 产出《图片分类清单》：653 张逐张标 A/B/C + 归属 manifest 文件。
- 验收：范围表签字确认；三类计数相加 = 653。

### M1 站点骨架（1 周）
- `config.ts` 启用 `'/en/'` locale（title/description/lang 全套）。
- 新建 `docs/docs/en/`，目录结构与中文**镜像但不带数字前缀**（`en/guide/install/`），permalink 用 `/en/pages/<slug>/` 保持稳定。
- 导航与侧栏双份：`common/nav.en.ts` + `common/sidebar.en.ts`（vdoing 侧栏为静态结构，必须独立一份；不要试图自动翻译）。
- 语言切换组件（导航右上 `EN / 中文`），页面级 `hreflang` 互指 + `<html lang>`。
- 搜索：本地搜索（vdoing 自带）按 locale 隔离索引；sitemap 分 `/sitemap-zh.xml` `/sitemap-en.xml`。
- 构建产物验证：`npm run lbuild` 后 `dist/en/` 存在、中文页零 diff。
- 验收：`/en/` 首页 + 3 篇样稿可访问；语言切换互跳正确；中文站 `dist` 与改前逐字节对比仅新增。

### M2 翻译流水线（3–4 周，可与 M3 并行）
- 分批：按章节 8 批（安装使用 / 资产 / 节点项目 / 构建 / DSL / 用户权限 / 常见问题 / 实践案例）。
- 每批流程：机翻初稿（术语表约束）→ 术语与代码块校验 → 人工审校 → 截图占位对齐 → 入库。
- 硬规则：**代码块、命令、路径、YAML/DSL 示例一律不改**；图片引用改成 `/images-en/`；站内链接改指 `/en/` 对应页。
- 验收：247 篇全部有 `/en/` 对应页；`check-docs-site.py` 对英文目录 0 FAIL；抽样 20 篇人工评分为"可直接发布"。

### M3 截图流水线（2 周，依赖 M0 的 manifest 与 M1 的英文界面）
- 按 §2.3–2.4 实现 manifest + seed + `docs-shots.mjs`。
- 分三轮：第一轮跑通 30 张验证管线；第二轮全量 653；第三轮人工挑图替换。
- 验收：653 张全部产出且文件大小/宽高比校验通过；随机 30 张人工确认"界面英文、数据为英文数据集、与正文描述一致"。

### M4 图片资产治理（0.5 周）
- 英文图独立目录 `images-en/`，不覆盖中文图。
- `check-docs-site.py` 扩展：S3 增加 `images-en` 校验；S4 孤儿检查覆盖两个目录；新增 S7「英文页引用 `/images/` 视为 FAIL」。
- 清理 211 张中文孤图（单独提交，与英文工作解耦）。

### M5 质量门禁（0.5 周）
扩展 `dev-scripts/check-docs-site.py` 与新增 `check-docs-en.py`：
- E1 英文页 front matter 五项齐全，`lang: en`。
- E2 英文页正文**不得出现 CJK 字符**（代码块、专有名词白名单除外）。
- E3 英文页不得链接到中文 `/pages/`（必须指 `/en/pages/`）。
- E4 英文页图片必须存在于 `images-en/`。
- E5 manifest 覆盖：每个英文页的每张图都在 manifest 里登记（防止漏图）。
- E6 术语一致性：正文词与《术语表》比对，命中禁用译法即 FAIL。
- 接入 CI：`deploy.yml` 构建前跑门禁。

### M6 发布（0.5 周）
- `dist/en/` 随主站发布（同一 GitHub Pages，无需新域名）。
- `hreflang`、`sitemap-en.xml`、`robots` 放行、Google/Bing 提交、`CNAME` 不变。
- 中文首页/导航顶部加 `English` 入口；英文站保留「中文」入口。
- 验收：线上 `https://jpom.top/en/` 200；`/en/pages/install/` 等 5 个深链可访问；Search Console 收录提交成功。

**总工期**：约 8–9 周（M2 与 M3 并行，单人投入则为串行约 12 周）。

---

## 4. 站点工程改造清单（文件级）

| 文件 | 改动 |
| --- | --- |
| `docs/.vuepress/config.ts` | 启用 `'/en/'` locale；`extraWatchFiles` 增加 nav.en/sidebar.en |
| `docs/.vuepress/config/themeConfig.ts` | 保留中文配置；新增 `locales: { '/en/': {...} }` 英文主题配置（lastUpdatedText、editLinkText、sidebar） |
| `docs/.vuepress/common/nav.ts` | 不动；新增 `nav.en.ts` |
| `docs/.vuepress/common/sidebar.ts`（或 themeConfig 内联） | 新增 `sidebar.en.ts`，英文路径 → 英文标题 |
| `docs/.vuepress/config/seo.ts` | 增加 hreflang 生成、双语 sitemap |
| `docs/.vuepress/components/` | 新增 `LangSwitch.vue`（按当前路径在 zh/en 间映射跳转） |
| `docs/docs/en/**` | 247 篇英文页（镜像结构） |
| `docs/.vuepress/public/images-en/**` | 653 张英文图 |
| `docs/shot-manifest/en/*.json` | 截图清单（新增目录，不参与构建） |
| `dev-scripts/e2e/scenarios/docs-shots.mjs` | 截图执行器 |
| `dev-scripts/testdata/seed-docs-shots.mjs` | 英文演示数据种子 |
| `dev-scripts/check-docs-en.py` | 英文站门禁 |
| `dev-scripts/check-docs-site.py` | 扩展 S3/S4 + 新增 S7 |
| `.github/workflows/deploy.yml` | 构建前跑双语门禁；产物包含 `en/` |

---

## 5. 关键风险与应对

| 风险 | 影响 | 应对 |
| --- | --- | --- |
| 英文界面个别位置仍显示中文（后端消息、第三方组件） | 截图出现中文，被 E2 卡住 | 截图前先跑 `check-web-i18n-keys.py` + `check-i18n-usage.py`；缺 key 记录到产品侧待修清单，截图 manifest 标注例外 |
| 演示数据与中文图不一致导致正文描述对不上 | 图文不符，读者困惑 | manifest 里同时登记 `zhImage`，审校时中英图并排比对 |
| vdoing 侧栏双份维护，日后加页漏改 | 英文站导航缺页 | 门禁 E7：英文页存在但未出现在 `sidebar.en.ts` 即 WARN；加页 checklist |
| 653 张图体积（约 130MB）拖慢构建 | 构建时间/仓库变大 | 英文截图统一 `pngquant`/WebP 压缩；必要时走 CDN（站点已用 R2） |
| 翻译质量不可控 | 英文站不可用 | 术语表 + 分批人工审校 + 抽样评分卡；不追求 100% 机翻一次成型 |
| 历史版本页被英文用户访问到 | 404 或中文页 | 英文导航不暴露历史版本；`/en/` 下无历史路由 |

---

## 6. 待拍板的三个决策

1. **历史版本是否进英文站**：本计划默认不进（省 42 篇 / 351 张图 / 3 万字）。若要进，工期 +2 周。
2. **英文站 permalink 风格**：本计划默认 `/en/pages/<slug>/`（与现网 `/pages/<slug>/` 对齐）。若要用 `/en/<章节路径>/`，需额外做 301 映射。
3. **是否引入翻译记忆（TM）**：247 篇批次间复用率高（安装/构建套路重复），建议用 `术语表 + 段落级缓存` 自建，不必上商业 CAT。

---

## 附录 A：基线数据复现命令

```bash
# 1. 站点语言注册现状
grep -n "locales" -A12 docs/.vuepress/config.ts

# 2. 前端英文包覆盖（缺键/空值/残留中文）
python3 - <<'PY'
import json,re
def flat(d,p=''):
    o={}
    for k,v in d.items():
        kk=f"{p}.{k}" if p else k
        o.update(flat(v,kk)) if isinstance(v,dict) else o.setdefault(kk,v)
    return o
zh=flat(json.load(open('jpom-parent/web-vue/src/i18n/locales/zh_cn.json')))
en=flat(json.load(open('jpom-parent/web-vue/src/i18n/locales/en_us.json')))
cjk=re.compile(r'[\u4e00-\u9fff]')
print(len(zh),len(en),len([k for k in zh if k not in en]),sum(1 for v in en.values() if isinstance(v,str) and cjk.search(v)))
PY

# 3. 文档与图片规模
find docs -name '*.md' -not -path '*node_modules*' | wc -l
find docs/.vuepress/public -type f \( -name '*.png' -o -name '*.jpg' \) | wc -l
```

## 附录 B：第一批可立即执行的 5 个动作

1. 导出 `en_us.json` 中界面标签英文值，作为《术语表》锚点。
2. 写 `docs-shots.manifest.mjs` 首版：只覆盖"安装使用 + 节点项目"两章约 40 张图。
3. 搭 `/en/` 骨架 + 3 篇样稿（install / quickstart / build），跑通构建。
4. 用 `playwright` 对 `/#/node/project/list` 在 en-us 下截第一张图，验证语言切换与数据集。
5. 扩展 `check-docs-site.py`，把 E1–E4 先落地为 FAIL 级门禁。
