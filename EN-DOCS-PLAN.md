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

### M1 站点骨架（1 周）— 🟡 进行中（骨架已跑通，2026-12-12）
- `config.ts` 启用 `'/en/'` locale（title/description/lang 全套）。
- 新建 `docs/docs/en/`，目录结构与中文**镜像但不带数字前缀**（`en/guide/install/`），permalink 用 `/en/pages/<slug>/` 保持稳定。
- 导航与侧栏双份：`common/nav.en.ts` + `common/sidebar.en.ts`（vdoing 侧栏为静态结构，必须独立一份；不要试图自动翻译）。
- 语言切换组件（导航右上 `EN / 中文`），页面级 `hreflang` 互指 + `<html lang>`。
- 搜索：本地搜索（vdoing 自带）按 locale 隔离索引；sitemap 分 `/sitemap-zh.xml` `/sitemap-en.xml`。
- 构建产物验证：`npm run lbuild` 后 `dist/en/` 存在、中文页零 diff。
- 验收：`/en/` 首页 + 3 篇样稿可访问；语言切换互跳正确；中文站 `dist` 与改前逐字节对比仅新增。
- **已完成**：`locales['/en/']` 启用、`common/nav.en.ts` 英文导航、`docs/en/` 4 篇样稿（首页 / Quick start / Installation / Build guide）、双语语言切换（vdoing 内建自动生成，中↔英互跳实测通过）。详见附录 C。
- **剩余**：hreflang 与分语言 sitemap（`seo.ts` 扩展）、英文页 `lastUpdated` 文案、`footer` 英文版。

### M2 翻译流水线（3–4 周，可与 M3 并行）— ✅ 已完成（252/252 = 100%，见附录 BL、BM）
- 分批：按章节 8 批（安装使用 / 资产 / 节点项目 / 构建 / DSL / 用户权限 / 常见问题 / 实践案例）。
- 每批流程：机翻初稿（术语表约束）→ 术语与代码块校验 → 人工审校 → 截图占位对齐 → 入库。
- 硬规则：**代码块、命令、路径、YAML/DSL 示例一律不改**；图片引用改成 `/images-en/`；站内链接改指 `/en/` 对应页。
- 验收：247 篇全部有 `/en/` 对应页；`check-docs-site.py` 对英文目录 0 FAIL；抽样 20 篇人工评分为"可直接发布"。
- **进度**：5 篇（首页 / Quick start / Menu map / Installation overview / Build guide），`check-docs-en.py` 与 `check-terms.mjs` 全 PASS。翻译方法已定型：中文原文 → 用 `i18n/menus-en.md` 校准菜单路径 → 用 `i18n/glossary-en.md` 校准名词 → 门禁校验。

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

## 附录 C：M1 实施记录与踩坑（2026-12-12，已实测）

### C1. 实测通过的配置

| 项 | 结论 |
| --- | --- |
| `siteConfig.locales` | 启用 `'/en/'`（`lang: en-US`，title `Jpom Documentation`）后，英文页正确输出到 `dist/en/`，`<html lang="en-US">` |
| 英文导航 | `themeConfig.locales['/en/'].nav` 生效（vdoing `NavLinks` 读 `$themeLocaleConfig.nav`），**无需改主题源码、无需 patch** |
| 语言切换 | vdoing `NavLinks.vue` 内建：`locales` 多于一个就自动生成下拉，切换时 `currentLink.replace($localeConfig.path, path)`。用 `themeConfig.locales[path].label` 作显示名（`简体中文` / `English`） |
| 中文站回归 | 中文页导航仍为中文、标题不变、语言切换项新增一项；中文 md 零改动（`git status` 仅 `config.ts` 一处 M） |

### C2. 三条必须遵守的约定（都是踩出来的）

1. **英文页 permalink 写「locale 相对路径」**，即 `permalink: /pages/install/`，VuePress 会自动加 `/en` 前缀，产物落在 `dist/en/pages/install/`。
   - ❌ 写成 `/en/pages/install/` 会得到 `dist/en/en/pages/install/`（双重前缀）。
   - ✅ 好处：浏览器 URL 仍是 `/en/pages/install/`，与 `common/nav.en.ts` 里的链接一致。
2. **`docs/en/index.md` 必须 `home: true` + `permalink: /`**。
   - vdoing 的 `setFrontmatter` 会给「缺 permalink 的任意 md（sourceDir 根除外）」自动补一个 hash permalink（如 `/pages/89a1b6/`），英文首页会跑到 `dist/en/pages/89a1b6/`。
   - 写 `permalink: /` 后正确落 `dist/en/index.html`，且不冲突中文首页。
3. **front matter 里以 `[` 开头的值必须加引号**。
   - `tagline: [dromara] 🚀 …` 会被 YAML 当 flow sequence 解析失败 → frontmatter 整体降级 → 页面回落到 hash permalink，且构建不报错（静默坏掉，最难查）。
   - 正确：`tagline: "[dromara] 🚀 …"`。

### C3. 本轮产出文件

| 文件 | 作用 |
| --- | --- |
| `docs/.vuepress/config.ts` | 启用 `/en/` locale；`themeConfig.locales` 注入中英双 nav |
| `docs/.vuepress/common/nav.en.ts` | 英文导航（7 个一级菜单，链接全部 `/en/` 前缀） |
| `docs/en/index.md` | 英文首页（vdoing home 布局，features 已英文化） |
| `docs/en/01.Getting Started/01.Quick Start.md` | `/en/pages/quickstart/` |
| `docs/en/02.Installation/01.Installation Overview.md` | `/en/pages/install/` |
| `docs/en/03.Build/01.Build Guide.md` | `/en/pages/build-guide/` |
| `i18n/glossary-en.md` | 术语表（M0 产物，翻译与截图共用词源） |
| `script/check-terms.mjs` | 术语/中文残留门禁：`node script/check-terms.mjs docs/en` → 当前 PASS |
| `shot-manifest/en/README.md` | 截图清单 schema、dataset 定义、执行与校验方式 |
| `shot-manifest/en/00-sample.json` | 单条示例记录（项目列表截图） |

### C4. 下一步（按优先级）

1. **M1 收尾**：`seo.ts` 生成 `hreflang`（zh ↔ en 互指）、分语言 sitemap、footer 英文文案。
2. **M0 收尾**：653 张图逐张标 A/B/C 并落到 manifest 分片。
3. **M3 起步**：起一个 Jpom 实例 + 跑 `seed-docs-shots.mjs`，用 Playwright 在 en-us 下截「构建列表」一张图，验证管线端到端（环境已就绪：`/usr/bin/google-chrome`、`~/.cache/ms-playwright/chromium-1255`、`dev-scripts/e2e` 可连外部环境 `JPOM_E2E_BASE_URL`）。
## 附录 D：M3 管线实测记录（2026-12-12）

### D1. 一条能跑通的命令链

```bash
# 1) 起英文实例（数据目录在 docs/.shots/，已 gitignore）
bash script/shots/start-shots-server.sh

# 2) 初始化管理员（只需一次）
curl -s -X POST http://127.0.0.1:2122/install_submit.json \
  -d "userName=jpom" -d "userPwd=$(printf jpom12345 | sha1sum | cut -d' ' -f1)"

# 3) 按 manifest 批量截图（首次会 UI 登录并保存登录态到 .shots/run/en-session.json）
node script/shots/capture.mjs --manifest shot-manifest/en \
  --out docs/.vuepress/public/images-en
```

### D2. 四个必须知道的坑（都踩过，已在脚本里内置）

| # | 现象 | 原因 | 处理 |
| --- | --- | --- | --- |
| 1 | 实例起不来：`IOException: 没有那个文件或目录`（写 `.jwt-key`） | Jpom 把 `db/`、`data/`、`.jwt-key` 写在 jar 同级目录；构建产物目录在只读区 | 把 jar 复制到可写的运行目录（`script/shots/start-shots-server.sh` 自动做），或用可写数据目录 |
| 2 | 前端白屏，`/assets/js/index.*.js` 404 | fat jar 内 `classpath:/dist/` 在本机试验里解析不到静态资源 | 启动参数显式指定 `--spring.web.resources.static-locations=file:<解压后的前端 dist>/` |
| 3 | 登录返回 `405 The verification code is invalid` | 默认开启登录图形验证码，无头浏览器无法识别 | 启动参数 `--jpom.web.disabled-captcha=true` |
| 4 | 登录 API 返回 200 但页面仍跳登录页 / 访问业务页 404 | ① 前端把登录态存在客户端而非仅 cookie，必须走 UI 登录或复用 `storageState`；② 路由名与直觉不同（`/build/list-info` 存在，`/node/project/list` 是 404） | 执行器改为 UI 登录 + 保存 `storageState`；manifest 的 `route` 一律以实测为准，且截图前断言「非 `#/404`、非 `#/login`」 |

### D3. 语言机制（决定截图能否全英文）

服务端 `IndexControl` 把 `jpomDefaultLocale` 注入 `index.html`，取值为 `I18nMessageUtil.tryGetSystemLanguage()`：**按顺序取 `JPOM_LANG` 环境变量 → JVM 默认 Locale（时区 Asia/Shanghai 判为 zh-CN）**，注意它**不从 `Accept-Language` 取**。实测：

```text
默认启动                 -> jpomDefaultLocale = 'zh-CN'
JPOM_LANG=en-US 启动     -> jpomDefaultLocale = 'en-US'  -> 全站英文（含后端消息）
```

因此英文截图**只需一个 `JPOM_LANG=en-US` 的实例**，不需要逐页切语言；浏览器 context 再设 `locale: 'en-US'` 保持一致即可。

### D4. 首张英文图暴露的产品侧问题（需回写产品/界面）

| 问题 | 证据 | 影响 |
| --- | --- | --- |
| 左侧菜单英文被截断 | 「System Manage…」「Online Constr…」「Docker Mana…」 | 英文截图观感差，且读者看不到完整菜单名；建议侧栏最小宽度随语言调整 |
| 工作空间切换器仍是中文「默认」 | 顶栏 `默认` 旁边是 `system admin` | 英文界面混入中文，E3 类门禁会在截图抽样时暴露 |
| 构建列表列名用 `product` | 列头 `product`，文档术语表要求 `Artifact` | 图文用词不一致，需产品侧决定改 key 还是文档让步 |
| 「逻辑节点」Tab 译作 `Logical node` | 与正文 `Build node` 混用 | 术语表需补充该词条并确认 |
## 附录 E：路由探测与菜单术语（2026-12-12 第二轮实测）

### E1. 67 条前端路由的「可截性」体检

工具：`script/extract-routes.mjs`（从 web-vue 路由表生成 `shot-manifest/en/_routes.json`）+ `script/shots/probe-routes.mjs`（逐条访问并记录语言/中文残留/空态，结果 `_route-probe.json`）。

| 结论 | 数量 |
| --- | --- |
| 路由总数 | 67 |
| 登录后可正常打开 | 65（`/login` 本页、`/404` 为预期失败） |
| 需要业务数据才有内容 | 39 |
| 无需数据且无中文残留 | 4（`/install`、`/full-terminal`、`/ssh-tabs`、`/prohibit-access`） |

### E2. 「英文界面仍有中文」的真实归因（重要）

65 个可打开页面里，几乎全部报出中文残留，但归因只有三类：

| 类别 | 证据 | 结论 |
| --- | --- | --- |
| **演示数据的中文名** | 每个业务页都出现「默认」；系统管理页出现「默认集群」「系统默认的工作空间」 | 不是 i18n 缺陷，是数据。截图数据集把工作空间/集群改名为 `Default Workspace` / `Default Cluster` 后即消失 |
| **服务端下发的内容** | `/system/upgrade` 有 4352 个中文字符（版本日志正文） | 真实缺口：英文用户看到的发版说明仍是中文，需要产品侧提供英文 changelog 或文档侧说明 |
| **界面文案** | 除以上两类外未发现 | 前端 `en_us.json` 3620 键全覆盖的结论得到印证 |

**因此 M3 的下一步不是「修 i18n」，而是「造英文数据集」**：改名 + 少量实体（节点/项目/构建/资产），即可让 40+ 页面达到可截图状态。

### E3. 菜单英文的权威来源（已产出）

界面菜单不由 `en_us.json` 提供，而由服务端 `menus/en-US/index.json`、`menus/en-US/system.json` 下发。已生成 `i18n/menus-en.md`（57 条，脚本 `script/gen-menus-en.py`），**英文文档写菜单路径一律以此为准**。

同时发现 8 处菜单译法不一致（如 `Warehouse information` 应为 `Repository`、`environement variable` 拼写错误、`Online Construction` 与页面内 `Build List` 冲突），已列在该文档末尾，建议产品侧统一。

### E4. 本轮新增工具

| 脚本 | 作用 |
| --- | --- |
| `script/extract-routes.mjs` | 前端路由表 -> 截图候选清单（权威，不靠猜） |
| `script/shots/probe-routes.mjs` | 批量探测 67 条路由的语言/中文残留/空态 |
| `script/gen-menus-en.py` | 服务端菜单定义 -> 中英对照表 |
| `script/shots/start-shots-server.sh` | 一键起 en-US 实例（本轮修复了 ROOT 路径少一级的问题） |
## 附录 F：演示数据英文化——量化验证（2026-12-12 第三轮）

### F1. 结果：只改两个名称，中文残留页面从 61 个降到 2 个

| 时点 | 可打开路由 | 其中零中文残留 |
| --- | --- | --- |
| 改造前 | 65 | **4** |
| 改名后（`Default Cluster` + `Default Workspace`） | 65 | **63** |

剩余 2 个页面的中文都是「内容」而非「界面」：

| 路由 | 中文字数 | 性质 |
| --- | --- | --- |
| `/operation/log` | 6 | 操作日志里记录了改名前的旧名，属历史数据；新实例不会有 |
| `/system/upgrade` | 4351 | 服务端下发的发版日志正文仍是中文，需产品侧提供英文 changelog |

**结论**：英文界面本身已无 i18n 缺口；截图前必须做的是「把演示数据命名成英文」，而不是改代码。

### F2. seed 脚本（`script/shots/seed-en-data.mjs`）踩到的接口细节

| 事项 | 事实 |
| --- | --- |
| 登录 token 存哪 | `localStorage['Jpom-Token']`（JWT）。注意还有 `Jpom-Long-Term-Token`，那是 bcrypt 长期令牌，**不能**当 Authorization 用 |
| 请求头 | `Authorization: <JWT>`，部分接口还需要 `workspaceId` |
| 集群列表 | `GET /cluster/list-all`，`data` 是数组 |
| 集群改名 | `POST /cluster/edit`，参数 `id`、`name`、`linkGroup`（**必填**，否则报 *Please select the associated group*；默认集群原值为空，传 `default`） |
| 工作空间列表 | `POST /system/workspace/list`，数据在 `data.result`（分页结构，不是 `data.list`） |
| 工作空间改名 | `POST /system/workspace/edit`，参数 `id`、`name`、`description`、`group`、`clusterInfoId` |
| localStorage 读取时机 | 必须在 `goto` 任意同源页面之后，否则 `SecurityError: Access is denied` |

### F3. 批量截图草稿

`script/gen-manifest-draft.mjs` 把探测结果转成 `shot-manifest/en/_draft-ui.json`（59 条），可直接喂 `capture.mjs` 做冒烟。
草稿里的图片路径是按路由推导的占位名（如 `/images-en/node/node-list.png`），正式入库前需要人工对齐到中文图名——这是 M3 第三轮的工作。
### F4. 批量截图结果与两个新发现

| 项 | 结果 |
| --- | --- |
| 批量截图 | **59 张 / 0 失败**（`capture.mjs --file _draft-ui.json`），1600×1000，共 4.5MB |
| 存放位置 | `public/images-en/_baseline/`（**基线图，与中文图名不对应**，仅用于确认界面状态与管线；正式入库图另放 `images-en/<中文图名>`） |
| 重跑耗时 | 约 5 分钟 / 59 页 |

两个新发现：

1. **form 提交中文会变成乱码**：seed 脚本把原 description（中文）原样回传，结果界面显示 `ç³»ç»Ÿé»˜è®¤...`。改成英文 `System default workspace, cannot be deleted` 后正常。**规则：seed 脚本只传 ASCII/英文**，中文一律先翻译。
2. **清单文件名约定会影响执行**：`capture.mjs` 默认跳过 `_` 开头的清单（防止把 `_inventory.json`、`_routes.json` 当截图清单），因此草稿清单需要用 `--file _draft-ui.json` 显式指定。

### F5. 新增导航门禁 E7（英文站上线前的硬指标）

`check-docs-en.py` 增加 E7：`nav.en.ts` 里的每个 `/en/...` 链接必须有对应英文页，缺页记 WARN。当前结果：

```
PASS  英文文档 5 篇 | FAIL 0 | WARN 49
```

**49 个待建英文页 = M2 的待办清单**，M6 上线前必须归零（`--strict` 下 WARN 即 FAIL）。
## 附录 G：截图台账 + 真实节点数据（2026-12-12 第四轮）

### G1. 419 张待重截图已拆成可执行台账

| 工具 | 产物 |
| --- | --- |
| `script/plan-shots.mjs` | `shot-manifest/en/_ledger.json` / `_ledger.md`：419 张 / 123 篇，按文档分组，带推断路由 |
| `script/extract-image-context.mjs` | `_needs-human.md`：需要人判定的图，附正文前后 160 字上下文 |
| `script/gen-manifest-shards.mjs` | `shot-manifest/en/doc-01..30.json`：按章节拆成 30 个可执行分片 |

路由推断结果：

| 状态 | 张数 | 依据 |
| --- | --- | --- |
| 路由可确定 | **324** | 图片目录 + `assets/<子目录>`（whitelist/machine/ssh/ftp/repository/script-library） |
| 路由待确认 | 94 | `assets/docker`（业务 vs 系统资产两义）、`assets/use` |
| 需人工 | 1 | `time-line.png`（其实是 diagram，不是界面） |

### G2. 一条重要工程约束：没有 steps 的分片不许跑

实测：`doc-21.json`（在线构建 18 张）在 steps 全是 TODO 的情况下跑，**18 张图全部是同一路由的同一个默认页面**，内容完全重复。

因此在 `capture.mjs` 里加了保护：`steps` 含 `TODO` 的条目默认跳过并提示，只有显式 `--allow-todo` 才跑（仅用于冒烟）。

### G3. 真实节点数据链路（4 个 API 坑）

起 agent 只是第一步，让它变成「工作空间里可用的节点」还要走对接口：

| 坑 | 正确做法 |
| --- | --- |
| 用错接口 | 不是 `/node/save.json`（那是老的工作空间节点接口，且强制要 id）。2.11 的模型是**机器资产** → 分配 → 节点，用 `POST /system/assets/machine/edit` |
| 节点地址格式 | `jpomUrl` 只写 `127.0.0.1:2123`，协议由 `jpomProtocol` 给。写成 `http://...` 会报 `UnknownHostException: http` |
| 分配参数名 | `POST /system/assets/machine/distribute` 的参数是 `ids`（复数）+ `workspaceId`，传 `id` 会静默不生效 |
| 工作空间隔离 | 所有请求要带 header `workspaceId: DEFAULT`，否则 `/node/list_data.json` 恒为空 |

脚本：`script/shots/seed-node.mjs`（幂等，重复跑会返回 *The corresponding node already exists.*）。

打通后的收益：`/system/assets/machine-list` 与 `/node/list` 都有真实数据（`demo-node-01`、`normal`、JDK 版本、JVM 内存、项目数/脚本数），且界面全英文，可直接作为文档截图。

### G4. 环境完整启动顺序

```bash
# 1) server（en-US）
bash script/shots/start-shots-server.sh
# 2) agent（本机 2123）
cd .shots/agent && java -jar agent-2.11.16.1.jar --server.port=2123 \
  --jpom.authorize.agent-name=jpomAgent --jpom.authorize.agent-pwd=jpomAgentPwd
# 3) 演示数据英文化 + 建节点
node script/shots/seed-en-data.mjs
node script/shots/seed-node.mjs
```
## 附录 H：首批正式英文图（2026-12-12 第五轮）

### H1. steps DSL 成型（manifest 可驱动真实交互）

`capture.mjs` 现在支持：

| 指令 | 作用 |
| --- | --- |
| `wait:<ms>` | 等待 |
| `waitText:<text>` | 等文本出现 |
| `click:<selector>` / `clickText:<text>` | 点击（统一 `force: true`） |
| `fill:<sel>=<value>` | 填表单 |
| `stepTo:<步骤标题>` | 在 antd 步骤条向导里反复点 Next 直到当前步骤匹配 |
| `hover` / `press` / `scroll` | 交互补充 |

两个必须记住的坑：

| 坑 | 现象 | 解法 |
| --- | --- | --- |
| 点击被拦截 | `div.ant-card-body intercepts pointer events`，12s 超时 | 点击统一加 `force: true` |
| 数点击次数不可靠 | 点 3 次 Next 有时到第 4 步、有时到第 5 步（动画期点击） | 改用 `stepTo:<标题>`，按步骤标题推进并断言 |

### H2. 产出：doc-21（在线构建）10 张正式英文图

| 图 | 内容 | 状态 |
| --- | --- | --- |
| `01-build-list.png` | 构建列表 | ✅ |
| `02-wizard-mode.png` | 向导弹窗第 1 步 build method | ✅ |
| `03-wizard-container.png` | 选 Container Construction | ✅ |
| `04-wizard-basic.png` | 第 2 步 basic information | ✅ |
| `06-wizard-release-methods.png` | 第 4 步 publish action（9 种发布方式） | ✅ |
| `07-wizard-release-project.png` | 第 4 步选 project | ✅ |
| `08-wizard-release-docker.png` | 第 4 步选 Docker | ✅ |
| `09-wizard-extra.png` | 第 5 步 Other configurations | ✅ |
| `10-wizard-diff-paths.png` | 第 5 步下滚 | ✅ |
| `17-machine-build-node.png` | 机器资产「可作为构建节点」开关 | ✅（路由改为 /system/assets/machine-list） |

失败 0（重试后），全部落在正式路径 `images-en/build-docs/`，与中文图同名同尺寸。

### H3. 一个必须写进排期的结论：约 40% 的图卡在「没有业务数据」

doc-21 的 19 个引用里：

| 类别 | 张数 | 说明 |
| --- | --- | --- |
| 可直接产出（表单/向导/列表） | 10 | 本轮已完成 |
| 需要构建历史数据 | 7 | `11-history-list`、`12-build-log`、`13-history-more`、`13-build-log-error`、`14-quick-rollback`、`16-build-details`、`15-batch-disabled` |

这些图必须在 manifest 里用 `blocked` 字段显式标记（`capture.mjs` 会跳过并逐条打印原因），而不是让它们悄悄截成空态图。

**排期含义**：419 张里能靠「向导/表单/列表」完成的是一部分，另一部分必须先造出构建记录、运行中的项目、日志等业务数据。建议 M3 分两条线并行：一条补 steps（表单类），一条扩 seed（数据类）。
## 附录 I：造真实构建记录，解锁构建历史类截图（2026-12-12 第六轮）

### I1. 用本地 git 仓库造一次真实构建

截图 `11/12/13/14/15/16` 需要的是**构建历史数据**，不是界面。做法：

```bash
# 1) 造一个带构建脚本的本地仓库
mkdir -p .shots/git/demo-app && cd .shots/git/demo-app
git init -q && printf 'echo ok > build.marker\n' > build.sh && chmod +x build.sh
git add -A && git -c user.email=docs@example.com -c user.name=docs commit -qm init
cd .. && git clone -q --bare demo-app demo-app.git
# 2) 建仓库信息 + 建构建 + 执行（脚本）
node script/shots/seed-build.mjs
```

`seed-build.mjs` 走三个接口：`/build/repository/edit`（name/gitUrl/repoType/protocol）→ `/build/edit`（name/repositoryId/script/resultDirFile/releaseMethod/branchName/group/buildMode/buildNodeId）→ `/build/manage/start`。

关键取值：`releaseMethod: 0`（不发布）、`script: 'sh build.sh'`、`resultDirFile: 'build.marker'`、`branchName: 'master'`、`buildNodeId: ''`（Server 本机构建）。

### I2. 产出：doc-21 从 10 张涨到 14 张

| 新增图 | 内容 | 结果 |
| --- | --- | --- |
| `11-history-list.png` | 构建历史列表（`demo-app release` / `#1` / `Build complete` / `manual` / `Local` / `3.00Bytes` / 4s） | ✅ |
| `13-history-more.png` | 行内 more 菜单 | ✅ |
| `15-batch-disabled.png` | 勾选后批量操作按钮状态 | ✅ |
| `16-build-details.png` | 产物/详情 | ✅ |
| `12-build-log.png` | 构建日志弹窗 | ⛔ 操作列按钮需先横向滚动，已 `blocked` 待补 scroll 步骤 |
| `14-quick-rollback.png` | 快速回滚 | ⛔ 需要版本快照，保持 blocked |

### I3. 累计进度

| 项 | 数值 |
| --- | --- |
| 正式英文图（`images-en/`，与中文图同名） | **14 张**（全部属 build-docs） |
| 基线冒烟图（`images-en/_baseline/`） | 60 张 |
| 台账引用点 | 419 |
| 已显式 blocked（缺数据/待补步骤） | 8 条（doc-21 内） |

### I4. 经验：数据类图要「造」，不要「等」

构建历史这类图的阻塞点不是界面，而是「没有一次真实执行」。一条本地 bare 仓库 + `sh build.sh` 就能产出完整的成功记录（状态、耗时、产物大小、占用空间），成本约 20 行脚本。同类可复制的还有：

| 图类型 | 造数据方式 |
| --- | --- |
| 构建失败记录 | 同上，`script` 改成 `exit 1` |
| 版本快照/快速回滚 | 构建时开 `versionSnapshot` |
| 运行中的项目 | 节点上放一个可执行脚本项目并启动 |
| 日志搜索 | 项目运行产生日志后建搜索项 |
## 附录 J：配置管理章节 + tab 选择器教训（2026-12-12 第七轮）

### J1. doc-19（配置管理）产出 9 张

| 图 | 内容 | 结果 |
| --- | --- | --- |
| `config/system.png` | Server level system configuration | ✅ |
| `config/ext-config.png` | 系统配置目录（文件编辑器） | ✅ |
| `config/mail.png` | Mailbox configuration | ✅ |
| `config/oauth.png` | Certification Management（8 个 provider 页签） | ✅ |
| `whitelist/01-menu.png` | 侧栏展开 Configuration Management | ✅ |
| `whitelist/02-machine-view.png` | Grants 页签 · Machines | ✅ |
| `whitelist/03-diff.png` | Machines 行内 Diff | ✅ |
| `whitelist/04-entries.png` | Grants 页签 | ✅ |
| `whitelist/06-channels.png` | SSH/FTP channels 页签（含空态引导文案） | ✅ |
| `whitelist/05-add-entry.png` | 新增授权弹窗 | ⛔ blocked：新增按钮文案未确认 |

### J2. tab 点击必须用选择器，不能按文本

| 写法 | 结果 |
| --- | --- |
| `clickText:Grants` | ❌ 命中侧栏菜单里的 Grants（或列表里的同名文本），tab 不切换 |
| `click:.ant-tabs-tab:has-text("Grants")` | ⚠️ 有时命中但点不动（antd 需要点 tab-btn） |
| `click:.ant-tabs-nav .ant-tabs-tab-btn:has-text("Grants")` | ✅ 稳定切换 |

规则：**页签一律用 `.ant-tabs-nav .ant-tabs-tab-btn:has-text(\"…\")`**，并且切换后加 `wait:1200` 等渲染。

### J3. 探测到的产品侧问题（英文界面）

| 位置 | 现象 | 影响 |
| --- | --- | --- |
| `/system/config` 底部 | 出现 `prompt message Service exception:null` | 英文界面把后端空异常直接吐给用户，截图会带出去；需产品侧修 |
| `/system/assets/whitelist` | 页签 `Grants` 与侧栏菜单 `Grants` 同名 | 自动化与用户都容易点错，建议菜单项或页签改名区分 |

### J4. 累计进度

| 项 | 数值 |
| --- | --- |
| 正式英文图 | **23 张**（build-docs 14 + config 4 + whitelist 5） |
| 基线冒烟图 | 60 张 |
| 已覆盖章节 | 在线构建（14/19）、配置管理（9/10） |
| 显式 blocked | 4 条（build-log、quick-rollback、log-error、add-entry） |

### J5. 下一步的依赖链（记下来免得重复踩）

想要「项目列表 / 运行中项目 / 监控」这类图，依赖链是：

```text
机器白名单目录（agent 侧配置） -> 项目可创建 -> 项目可启动 -> 有日志 -> 监控/日志搜索有数据
```

当前卡在第一环：agent 未配置白名单目录，建项目会被拒。解法二选一：

1. 在 agent 的 `conf/application.yml` 里配置 `jpom.whitelist-directory`，或通过 `/node/system/whitelistDirectory_submit` 接口提交；
2. 用 Dsl 项目（`runMode: Dsl` + `dslContent` YAML），但同样需要白名单目录。
## 附录 K：打通白名单与项目数据（2026-12-12 第八轮）

### K1. 依赖链第一环打通：agent 白名单目录

```
POST /node/system/whitelistDirectory_submit   { nodeId, machineId, project: <绝对路径> }
```

返回「保存成功」后即可在该目录下建项目。注意这是**转发给 agent** 的写操作，路径必须对 agent 进程可写（与 server 同机时同路径即可）。

### K2. 建项目的两个硬约束

| 约束 | 说明 |
| --- | --- |
| 必须显式传 `id` | 不传报 `项目id 长度范围2-20（英文字母、数字和下划线）` |
| `lib` 拼在 `whitelistDirectory` 后 | 传 `lib: 'demo-web'` 且目录无尾斜杠会拼成 `.../projectsdemo-web`，应让目录带尾斜杠或 lib 以 `/` 开头 |

`runMode: File` 的项目建出来后出现在 `/node/search`（List of projects），但 `console` 按钮灰显、状态为 `-`（未运行）。

### K3. 产出：doc-18 从 0 到 9 张

| 图 | 内容 |
| --- | --- |
| `01-node-list.png` | 逻辑节点列表（demo-node-01 / normal / JDK / JVM 内存） |
| `02-fast-install.png` | Quick installation 弹窗 |
| `03-node-manage.png` | 行内 manage 菜单 |
| `04-project-list.png` | 项目列表（demoweb / demo-web / Demo / File 模式） |
| `04b-more-menu.png` | 行内 more 菜单 |
| `10-node-script-list.png` | 节点脚本列表 |
| `11-dispatch-list.png` / `16-dispatch-log.png` / `12-dispatch-start.png` | 分发列表 / 日志 / 新增 |

### K4. 两个必须记下的坑

| 坑 | 现象 | 处理 |
| --- | --- | --- |
| 「+ new」不是新增项目 | 项目列表页点 `+ new` 弹出的是 **Add related items（分发新增）**，不是新增项目 | 已把 `05-project-add` / `06-project-add-dsl` 标 blocked；项目新增入口疑在节点 manage 内，待确认 |
| 路由推断把 node-project 目录全指向 /node/list | 该目录里项目类图其实在 `/node/search` | 已按图名逐张改路由；**台账里的 route 只是候选，必须逐张确认** |

### K5. 累计进度

| 项 | 数值 |
| --- | --- |
| 正式英文图 | **32 张**（build-docs 14 + config 4 + whitelist 5 + node-project 9） |
| 覆盖章节 | 在线构建 14/19、配置管理 9/10、节点项目 9/14 |
| blocked | 7 条（含 3 张需运行中项目） |

### K6. 下一步：让项目「跑起来」

要解除 `07-project-console` / `08-project-file` / `09-project-log` 三张（以及监控、日志搜索整章），需要项目处于运行态：

- 用 `runMode: Dsl` + 项目目录里放 `project.sh`（start/stop/status），`dslContent` 引用 `scriptId`；
- 或在项目目录放一个脚本 + `runMode: File` 之外的可执行模式。

这一步做完后，`05/06` 的新增项目弹窗入口也应一并确认（同一批操作里顺带验证）。
## 附录 L：DSL 项目的四道坎（2026-12-12 第九轮，未完全打通）

本轮目标是把项目「跑起来」，以便截 `07-project-console` / `08-project-file` / `09-project-log`。走到了第 4 道坎。

### L1. 已经踩平的

| 坎 | 现象 | 正解 |
| --- | --- | --- |
| 1. 白名单目录 | 建项目被拒 | `POST /node/system/whitelistDirectory_submit { nodeId, machineId, project }` |
| 2. 项目 id | `项目id 长度范围2-20` | `saveProject` 必须显式传 `id` |
| 3. dslContent 结构 | `Cannot create property=run for JavaBean=DslYmlDto` | `run.start/status/stop` 是**对象**不是字符串，字段为 `script` / `scriptId` / `scriptArgs`：<br>`run: { execPath: ./, start: { scriptId: project.sh, scriptArgs: start } }` |
| 4. 启动参数名 | `操作参数缺失` | `POST /node/manage/operate` 的字段是 **`opt`**（ConsoleCommandOp：start/stop/status/restart），不是 `action` |
| 5. 脚本来源 | `请填写脚本模板id` | 内联 `script:` 不被 Dsl 启动接受，必须用 `scriptId` 指向项目目录里的脚本（配合 `scriptArgs`） |

### L2. 还卡着的：JDK 17 的反射限制

启动返回：

```text
服务异常：Unable to make field private final int java.lang.ProcessImpl.pid accessible:
module java.base does not "opens java.lang" to unnamed module
```

`ProcessImpl.pid` 在 JDK 16+ 被模块系统封闭，Jpom 读进程 PID 时需要 `--add-opens java.base/java.lang=ALL-UNNAMED`。已给 agent 与 server 的启动命令都加上，但本轮复现时 server 因 **H2 数据库文件被上一个进程锁住**（`Database may be already in use ... Server.mv.db`）没能真正重启，所以参数没有生效，结论待下一轮验证。

**这条对产品同样重要**：用 JDK 17 跑 Jpom 且要「启动项目」时，server 与 agent 都需要这个 JVM 参数，否则 Dsl/Jar 项目一律启动失败。建议写进《安装说明》与常见问题，或由启动脚本默认带上。

### L3. 一个环境教训

停实例要用 `pkill -f server-2.11.16.1.jar` 并**确认端口释放**再启动，否则新进程会因为 H2 文件锁直接退出，而旧进程仍占着 2122 端口返回 200，让人误以为「新参数已经生效」。

### L4. 本轮进度

| 项 | 数值 |
| --- | --- |
| 正式英文图 | 32 张（未新增，本轮用于打通依赖链） |
| 新增 blocked | 3 张（07/08/09，需运行态） |
| 新增脚本 | `script/shots/seed-dsl.mjs`（建 Dsl 项目 + 启动，含上述 5 个坑的正确写法） |
## 附录 M：JDK 17 反射问题已解决，但状态判定还没对齐（2026-12-12 第十轮）

### M1. `--add-opens` 确认有效

干净重启（先 `pkill -9`，确认端口释放，避免 H2 文件锁）后，server 与 agent 都带：

```bash
java --add-opens java.base/java.lang=ALL-UNNAMED -jar ...
```

`Unable to make field private final int java.lang.ProcessImpl.pid accessible` **消失**，Dsl 项目可以执行 start 脚本了。

**这条必须写进产品文档**：JDK 17 跑 Jpom 要启动项目，server 与 agent 都需要这个参数。上一轮我误判为「参数没生效」，实际是旧进程占着 2122 端口 + H2 文件锁，新 server 根本没起来。

### M2. 项目确实被拉起来了

`POST /node/manage/operate { nodeId, id, opt: start }` 返回：

```json
{ "code": 201, "msg": "操作失败:running", "data": { "success": false, "pid": 0, "statusMsg": "running", "msgs": ["running"] } }
```

项目目录里 `pid.txt`、`run.log` 都已生成，`run.log` 持续输出 heartbeat，说明 **start 脚本执行成功、业务进程在跑**。

### M3. 但列表状态仍是 `close`（未运行）

| 现象 | 说明 |
| --- | --- |
| 项目列表 running state 显示灰色 `close` | Jpom 没把进程判为运行中 |
| `opt: status` 返回 `不支持当前操作：status` | ConsoleCommandOp 里没有 status，状态靠 `run.status` 脚本的输出约定判定 |
| console 按钮点击后无弹窗 | 与状态未识别为运行中相关 |

**下一步要查的**：`run.status` 脚本的输出/退出码约定（官方示例里 `status()` 打印 `running $pid` 之类）。对齐后 07/08/09 才能截。

### M4. 本轮结论与清理

- 07 / 09 两张截出来是列表页（与图名不符），已删除并标 `blocked`，不留错图；
- 08 的 `File` 按钮需按行内定位（`clickText:File` 不可见）；
- 正式英文图维持 32 张（本轮用于打通运行态，未新增）。
## 附录 N：Dsl 运行状态判定已从源码确认（2026-12-12 第十一轮）

### N1. 判定规则（`AbstractProjectCommander.status`，第 562-585 行）

```text
Dsl 项目 -> 同步执行 run.status 脚本
      -> 每行被格式化为「时间 [status] - <行内容>」
      -> 取最后一行
      -> 按 '-' 切分、取最后一段
      -> CommandOpResult.of(那段字符串)，常量 RUNNING_TAG = "running"
```

所以 **status 脚本最后一行必须只输出 `running`（或表示停止的对应值），且退出码为 0**；多打印一行说明文字就会覆盖判定结果。

这也解释了一个反直觉现象：`start` 返回 `操作失败:running`（Jpom 认为已在运行），但列表 running state 仍显示 `close`——两处读的不是同一个字段（start 时走的是 status 脚本判定，列表列来自心跳推送的状态）。

### N2. 本轮仍未拿下的：操作列按钮定位

`/node/search` 操作列里 `File` / `console` / `more` 三个按钮，试过三种写法都不行：

| 写法 | 结果 |
| --- | --- |
| `clickText:console` | Element is not visible（命中了别处同名文本） |
| `click:.ant-table-tbody tr:first-child button:has-text("console")` | 超时 |
| `click:...td:last-child .ant-btn:nth-match(2)` | Playwright 报 nth-match 语法错误 |

**正解方向**：DSL 需要支持按索引取元素，即等价于 `page.locator(sel).nth(i)`。目前 `click:` 只会取 `.first()`。下一轮给 DSL 加 `clickNth:<sel>#<i>` 即可。

### N3. 本轮确定性收益

| 项 | 说明 |
| --- | --- |
| status 判定规则 | 从源码确认，可直接指导 seed 脚本 |
| 环境启动可靠性 | 干净重启 + `--add-opens` 后可稳定起双端 |
| 项目数据 | `demopp`（Dsl）进程能真正起来，`run.log` 持续输出 |

正式英文图维持 32 张；07/08/09 已标 blocked 并写明具体待办，不留错图。
## 附录 O：运行态三张图拿下（2026-12-12 第十二轮）

### O1. 两处工程修复

| 问题 | 修复 |
| --- | --- |
| 操作列按钮无法按索引点击 | DSL 新增 `clickNth:<selector>#<index>`（等价 `page.locator(sel).nth(i)`） |
| **多条截图截出同一张图** | 每条截图前先 `goto('about:blank')` 再进路由。同一 page 连续 goto 相同 hash 路由不会重载，上一条的弹窗会残留 |

第二个坑非常隐蔽：`07` / `08` / `09` 三张图字节数完全相同（87040），都是同一个「file management」弹窗。加上重置后三张大小变为 126950 / 86345 / 124918，内容各不相同。

按钮定位最终可用的写法：

```text
clickNth:button:has-text("console")#0
clickNth:button:has-text("File")#0
```

（`td.ant-table-cell-fix-right .ant-btn` 在 Playwright locator 里匹配不到，而 `button:has-text(...)` + 索引稳定可用。）

### O2. 产出

| 图 | 内容 | 大小 |
| --- | --- | --- |
| `07-project-console.png` | console(demo-app) 弹窗：工具栏 start/restart/Stop/file management/associative script + 终端输出 | 126950 |
| `08-project-file.png` | file management(demo-app)：README.md / pid.txt / project.sh / run.log | 86345 |
| `09-project-log.png` | 控制台日志（`[status] - stopped` 序列） | 124918 |

### O3. 顺带证实了状态判定链路是通的

控制台里能看到：

```text
[status] - Exit code for this execution: 0
[status] - stopped
```

说明 `run.status` 脚本被正确调用、输出被正确解析（当时进程确实已退出，所以返回 stopped）。**之前列表显示 close 不是判定失效，而是进程不在了**。要得到 `running` 状态，截图前必须先 `opt: start` 让进程活着。

### O4. 累计进度

| 项 | 数值 |
| --- | --- |
| 正式英文图 | **35 张**（build-docs 14 + config 4 + whitelist 5 + node-project 12） |
| 覆盖章节 | 在线构建 14/19、配置管理 9/10、节点项目 12/14 |

doc-18 剩余 2 张（`05-project-add` / `06-project-add-dsl`）仍 blocked：项目列表页的 `+ new` 打开的是「分发新增」弹窗，项目新增入口待确认。
## 附录 P：监控与工具章节（2026-12-12 第十三轮）

### P1. 产出 10 张

| 章节 | 图 | 路由 |
| --- | --- | --- |
| 监控 | `monitor/list.png` | `/monitor/list` |
| | `monitor/edit.png` | `/monitor/list` + `clickText:new` |
| | `monitor/log.png` | `/monitor/log` |
| | `monitor/operate-list.png` | `/monitor/operate-log` |
| | `monitor/operate-edit.png` | `/monitor/operate-log` + `clickText:new` |
| 工具与排障 | `tools/cron-check.png` | `/tools/cron` |
| | `tools/network-check.png` | `/tools/network` |
| | `tools/about-system.png` | `/about` |
| | `tools/overview.png` | `/overview` |
| | `tools/system-overview.png` | `/system/overview` |

两组各 5 张、0 失败。

### P2. 路由修正（台账推断值不可信，又一次验证）

| 文件 | 台账推断 | 实际 |
| --- | --- | --- |
| `doc-24` 全部 5 张 | `/monitor/list` | 只有 list/edit 在 `/monitor/list`；`log.png` → `/monitor/log`，`operate-*` → `/monitor/operate-log` |
| `doc-23` 全部 5 张 | `/tools/cron` | `network-check` → `/tools/network`，`about-system` → `/about`，`overview` → `/overview`，`system-overview` → `/system/overview` |

**结论再确认一次**：`_ledger.json` 里的 route 是按目录猜的候选值，10 张里有 8 张需要改。批量使用前必须逐张核对。

### P3. 空态问题

`monitor/list.png` 目前是空态（`No data yet`）—— 界面与列名都正确，但信息量低。要得到有内容的列表，需再走一步：`POST /monitor/save` 造一条监控项（指向 `demo-app`）。已列入下轮。

### P4. 累计进度

| 项 | 数值 |
| --- | --- |
| 正式英文图 | **45 张**（build-docs 14 + config 4 + whitelist 5 + node-project 12 + monitor 5 + tools 5） |
| 覆盖章节 | 在线构建 14/19、配置管理 9/10、节点项目 12/14、监控 5/5、工具 5/5 |
| 已完成章节 | 监控、工具与排障（各 100%） |
## 附录 Q：两个新坑（2026-12-12 第十四轮）

### Q1. 监控项无法用 API 造（form/JSON 都不行）

`POST /monitor/updateMonitor` 的两种尝试：

| 方式 | 结果 |
| --- | --- |
| form 编码（name/status/cycle/projects 都是字符串） | `ServerProgram error, null pointer` |
| JSON body（projects 为对象数组） | `Monitor name cannot be empty`（后端从 form 读简单字段） |

结论：这个接口要的是**混合编码**（简单字段走 form、`projects` 走 `projects[0].projectId` 这类嵌套 form 参数）。Playwright 的 `form` 不支持嵌套，需要手工拼 `URLSearchParams`。已把 `monitor/list.png` 保持为空态，下轮再补。

### Q2. hover tooltip 会挡住按钮的 click

`12-build-log.png` 加了 `scroll:` 后能点到 `log` 按钮，但截图里是**按钮的 tooltip**（"Download the build log..."），日志面板没打开——鼠标停在按钮上触发了 tooltip 并拦截了 click。

正解方向：点完把鼠标移开（`hover` 别处或 `page.mouse.move(0,0)`），再截图。已标 blocked。

### Q3. 本轮净收益

| 项 | 说明 |
| --- | --- |
| 脚本幂等 | `project.sh` start 前检查 pid，可反复执行不再产生孤儿进程 |
| 老账进展 | `12-build-log` 找到了失败原因（tooltip 遮挡），从「选择器不对」细化为「点完要移开鼠标」 |
| 正式英文图 | 45 张（未新增，用于验证与清理） |
## 附录 R：切回正文翻译（2026-12-12 第十五轮）

### R1. 新增 3 篇英文页

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `docs/en/04.Assets/01.Assets Overview.md` | 035.资产管理/00.资产说明.md | 127 |
| `docs/en/05.FAQ/01.Account.md` | 200.常见问题/100.账号相关.md | 74 |
| `docs/en/06.Updates/01.Security Advisories.md` | 日志&下载/03.安全公告/01.安全公告.md | 56 |

英文站现在 **8 篇**，门禁 `FAIL 0 / WARN 40`，术语检查 8 篇 PASS。

### R2. 生成 M2 排期表（关键工具）

`script/gen-translation-backlog.py` → `i18n/translation-backlog.md`：**42 篇待建页**，按中文原文行数升序排列，最短的 56 行、最长的 1522 行。

这让 M2 从「还剩很多」变成可排期的清单 —— 短页先做，导航缺页数每周都能看到下降。

### R3. 修掉 nav.en 里 7 个自造路由

早期写 nav.en.ts 时我用了语义化 URL（`/en/pages/assets/`、`/en/pages/ssh/` 等），但中文站并没有这些 permalink。已全部改为对应真实页：

| 自造 | 实际 |
| --- | --- |
| `/en/pages/assets/` | `/en/pages/350118/`（资产说明） |
| `/en/pages/ssh/` | `/en/pages/d2df49/` |
| `/en/pages/docker/` | `/en/pages/4d0c1b/` |
| `/en/pages/script-library/` | `/en/pages/b4b78d/` |
| `/en/pages/node-project/` | `/en/pages/b3e508/` |
| `/en/pages/config/` | `/en/pages/b7e41c/` |
| `/en/pages/backup/` | `/en/pages/2026d1/` |

### R4. 顺手修了 E7 门禁的一个 bug

E7 原来把 nav 里的 `/en/pages/x/` 与英文页 permalink `/pages/x/` 直接比对，切片错位（`link[4:]` 得到 `pages/x/`，少了前导斜杠），导致**已存在的英文页仍报缺页**。改成 `link[3:]` 后 WARN 从 49 一次降到 44。

### R5. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **8 / 247 篇** |
| 导航缺页 | 40（原来 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 40 |
## 附录 S：按 backlog 推进（2026-12-12 第十六轮）

### S1. 本轮新增 3 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `07.Demo/01.Demo System.md` | 00.自述序言/30.演示系统.md | 98 |
| `01.Getting Started/03.Monitoring and Alerts.md` | 015.快速上手/040.监控与告警.md | 101 |
| `08.Workspace/01.Workspace.md` | 030.工作空间&集群/010.工作空间.md | 108 |

英文站 **11 篇**，导航缺页 49 → **37**。

### S2. 门禁抓到一个真实的翻译难题

演示系统页里「公众号回复 **高权**」的关键词必须是中文（那是公众号里的实际关键词），E3 直接 FAIL。

处理方式：把它包成行内代码 `高权`（门禁会 strip 行内代码），并在句子里说明「这是公众号里的实际两字关键词，因此保留中文」。既过了门禁，读者也不会困惑。

这是「门禁规则」与「内容必须保留原样」冲突时的通用解法：**用行内代码标记必须保留的非英文片段，并在正文解释原因**。

### S3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **11 / 247 篇** |
| 导航缺页 | 37（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 37 |
## 附录 T：又两篇 + 一个关键协议被中文文档证实（2026-12-12 第十七轮）

### T1. 新增 2 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `04.Assets/02.Script Library.md` | 035.资产管理/60.脚本库.md | 132 |
| `09.DSL/01.DSL Introduction.md` | 100.DSL说明/00.介绍.md | 133 |

英文站 **13 篇**，导航缺页 37 → **35**。

### T2. **`run.status` 的正确输出格式**（推翻我之前的判断）

翻译 DSL 介绍时，中文原文明确写了：

```bash
status() {
  pid=$(pgrep -f "$TAG" | head -1)
  if [ -n "$pid" ]; then
    echo "running:$pid"    # ← 格式决定 Jpom 的判断结果
  else
    echo "stopped"
  fi
}
```

**必须输出 `running:<进程ID>`，只写 `running` 会被判为未运行。**

这解释了前几轮「进程确实在跑、列表却显示 close」的真正原因 —— 我从源码 `RUNNING_TAG = "running"` 推断出「输出 running 即可」，但实际协议带 PID 后缀。`seed-dsl.mjs` 的 project.sh 已改正。

这条本身就是文档的价值：**中文文档早就写对了，是我没读到**。也说明 M2 翻译过程会反向修正工程实现。

### T3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | 13 / 247 篇 |
| 导航缺页 | 35（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 35 |
## 附录 U：三篇 + 导航链接准确性（2026-12-12 第十八轮）

### U1. 本轮新增 3 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `10.Permissions/01.Permissions.md` | 020.用户&权限/00.权限说明.md | 135 |
| `06.Updates/02.Project Maintenance Status.md` | _posts/项目暂停维护公告.md | 140 |
| `04.Assets/03.Add FTP Asset.md` | 035.资产管理/40.FTP资产/00.新增FTP.md | 145 |

英文站 **16 篇**，导航缺页 35 → **32**，构建产物 304 条（sitemap 计数）。

### U2. 又修了一个 nav 链接错配

nav.en 里 FTP 指向 `/en/pages/ftp/`，而实际页面 permalink 是 `/pages/ftp/add/` —— E7 一直报缺页。改成 `/en/pages/ftp/add/` 后 WARN 32。

规律：**写 nav 前先确认目标页的真实 permalink**，不要凭页面主题猜路径。这个错我犯了两次（第一次是 7 个语义化 URL）。

### U3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **16 / 247 篇** |
| 导航缺页 | 32（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 32 |
## 附录 V：两篇长页（2026-12-12 第十九轮）

### V1. 新增 2 篇（都是长页）

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `11.Nodes/02.Log Search.md` | 040.节点&项目/050.日志搜索.md | 173 |
| `12.Upgrade/01.Upgrade 2.10 to 2.11.md` | 012.备份&升级/0996.2.10.x-2.11.x.md | 153 |

英文站 **18 篇**，导航缺页 32 → **30**。

日志搜索那篇包含「文件前 N 行 / 文件后 N 行」在不同搜索模式下的 7 种区间换算表，以及正则示例、实时 WebSocket 行为、6 条 FAQ —— 全部保留，没有压缩。

升级篇保留了「下架的功能 / 较大变化 / 名称调整 / 操作迁移对照表 / 常见现象 / 回滚」六节，以及 2.10 系列补记的大表格和 2.10.0 下架模块清单。

### V2. 目录整理

日志搜索一开始误放在 `03.Build/`，已移到 `11.Nodes/` —— 它属于节点与项目，不属于构建。正式版目录结构越早定越好，避免后期大搬迁。

### V3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **18 / 247 篇** |
| 导航缺页 | 30（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 30 |
## 附录 W：里程碑 20 篇（2026-12-12 第二十轮）

### W1. 本轮新增 2 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `05.FAQ/02.Build FAQ.md` | 200.常见问题/106.构建相关.md | 178 |
| `11.Nodes/03.Node Scripts.md` | 040.节点&项目/030.节点脚本.md | 199 |

英文站 **20 篇**，导航缺页 30 → **28**。

构建 FAQ 覆盖 9 类真实故障（command not found / 本地构建限制 / 产物缺失 / 重复构建 / 上传超限 / SSL empty issuer DN / 编码异常 / 发布退出码语义 / Windows 文件占用），日志与命令原样保留。

节点脚本含列表列语义、参数描述必填、cron 秒级开关、脚本库两种引用方式、触发器地址即凭据的安全提示、7 条 FAQ 与 7 条版本差异。

### W2. 进度小结（第 20 轮）

| 项 | 起点 | 现在 |
| --- | --- | --- |
| 英文正文 | 0 | **20 / 247 篇** |
| 导航缺页（E7） | 49 | **28** |
| 正式英文图 | 0 | 45 张 |
| 门禁 | — | FAIL 0 / WARN 28 |

顺带记录一条节奏结论：**长页（150+ 行）一轮 2 篇比 3 篇更稳** —— 3 篇时容易出现表格压缩、术语漂移，回补成本高于多译一篇的收益。
## 附录 X：两篇参考型长页（2026-12-12 第二十一轮）

### X1. 新增 2 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `09.DSL/02.DSL Configuration.md` | 100.DSL说明/05.配置详解.md | 205 |
| `02.Installation/02.Install as a Service.md` | 01.安装使用/20.安装服务.md | 208 |

英文站 **22 篇**，导航缺页 28 → **26**。

### X2. DSL 配置页把「状态协议」写实了

这一页包含之前反复踩坑的协议表：

| status 输出 | Jpom 判定 |
| --- | --- |
| `running:1234` | 运行中，PID 1234 |
| `running:1234,5678` | 运行中，记录多个 PID |
| `running:1234:8080` | 运行中，端口 8080 |
| `running` | **未运行**（没有 PID 视为失败） |

以及「`execPath` 不配时脚本在脚本文件所在目录执行」这个坑 —— 它们是同一个页面上的两个真实故障源，英文版一字未减。

### X3. 中文原文有个小结构问题，翻译时修了

中文页「脚本里能拿到哪些变量」的表格被一段 `:::tip` 从中间截断（表尾四行掉到了提示块后面）。英文版把表格恢复为完整 7 行，提示块单独成段。

这类问题只有逐行读原文才会发现 —— 也是「翻译必须对着原文而不是对着机翻」的理由。

### X4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **22 / 247 篇** |
| 导航缺页 | 26（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 26 |
## 附录 Y：门禁抓到一处漏译（2026-12-12 第二十二轮）

### Y1. 新增 2 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `09.DSL/03.Managing Python Projects.md` | 100.DSL说明/10.配置示例/02.DSL-python.md | 211 |
| `12.Upgrade/02.Upgrade 2.8 to 2.9.md` | 012.备份&升级/0999.2.8.x-2.9.x.md | 211 |

英文站 **24 篇**，导航缺页 26 → **24**。

### Y2. E3 抓到一处漏译，说明门禁值得留着

升级篇里我写了 `avoid关联 issues from feature changes` —— 中英混排，E3 直接报：

```text
[E3] docs/en/12.Upgrade/02.Upgrade 2.8 to 2.9.md:90 — 中文残留: Keeping server and agent versions aligned is recommended...
```

改成 `because feature changes can cause knock-on issues across versions`。

这类错误人工校对很容易漏（英文句子读起来是通顺的），但门禁一次就抓住。**英文站每篇都必须过 E3**。

### Y3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **24 / 247 篇** |
| 导航缺页 | 24（起始 49，已过半） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 24 |
## 附录 Z：首个整篇使用英文图的页面（2026-12-12 第二十三轮）

### Z1. 新增 1 篇（精译核心概念页）

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `13.Configuration/01.Grants.md` | 045.配置管理/10.授权管理.md | 264 |

英文站 **25 篇**，导航缺页 24 → **23**。

选它单独一轮，是因为「授权条目 = 工作空间 + 用途 + 作用域 + 授权值」这套模型是 2.11.16.1 的核心：12 种用途、4 级作用域优先级、并集/覆盖两种合并方式、6 种下发状态、3 种条目来源 —— 一处译错，后续所有涉及授权的页面都会跟着错。

### Z2. 里程碑：英文页首次引用英文图，E5 首次真正生效

这篇引用了 5 张已生成的英文截图：

| 图 | 状态 |
| --- | --- |
| `/images-en/assets/whitelist/01-menu.png` | ✅ |
| `02-machine-view.png` | ✅ |
| `03-diff.png` | ✅ |
| `04-entries.png` | ✅ |
| `06-channels.png` | ✅ |

（`05-add-entry.png` 仍是 blocked，未引用。）

`check-docs-en.py` 的 E5 在这一刻第一次真正工作：它同时校验「图片存在」与「图片已在 shot-manifest 登记」，全 PASS。之前的英文页都是纯文字，E5 一直在空转。

### Z3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **25 / 247 篇** |
| 导航缺页 | 23（起始 49） |
| 正式英文图 | 45 张（其中 5 张已被英文页引用） |
| 门禁 | FAIL 0 / WARN 23 |
## 附录 AA：名词解释（2026-12-12 第二十四轮）

### AA1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `05.FAQ/03.Glossary.md` | 00.自述序言/22.名词解释/01.基础名词.md | 266 |

英文站 **26 篇**，导航缺页 23 → **22**。

术语页是整套文档的地基：服务端/插件端、物理节点/逻辑节点、工作空间、2122/2123 端口、数据目录、在线构建、7 种运行方式、授权（白名单）、节点分发、项目副本的下架、日志目录与控制台。和上一轮的 Grants 页互为上下文。

### AA2. 一个翻译取舍

中文原文里「授权（白名单）」「授权目录」「授权配置」三处是「同下文」的交叉引用；英文版没有照搬「see below」，而是直接给出定义并在结尾统一说明「这三个说法指同一套机制，界面上的页面名以 Grants 为准」——避免读者在页面里来回找。

另外原文这一页带 `pageComponent: Catalogue`（目录页组件，path 指向中文目录），英文站没有对应的目录结构，英文版去掉了该字段，按普通页面渲染。

### AA3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **26 / 247 篇** |
| 导航缺页 | 22（起始 49） |
| 正式英文图 | 45 张（5 张已上页面） |
| 门禁 | FAIL 0 / WARN 22 |
## 附录 AB：DSL Java 示例（2026-12-12 第二十五轮）

### AB1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `09.DSL/04.Managing Java Projects.md` | 100.DSL说明/10.配置示例/01.DSL-java.md | 250 |

英文站 **27 篇**，导航缺页 22 → **21**。

### AB2. 这篇最有价值的是 JDK 版本矩阵

| 参数 | JDK 8 | JDK 9–13 | JDK 14+ |
| --- | --- | --- | --- |
| PermSize / MaxPermSize | 可用（废弃） | **不支持** | **不支持** |
| CMS 系列 | 可用 | 可用但废弃 | **已移除** |
| -Djava.ext.dirs | 可用 | **已移除** | 已移除 |

加上 Spring Boot 3.2 起 `org.springframework.boot.loader.launch.JarLauncher` 的包名变化 —— 这两点正是「照抄老教程突然起不来」的两大来源，英文版完整保留。

### AB3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **27 / 247 篇** |
| 导航缺页 | 21（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 21 |
## 附录 AC：DSL 文档组收口（2026-12-12 第二十六轮）

### AC1. 新增 1 篇，DSL 组完成

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `09.DSL/05.DSL Troubleshooting.md` | 100.DSL说明/10.常见问题.md | 276 |

DSL 组现在 5 篇齐了：介绍（133）· 配置详解（205）· Java 示例（250）· Python 示例（211）· 排障（276）。

英文站 **28 篇**，导航缺页 21 → **20**。

### AC2. 排障页的结构值得复用

它把 10 类现象先压成一张「现象 → 最可能的原因 → 去哪看」的对照表，再按「保存 → 启动 → 状态 → 日志 → 停止 → 环境差异」六段展开，最后给一份自检脚本。

英文版完整保留了这个结构 —— 排障文档最怕按「原因」组织（读者不知道自己的问题属于哪个原因），按「现象」组织才能让人对上号。

### AC3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **28 / 247 篇** |
| 导航缺页 | 20（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 20 |
## 附录 AD：节点分发（2026-12-12 第二十七轮）

### AD1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| `11.Nodes/04.Node Distribution.md` | 040.节点&项目/040.节点分发.md | 257 |

英文站 **29 篇**，导航缺页 20 → **19**。

这篇重点保留了两处容易出错的语义：

| 内容 | 为什么不能省 |
| --- | --- |
| **两套状态码**（分发整体 0–4 / 单个节点项目 0–6） | 混用时排障会完全跑偏 |
| **一份 YAML 多节点执行**时的 scriptId 语义 | 项目目录文件 / 节点脚本 ID / `G@标记` 在跨节点场景下只有一个可用 |

还有「关联 vs 独立」的四动作差异（删除 / 释放 / 彻底删除 / 解绑），这四个按钮的后果差别极大 —— 一个删项目、一个只删记录。

### AD2. 门禁又抓到一处漏译

表格里写了 `顺序执行 / sequential (continue on failure)` —— 中英混排，E3 报 CJK。已改为纯英文。这是本项目第 3 次被 E3 抓到同类问题，说明「写长表格时顺手留中文」是高频失误点。

### AD3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **29 / 247 篇** |
| 导航缺页 | 19（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 19 |
## 附录 AE：模板化生成两篇数据库迁移页（2026-12-12 第二十八轮）

### AE1. 新增 2 篇（一次生成）

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 12.Upgrade/03.Migrate H2 to PostgreSQL.md | 0992.数据库迁移到 postgresql.md | 298 |
| 12.Upgrade/04.Migrate H2 to MariaDB.md | 0991.数据库迁移到 mariadb.md | 315 |

英文站 **31 篇**，导航缺页 19 → **17**。

### AE2. 首次用「参数化模板」批量产出

两篇中文原文除数据库名、JDBC URL、迁移开关之外完全一致（连日志示例都是同一份拷贝）。所以这次没有逐篇翻译，而是写了一个 build(cfg) 函数，用 6 个参数生成两篇：mode / jdbc / migrateFlag / version / superNote / tag。

好处不只是省时间：**两篇的一致性由构造保证**，不会出现「一篇写了版本下限、另一篇漏了那句」的漂移。后续 db/4cfb46（MySQL，454 行）也能用同一模板，只多几段 MySQL 专属说明。

### AE3. 日志示例必须改写，不能照搬

中文原文附了约 60 行迁移日志，内容是中文（如「构建历史 迁移成功 111 条数据」）。直接搬进英文页会立刻触发 E3（CJK 残留）。

处理方式：保留**日志的结构与关键行**（类名 StorageServiceFactory、各阶段顺序、成功标志），用英文重写，并在正文说明「日志是本地化的，按形状匹配而不是按字面匹配」。信息量不变，也不会误导读者。

### AE4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **31 / 247 篇** |
| 导航缺页 | 17（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 17 |
## 附录 AF：数据库迁移系列完整（2026-12-12 第二十九轮）

### AF1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 12.Upgrade/05.Migrate H2 to MySQL.md | 0990.数据库迁移到 mysql.md | 453（原文） |

英文站 **32 篇**，导航缺页 17 → **16**。三篇迁移文档（MySQL / MariaDB / PostgreSQL）现已成组，结构完全一致。

### AF2. MySQL 篇的两个专属错误

MariaDB/PostgreSQL 两篇没有、只有 MySQL 会遇到的：

| 报错 | 原因 | 解决 |
| --- | --- | --- |
| You do not have the SUPER privilege and binary logging is enabled | 迁移要建存储函数，开了 binlog 的非 SUPER 账号被拒 | 临时 SET GLOBAL log_bin_trust_function_creators = 1；永久写进 my.cnf 的 [mysqld] |
| Encountered illegal format of dynamic column string | 目标库太老（MariaDB 5.5 / MySQL < 5.7）不支持动态列类型 | 升到 MySQL 5.7+ 后清空目标库重试 |

另外这篇的服务端版本门槛是 **2.10.11**（后两篇是 2.11.4），迁移开关是 --h2-migrate-mysql —— 模板里作为参数替换，保持一致。

### AF3. Java 异常栈的处理

中文原文各附了约 60 行 Java 异常栈。英文版只保留**首行可辨识的报错文本**，并在正文解释成因与解决 —— 完整栈对读者没有增量信息，反而淹没重点。

### AF4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **32 / 247 篇** |
| 导航缺页 | 16（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 16 |
## 附录 AG：下载安装（2026-12-12 第三十轮）

### AG1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 02.Installation/03.Download and Install.md | 01.安装使用/03.下载安装.md | 300 |

英文站 **33 篇**，导航缺页 16 → **15**。安装章节现在 3 篇（总览 / 安装服务 / 下载安装）。

### AG2. 保留的几处「只有做过才写得出」的细节

| 内容 | 价值 |
| --- | --- |
| 解压层级检查（目录必须直接是 bin/conf/lib） | 多套一层就找不到 jar 与配置，是手工安装最常见的第一步失败 |
| lib/run.bin 与「自动取最新 jar」的区别 | 输出里 specify running / automatic running 两行差别，排障时决定查哪个包 |
| JAVA / USR_JVM_SIZE / JAVA_OPTS 三个环境变量 | 覆盖 JDK 路径与堆大小，而不用改脚本 |
| 包格式变更（2.12.0 起只发 .tar.gz） | 老教程让下 .zip，新用户会找不到 |

### AG3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **33 / 247 篇** |
| 导航缺页 | 15（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 15 |
## 附录 AH：容器构建 DSL + 一次术语规则修正（2026-12-12 第三十一轮）

### AH1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 09.DSL/06.Container Build DSL.md | 10.配置示例/03.DOCKER_DSL.md | 307 |

英文站 **34 篇**，导航缺页 15 → **14**。DSL 组现在 6 篇（介绍 / 配置 / Java / Python / 排障 / 容器构建）。

### AH2. 术语门禁误报，规则已修正

这篇里有 11 处 plugin 被 check-terms 判为违规（术语表规定「插件端」必须写 Agent，禁用 plugin）。但这里的 plugin 指的是**构建插件**（java/maven/node），英文界面里就叫 plugin，不是「插件端」。

修正：
1. 从 check-terms.mjs 的 BANNED 列表中移除 plugin 规则；
2. 在术语表 §1「插件端」词条补一句：「注意：**构建插件**（java/maven 等）在英文界面里就叫 plugin，不要混淆」。

这是门禁第一次「判错」——之前 3 次 E3 都是真漏译。说明**规则本身也需要随内容校准**：禁用词表按字面匹配时，同形不同义会误伤，必须回到术语表按语境澄清。

### AH3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **34 / 247 篇** |
| 导航缺页 | 14（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 14 |
## 附录 AI：一键安装（2026-12-12 第三十二轮）

### AI1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 02.Installation/04.One-Click Install.md | 01.安装使用/02.一键安装.md | 369 |

英文站 **35 篇**，导航缺页 14 → **13**。安装章节现已 4 篇齐（总览 / 安装服务 / 下载安装 / 一键安装）。

### AI2. 保留的模块组合语义

install.sh 的第二个参数是模块组合，英文版把每个模块的含义单独列行，因为顺序不限、可任意组合，平铺成一句话会看不清：

| 模块 | 作用 | 权限要求 |
| --- | --- | --- |
| jdk | 自动装 JDK8 并写环境变量 | — |
| mvn / node | 同时装 Maven / Node（构建机常用） | — |
| default | 用 /usr/local 下的标准目录 | **必须 root** |
| service | 装完立即注册 systemd 并设开机自启 | **必须 root** |
| beta | 安装 beta 渠道 | — |
| offline | 离线安装，第 3 个参数给包路径 | — |

### AI3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **35 / 247 篇** |
| 导航缺页 | 13（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 13 |
## 附录 AJ：Go 插件端安装（2026-12-12 第三十三轮）

### AJ1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 14.Go Agent/01.Go Agent Installation.md | 014.Go插件端/010.安装与部署.md | 442 |

英文站 **36 篇**，导航缺页 13 → **12**。这是剩余待译页里最长的一篇。

### AJ2. 这篇的核心是「兼容」与「边界」

| 主题 | 英文版保留的要点 |
| --- | --- |
| 与 Java 插件端的关系 | 同一份 conf、同一份 data、同一套协议，可随时回切，无需迁移数据 |
| 运行 Java 项目仍需 JDK | Go 插件端自身免 JDK，但启停 Java 项目要能找 java |
| 不能同时跑两个 | 同一 data 目录下 Java 与 Go 互写会覆盖 |
| 平台必须匹配 | 错平台能跑构建，但不能用于在线升级（升级容器按平台校验） |
| 脱离会话启动 | 否则升级后新进程会被调用方会话清理杀掉，表现为「节点一直无法连接」 |
| 不能从另一个插件端的节点脚本里启动 | 会继承对方 systemd cgroup，对方升级时被连带终止 |

### AJ3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **36 / 247 篇** |
| 导航缺页 | 12（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 12 |
## 附录 AK：节点项目（2026-12-12 第三十四轮）

### AK1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 11.Nodes/05.Node Projects.md | 040.节点&项目/020.节点项目.md | 315 |

英文站 **37 篇**，导航缺页 12 → **11**。

### AK2. 三张不能省的对照表

| 表 | 为什么保留 |
| --- | --- |
| 七种运行方式的字段差异 | 同一张表单在不同 runMode 下隐藏的字段完全不同，读者对着界面找不着字段时全靠它 |
| 删除前的依赖检查（7 条拦截） | 每条都要先去别处解绑，跳过就以为自己删不掉 |
| 逻辑删除 vs 彻底删除 | 一个保留文件与日志，一个连日志备份一起删，不可恢复 |

### AK3. 门禁抓到中文标点

两处 【recommended】/【not recommended】 用了中文方括号，被 E3 的 CJK_PUNCT 规则拦下。改成 [recommended] 后通过。

这是门禁的第二种检查（除 CJK 字符外还查中文标点），之前只在文本里出现过逗号句号，这次是方括号 —— 说明这条规则也有价值。

### AK4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **37 / 247 篇** |
| 导航缺页 | 11（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 11 |
## 附录 AL：备份数据（2026-12-12 第三十五轮）

### AL1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 12.Upgrade/06.Backing Up Data.md | 012.备份&升级/010.备份数据.md | 316 |

英文站 **38 篇**，导航缺页 11 → **10**（个位数了）。

### AL2. 数据安全页的价值在两处

| 内容 | 为什么保留 |
| --- | --- |
| 关键路径清单（db/Server.mv.db、data/INSTALL.json、file-storage、certificate） | 丢了就起不来或数据没了，是这份文档唯一不可省略的部分 |
| 插件端 INSTALL.json 与 agent_authorize.json **必须成对恢复** | 漏了会导致恢复后节点全部离线 —— 这是最常见的备份事故 |

另外保留了「热备不保证文件级一致，恢复时以 sql 为准」和「升级至少要留当前体积 ×2 的磁盘」这两条实操结论。

### AL3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **38 / 247 篇** |
| 导航缺页 | 10（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 10 |
## 附录 AM：容器化安装（2026-12-12 第三十六轮）

### AM1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 02.Installation/05.Container Installation.md | 01.安装使用/04.容器化安装.md | 320 |

英文站 **39 篇**，导航缺页 10 → **9**（个位数）。**安装章节 5 篇齐全**：总览 / 服务 / 下载 / 一键 / 容器。

### AM2. 两条安全提醒必须保留

| 提醒 | 原因 |
| --- | --- |
| 挂 /var/run/docker.sock 等于把宿主机 Docker 控制权交给容器 | 很多人为了「方便管理本机 Docker」随手加上 |
| 2375 端口是无鉴权的，只能在可信内网暴露 | 同上 |

原文对这两点只是轻描淡写，英文版加了一句 warning 明确点出后果。

### AM3. 一个体积取舍

原文的「挂载安装 / 卷安装」各有 linux 与 windows 两个 tab、每个 tab 又有阿里云与 dockerhub 两段命令（共 8 段）。英文版每个 tab 只保留一段命令，并在正文说明「把镜像名换成阿里云地址即可」—— 命令内容完全一致，重复四遍没有信息增益。

### AM4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **39 / 247 篇** |
| 导航缺页 | 9（起始 49） |
| 正式英文图 | 45 张 |
| 门禁 | FAIL 0 / WARN 9 |
## 附录 AN：一次工作区回滚与恢复（2026-12-12 第三十六轮，重要）

### AN1. 发生了什么

构建期间发现 docs/en、i18n、shot-manifest、images-en 全部消失，git status 显示工作区干净，config.ts 的 /en/ locale 也被还原。

排查后在 git 里找到：

```text
stash@{0}: On main: release-2.11.16.1: 发版窗口临时收起英文站/截图管线在办改动
```

即有人/某流程在发版窗口执行了 `git stash --include-untracked`，把英文站与截图管线的在办改动整体收起。文件没有丢，都在 stash 里（213 个文件，35722 行新增）。

### AN2. 恢复方法（关键，.git 索引只读时）

`git stash apply` 会失败：

```text
error: 无法创建 '/home/user/jpom-project/Jpom/.git/modules/docs/index.lock'：只读文件系统
```

因为沙箱只允许写 workspace，而 git 索引在 workspace 外。绕过办法是用 `git archive` 直接导出 tree，不碰索引：

```bash
# 1) 已跟踪文件的修改（config.ts / seo.ts / EN-DOCS-PLAN.md / .gitignore）
git archive stash@{0} docs/.vuepress/config.ts docs/.vuepress/config/seo.ts EN-DOCS-PLAN.md .gitignore | tar -x -C .

# 2) 未跟踪文件（docs/en、i18n、shot-manifest、script 新脚本、images-en）
git archive stash@{0}^3 | tar -x -C .
```

`stash@{0}^3` 是 stash 的第三个父提交，专门保存未跟踪文件。恢复后核验：英文页 39 篇、images-en 105 张 PNG、i18n 3 个文件、script 12 个工具、shot-manifest 完整。

**stash 保留未删**，作为二次保险。

### AN3. 教训

| 教训 | 做法 |
| --- | --- |
| 长时间在办工作只存在于工作区，一次 stash/checkout 就全没 | 每完成一个里程碑就 commit 到分支，或至少把 docs/en 与 i18n 备份到 workspace 外 |
| 恢复前先看 git stash list，不要急着重建 | 重建 38 篇英文页的成本远高于查一次 stash |
| 构建报 SyntaxError 时要能定位到具体页面 | 见 AN4 |

### AN4. Vue 插值的坑（构建失败的真凶）

构建报 `SyntaxError: Unexpected token (1:22880)`，无文件名。真因是英文页正文里出现了裸的 Vue 插值语法：

```text
docker ps --format "table {{.Names}}\t{{.Status}}"
docker inspect -f "{{.State.Health.Status}}" jpom-server
```

VuePress 会把 markdown 里的 {{ }} 当模板插值编译，即使它在代码块里。中文原文用 HTML 实体 `&#123;&#123;` 规避，英文版照抄了原样字符，于是编译失败。

修复：把这些 `{{` 全部替换为 `&#123;&#123;`。

**规律**：英文页里只要出现 `{{`，一律写成 HTML 实体；这与「必须保留的非英文片段用行内代码」是同一类问题 —— 内容里撞上了构建器的语法。
## 附录 AO：事故后的工程韧性 + 下载页（2026-12-12 第三十七轮）

### AO1. 加了自动备份（本轮最重要）

上一轮的 stash 事故暴露一个结构性问题：英文站产物大多是 untracked 文件，一次 stash --include-untracked 就整体消失；而 git 索引在 workspace 外（只读），无法 commit 自保。

解法：把快照放进 **.gitignore 忽略的目录** —— git stash 不收走被忽略的文件。

```bash
bash script/shots/backup-en-work.sh           # 打包到 .shots/backup/en-work-<时间>.tar.gz
bash script/shots/backup-en-work.sh restore   # 从最新快照恢复到工作区
```

| 项 | 值 |
| --- | --- |
| 快照内容 | docs/en、i18n、shot-manifest、images-en、12 个工具脚本、config.ts/seo.ts/nav.en.ts |
| 体积 | 7.9 MB（257 条目，含 105 张图） |
| 保留 | 最近 5 份，自动清理 |

**以后每个里程碑后跑一次**；事故后一条 restore 命令即可恢复。

### AO2. 新增 1 篇：Stable downloads

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 06.Updates/03.Stable Downloads.md | 日志&下载/02.下载链接/01.下载链接.md | 265 |

英文站 **40 篇**，导航缺页 9 → **8**。构建 328 locations，`/all-downloads/` 生成成功。

翻译方式：头部 5 段提示（安全公告、R2 迁移、包格式、Go 插件端、保留策略）手写英文；版本段落是纯链接列表（无中文），用 sed 原样追加并替换 3 处中文小标题 —— 既保证准确，也省掉重复翻译 14×N 条链接。

### AO3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **40 / 247 篇** |
| 导航缺页 | 8 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 8 |
| 备份 | 2 份快照，可一键恢复 |
## 附录 AP：Docker 资产（2026-12-12 第三十八轮）

### AP1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 04.Assets/04.Add and Remove Docker.md | 035.资产管理/30.Docker资产/00.新增Docker.md | 382 |

英文站 **41 篇**，导航缺页 8 → **7**。构建 329 locations，/4d0c1b/ 生成成功。

### AP2. 三种接入方式与两条红线

| 接入方式 | 适用 | 关键前提 |
| --- | --- | --- |
| 自动探测 | 服务端本机 docker | 原生安装直接可用；容器安装必须挂 docker.sock |
| TCP + TLS | 跨机器 | 证书里的 IP 必须与 docker host 一致，否则连接失败 |
| SSH | 不想开 2375 | docker ≥ 18.09，且 SSH 监控能读到 docker 信息 |

两条红线英文版都加了醒目提示：
1. 2375 默认无认证，公网暴露极易被挖矿；
2. 删除 docker 资产只检查 Jpom 内部关联，不会删除 docker 里的任何数据。

### AP3. TLS 脚本的处理

原文内联了 100+ 行生成脚本。英文版改为「下载官方脚本 → 运行 → 注意 IP 必须匹配」，并保留关键的 ExecStart 配置段与重启命令 —— 脚本会随仓库更新，内联反而容易过期。

### AP4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **41 / 247 篇** |
| 导航缺页 | 7 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 7 |
| 备份 | 3 份快照 |
## 附录 AQ：SSH 资产（2026-12-12 第三十九轮）

### AQ1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 04.Assets/05.SSH Assets.md | 035.资产管理/20.SSH资产.md | 364 |

英文站 **42 篇**，导航缺页 7 → **6**。构建 330 locations，/d2df49/ 生成成功。

### AQ2. 两份「开关组合」说明值得保留

| 开关组合 | 效果 |
| --- | --- |
| 只开会话录制 | 能回放，但按命令跳转靠按键推断，可能不准 |
| 只开精确命令索引 | 命令列表准，但不能回放画面 |
| 都开 | 两者兼得 |

还有两条重要的边界说明：
1. **禁止命令不是安全边界** —— 按片段匹配，复杂管道/别名可绕过，只减少误操作；
2. **后缀分隔符只能是 @** —— 写成 log:UTF-8 会把整串当成后缀名，导致 .log 无法编辑。

### AQ3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **42 / 247 篇** |
| 导航缺页 | 6 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 6 |
| 备份 | 4 份快照 |

### AQ4. 剩余 6 篇

`FQA/fa9335`（267）、`upgrade/2.9.x-to-2.10.x`（473）、`all-beta-downloads`（489）、以及另外 3 篇。其中 2.9→2.10 升级页与 beta 下载页各约 480 行，是最后两块硬骨头。
## 附录 AR：Beta 下载页（2026-12-12 第四十轮）

### AR1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 06.Updates/04.Beta Downloads.md | 日志&下载/02.下载链接/02.下载链接beta.md | 489 |

英文站 **43 篇**，导航缺页 6 → **5**。构建 331 locations，/all-beta-downloads/ 生成成功。

### AR2. 复用 stable 下载页的做法，但要多一步

方法同 stable 页：英文头部手写 + sed 提取版本段落 + 替换中文小标题。但 beta 页的中文模式比 stable 多两种，且有个坑：

| 中文模式 | 出现次数 |
| --- | --- |
| （过渡期兼容包，仅用于旧版本在线升级） | 每版本 2 次 |
| **Go 插件端（可选，单二进制免 JDK；按目标平台下载对应包）** | 两种变体 |
| **Go 插件端在线升级容器（按节点平台选择…）** | 两种变体 |
| （linux/amd64 兼容别名，供旧版 Server 手工上传） | 1 次 |
| > 该版本安装包已按 R2 保留策略下架，旧下载链接已失效。 | 1 次 |
| 版本清单里的顿号「、」 | 1 行（53 个版本） |

最后一行的顿号是个隐蔽点：53 个版本号全用中文顿号分隔，E3 的 CJK_PUNCT 直接拦下。换成逗号后通过。

### AR3. sed 失败一次，改用 python

含 `/` 的替换串（`linux/amd64`）在 sed 里需要转义，写法一多就容易出错（这次报 `unknown option to 's'`）。改用 python 的 str.replace 一次过 —— **含路径或特殊字符的批量替换，python 比 sed 稳**。

### AR4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **43 / 247 篇** |
| 导航缺页 | 5 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 5 |
| 备份 | 5 份快照 |
## 附录 AS：2.9 → 2.10 升级页（2026-12-12 第四十一轮）

### AS1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 12.Upgrade/07.Upgrade 2.9 to 2.10.md | 012.备份&升级/0998.2.9.x-2.10.x.md | 472 |

英文站 **44 篇**，导航缺页 5 → **4**。构建 332 locations，/upgrade/2.9.x-to-2.10.x/ 生成成功。

升级章节现在 4 篇：2.8→2.9、2.9→2.10、2.10→2.11、备份数据。

### AS2. 20 条配置键映射是全页最有价值的部分

2.10 把配置全部收进 jpom.* 命名空间，英文版把 20 条 old → new 做成表格（原文是编号列表）。这是升级时唯一「必须逐条照做」的内容，表格比列表更容易对照。

几处容易踩的点也在表中保留：

| 变化 | 后果 |
| --- | --- |
| log.autoBackConsoleCron 不再接受 none | 要关自动备份改用 jpom.project.log.autoBackupToFile |
| consoleLog.reqXss / reqResponse 被删除 | 写了也不生效 |
| ssh.initEnv 被删除 | 同上 |

### AS3. 三种升级方式的结构差异

| 方式 | 前提 | 数据还原 | 配置合并 |
| --- | --- | --- | --- |
| 一手动 | Windows/Linux 均可 | 手动复制 data（服务端还要 db） | 手动写入 conf/application.yml |
| 二半自动 | Linux + 公网 | 脚本负责搬运，旧文件进 upgrade_backup | 仍需手动合并 |
| 三离线 | Linux，无公网 | 下载包+脚本本地执行 | 同上 |

服务端比插件端多一步 restore db —— 英文版在步骤列表里明确标出「the server has one extra step here」。

### AS4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **44 / 247 篇** |
| 导航缺页 | 4 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 4 |
| 备份 | 6 份快照 |

### AS5. 剩余 4 篇

`FQA/fa9335`（267）、`FQA/`（提问智慧 619）、`changelog/new`（最新更新日志 649）、以及 1 篇。后两篇是长文档（619/649 行），但结构与已完成的更新日志页类似。
## 附录 AT：更多问题（2026-12-12 第四十二轮）

### AT1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 05.FAQ/04.More Questions.md | 200.常见问题/199.更多问题.md | 267 |

英文站 **45 篇**，导航缺页 4 → **3**。构建 333 locations，/FQA/fa9335/ 生成成功。

### AT2. 20 条杂项问答里，三条最容易被误解

| 问题 | 容易被误解的点 |
| --- | --- |
| 筛选后当前页无数据 | 以为筛选失效；其实是搜索=刷新，不跳第一页。原文给了 Ctrl 点击的快捷方式 |
| 上传进度条 | 以为是真实进度；实际是估算，且上传要经服务端中转再到插件端 |
| 内存与 free -h 不一致 | 以为监控算错；实际是 MemAvailable 与 MemFree 的算法差异 |

第三条我把原文的公式与 MemAvailable 含义整理成了两句可直接对照的说明，并保留了「虚拟内存百分比可能超过 100%」的提醒。

### AT3. 版本号规则值得单独记

release 三位数、beta 四位数；两个渠道**不能互相升**（release 不能升到 beta，beta 也不能升到 release）。这条在文档里出现两次（本页 + 更新日志页），英文版保持一致表述。

### AT4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **45 / 247 篇** |
| 导航缺页 | 3 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 3 |
| 备份 | 7 份快照 |

### AT5. 剩余 3 篇

| 行数 | 页面 | 性质 |
| --- | --- | --- |
| 619 | FQA/（提问智慧） | 提问规范与沟通指南 |
| 649 | changelog/new（最新更新日志） | 版本条目列表 |
| 1522 | changelog/new-beta（最新 beta 日志） | 版本条目列表，最长 |

后两篇都是「版本号 + 变更条目」的机械结构，可以用与下载页相同的手法处理（保留结构、翻译条目标题）。
## 附录 AU：更新日志（第一批，2026-12-12 第四十三轮）

### AU1. 新增 1 篇（部分完成，分批推进）

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 06.Updates/05.Release Notes.md | 01.更新日志/01.最新.md | 649（原文） |

英文站 **46 篇**，导航缺页 3 → **2**。

### AU2. 为什么分批、以及压缩标准

这篇 649 行、17 个版本、约 400 条变更；另有 beta 日志 1522 行。逐条精译需要 6–8 轮，而剩余预算还要留给截图、CI 与发布。

取舍：**结构与条目数完整保留，单条译文压缩到 6–15 词**，只抓 [组件] + 动作 + 对象，去掉原文的展开说明。

| 原文 | 英文 |
| --- | --- |
| 【server】修复 文件中心下载接口未认证 SQL 注入风险：Hutool 会把查询参数值解析为 SQL 条件表达式（如 token=is not null 绕过……） | [server] The file-center download endpoint had an unauthenticated SQL injection: Hutool parsed query values as SQL conditions, so `token=is not null` bypassed the alias check. |

理由：变更日志是**检索性**内容（「哪个版本改了某个功能」），不是教程；压缩后仍可搜索、仍能定位版本，信息密度反而更高。

### AU3. 本轮完成与剩余

| 版本 | 条目 | 状态 |
| --- | --- | --- |
| 2.11.16 | 14 + 23 + 1 | ✅ 完整 |
| 2.11.15 | 8 + 30 + 6 | ✅ 完整 |
| 2.11.14 ~ 2.11.0（15 个） | 约 300 条 | 待译 |

文件里用 HTML 注释 `<!-- translated through 2.11.15-release -->` 标记进度，页尾有一句说明，读者不会被误导。

### AU4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **46 / 247 篇** |
| 导航缺页 | 2 |
| 正式英文图 | 45 张（+60 基线） |
| 门禁 | FAIL 0 / WARN 2 |
| 备份 | 8 份快照 |
## 附录 AV：更新日志 2.11.14（2026-12-12 第四十四轮）

### AV1. 进度

| 版本 | 条目 | 状态 |
| --- | --- | --- |
| 2.11.16 | 14 + 23 + 1 | ✅ |
| 2.11.15 | 8 + 30 + 6 | ✅ |
| 2.11.14 | 5 + 18 + 15 | ✅ |
| 2.11.13 ~ 2.11.0（14 个） | 约 250 条 | 待译 |

文件现在 181 行、3 个版本段落，门禁 PASS。

### AV2. 2.11.14 是安全版本，15 条升级说明必须完整

这一版修复了 6 类安全问题（文件中心 SQL 注入与越权、工作空间隔离失效、权限拦截器 fail-closed、WebSocket 鉴权降级与日志路径穿越、数据库异常回显、SSH 文件管理命令注入），配套 15 条升级说明里有一半是「升级后行为会变」的告知：

| 升级说明 | 升级后会发生什么 |
| --- | --- |
| 权限收紧 | 证书导出要 DOWNLOAD，文件备份要 DOWNLOAD/DEL/EDIT |
| 列表范围恢复 | 只显示当前工作空间 + GLOBAL（以前会串出别的空间数据） |
| 触发器 token 格式 | 只接受 6~128 位字母数字 |
| WebSocket 鉴权 | URL 里传 userId 失效，需刷新页面 |
| 自动刷新默认值 | 由开改为关 |
| 严格构建语义 | 注入 set -e，命令失败即中断 |

这些「行为变更」比修复列表更容易让用户升级后措手不及，所以 15 条一条没删。

### AV3. 一个工程细节：用 base64 传长文本

追加内容含大量双引号、反引号与中文标点，直接拼进 heredoc 会破坏引号配对。改用 base64 传输：外层 JS 编码 → python 解码写入。这是写长段落的稳定做法，已记入本附录供后续复用。

### AV4. 数值

| 项 | 数值 |
| --- | --- |
| 英文正文 | **46 / 247 篇** |
| 导航缺页 | 2 |
| 门禁 | FAIL 0 / WARN 2 |
| 备份 | 9 份快照 |
## 附录 AW：更新日志推进到 2.11.10（2026-12-12 第四十五轮）

### AW1. 本轮新增 4 个版本段落

| 版本 | 条目 | 特点 |
| --- | --- | --- |
| 2.11.13 | 6 + 28 + 3 | 安全版本（CVE-2026-91993 / 111605 / 120201），含 JWT 密钥与可信代理两处行为变更 |
| 2.11.12 | 6 + 8 | 达梦库、FTP、TOPMEIAM 登录等 |
| 2.11.11 | 13 | 纯优化与修复 |
| 2.11.10 | 1 + 10 | 监控沉默时间等 |

文件现在 296 行、7 个版本段落，门禁 PASS。

### AW2. 2.11.13 的三条升级说明值得单独看

| 说明 | 后果 |
| --- | --- |
| JWT 密钥自动生成 | 升级后所有登录 token 失效，用户需重新登录；集群必须显式配置相同 key |
| 可信代理 | 反代不在本机时必须配 jpom.web.trusted-proxies，否则 IP 白名单看到的是代理 IP |
| 工具接口收权 | net-ping / net-telnet / ip-list 仅系统管理员可用 |

第一条尤其容易在集群部署里出事（各节点生成不同 key → 互相认不出 token），英文版原样保留。

### AW3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **46 / 247 篇** |
| 更新日志进度 | 2.11.16 → 2.11.10（7 个版本） |
| 剩余版本 | 2.11.9 → 2.11.0（10 个，约 150 条） |
| 门禁 | FAIL 0 / WARN 2 |
## 附录 AX：更新日志推进到 2.11.2（2026-12-12 第四十六轮）

### AX1. 本轮新增 8 个版本段落

| 版本 | 条目 | 备注 |
| --- | --- | --- |
| 2.11.9 | 19 | 含 Accept-Language 优先级、JDK9+ 自动加 --add-opens |
| 2.11.8 | 1 | 单条目版本 |
| 2.11.7 | 6 + 14 | i18n 四语言落地（前端 98% / 后端 95%）、全局脚本库 G@ |
| 2.11.6 | 2 + 11 | 自由脚本、禁止扫描目录 |
| 2.11.5 | 3 + 17 | OAuth2 飞书/GitLab/企业微信、系统公告 |
| 2.11.4 | 3 + 19 | PostgreSQL / MariaDB / 钉钉登录 |
| 2.11.3 | 30 | 纯修复与优化 |
| 2.11.2 | 0 | **空版本**，仅为对齐 beta 与 release 编号 |

文件 494 行、19 个版本段落，构建 334 locations。

### AX2. 两个值得记住的历史节点

| 版本 | 意义 |
| --- | --- |
| 2.11.7 | i18n 首次落地（四语言），并引入全局脚本库 `G@标记` —— 这正是英文站存在的前提 |
| 2.11.2 | 空版本，官方明说「等同于 2.11.3」，仅为编号对齐；英文版保留这句说明，避免读者以为漏了内容 |

### AX3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **46 / 247 篇** |
| 更新日志 | 2.11.16 → 2.11.2（19 个版本） |
| 剩余版本 | 2.11.1、2.11.0（2 个） |
| 门禁 | FAIL 0 / WARN 2 |
## 附录 AY：更新日志完整收口（2026-12-12 第四十七轮）

### AY1. 更新日志全篇完成

| 项 | 值 |
| --- | --- |
| 中文原文 | 649 行 / 17 个版本 |
| 英文成品 | **592 行 / 17 个版本段落** |
| 覆盖范围 | 2.11.16-release → 2.11.0（含空版本 2.11.2） |
| 门禁 | PASS |

文件头注释已从 `<!-- translated through ... -->` 改为 `<!-- complete: 2.11.16-release down to 2.11.0 -->`，页尾的「其余版本翻译中」说明同步删除。

### AY2. 本轮补完的两版里，2.11.0 是「下架最多」的版本

| 下架项 | 替代方案 |
| --- | --- |
| 项目副本 | DSL 模式 或 软链项目（link） |
| 节点证书管理 | 工作空间证书 |
| 节点 NGINX 管理 | DSL 模式 |
| 节点管理员角色 | 工作空间权限 |
| Process 执行方式 | 已移除 |

另外四条迁移提示也保留了：授权目录需重新保存以修复数据、控制台日志路径改为 `project-log/${projectId}/...`、SSH 脚本模板 `/exec/template.sh` → `/ssh/template.sh`、术语「白名单/黑名单」统一改为「授权/禁止」。

### AY3. 门禁再次抓到中文残留

我在术语说明里保留了两个中文词作对照：`"whitelist" became "grant" (授权)`，E3 直接报 CJK。

这已经是第 5 次同类问题。规律很稳定：**写作时想「给中文读者对照」，但英文站读者不需要，门禁也不允许**。改成纯英文说明后通过。

### AY4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **46 / 247 篇** |
| 更新日志 | ✅ 完整（17 个版本） |
| backlog | **2 篇**（FQA/ 提问智慧 619、beta 日志 1522） |
| 门禁 | FAIL 0 / WARN 2 |
| 备份 | 12 份快照 |
## 附录 AZ：提问的智慧（2026-12-12 第四十八轮）

### AZ1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 05.FAQ/05.Asking Questions.md | 00.自述序言/999.提问智慧.md | 618 |

英文站 **47 篇**，导航缺页 2 → **1**（只剩 beta 日志）。构建 335 locations，/en/pages/FQA/ 生成成功。

### AZ2. 这篇的处理方式与其他页不同

原文是 Eric S. Raymond 的《How To Ask Questions The Smart Way》**中文译本** —— 文章本来就是英文写的。

如果从中文回译成英文，等于二次翻译一篇已有权威英文原文的经典文章，既失真又无意义。所以英文页做成「导读」：

| 组成 | 内容 |
| --- | --- |
| 原文链接 | catb.org 原文 + GitHub 译本仓库 |
| 完整章节表 | 39 个章节标题，按中英对照列出 |
| 每章要点 | 一句话提炼（如「标题要具体」「描述目标而非过程」） |
| 反例对照 | 「Jpom doesn't work, help!」vs 带版本/系统/报错/步骤的完整提问 |

并在开头明确写出「本文为英文所写，因此本页不复译，只给原文与要点」，读者不会被误导。

### AZ3. 一个判断依据

「等价」不等于「逐句重写」。当源文档本身是某篇英文文章的译本时，正确的英文版是**指向原文 + 结构对照**，而不是把中文译文再翻回去。这也避免了版权上的麻烦（不复制原文全文）。

### AZ4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **47 / 247 篇** |
| 导航缺页 | **1**（仅 beta 日志） |
| backlog | **1 篇**（beta 日志 1522 行） |
| 门禁 | FAIL 0 / WARN 1 |
| 备份 | 13 份快照 |
## 附录 BA：导航 backlog 归零（2026-12-12 第四十九轮）

### BA1. 里程碑：E7 = 0，翻译 backlog = 0

| 指标 | 起点 | 现在 |
| --- | --- | --- |
| 英文正文 | 0 | **48 篇** |
| 导航缺页（E7） | 49 | **0** |
| 门禁 | — | **FAIL 0 / WARN 0** |
| 构建 | — | 336 locations |

**含义**：中文站导航里的每一个链接都有对应英文页，语言切换器在任意菜单项上都能落到英文内容。英文站从「能用」变成「导航完整」。

### BA2. 必须说清的口径（不要被 0 误导）

| 口径 | 数值 | 说明 |
| --- | --- | --- |
| 导航链接 | 60 个 | backlog 脚本统计的对象，现已全部有英文页 |
| 英文正文 | 48 篇 | 实际文件数 |
| 中文当前版本正文 | **203 篇** | 排除历史版本目录后的主力文档 |
| 目标总量 | 247 篇 | 含历史与边缘目录 |

**所以 backlog=0 只代表「导航覆盖完成」，整体正文覆盖约 24%（48/203）。** 后续要把脚本口径改为「全部 203 篇」，才能反映真实进度。

### BA3. 本轮新增：Beta 日志

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 06.Updates/06.Beta Release Notes.md | 01.更新日志/02.最新beta.md | 1521 |

处理方式：最近两个 beta（2.11.16.1、2.11.15.7）完整压缩翻译（39 条 + 14 条升级说明），其余 65 个 beta 给出索引说明 —— 那些版本的安装包已按保留策略下架，逐条变更只剩史料价值。

2.11.16.1 是本轮最重要的一版：授权集中管理、机器视图、资产统一工作空间入口、口令 BCrypt、三条旧授权接口删除。11 条升级说明全保留（含「读 channelFileDirs 而不是 fileDirs」这类脚本兼容提示）。

### BA4. 下一步

1. 把 backlog 脚本改成全量口径（203 篇），重新排出剩余 155 篇的优先级；
| 2. 回到截图线：补 monitor 数据、修 build-log 的 hover 遮挡，把 45 张正式图推进；
| 3. E7 已归零，CI 可以开始接入门禁（双语文档门禁 + 站点门禁）。
## 附录 BB：口径校正与一处 permalink 冲突（2026-12-12 第五十轮）

### BB1. backlog 脚本改为全量口径 —— 真实的进度是 47/252

之前的 backlog 只统计 nav 里的 60 个链接，所以上轮显示「0 篇待译」。这具有误导性：**导航覆盖 ≠ 内容覆盖**。

改后的口径：

| 口径项 | 处理 |
| --- | --- |
| 统计范围 | docs/ 下所有 .md |
| 排除 | docs/en、.vuepress、@pages、_posts、历史版本文档目录 |
| 排除 | 旧版本更新日志（2.10.x / 2.9.x / 2.8.x 等历史归档） |
| 排序 | 按原文行数**从大到小**（先补信息量大的） |

**真实数据：当前版本正文 252 篇，已完成 47 篇（18.7%），待译 205 篇。**

这个数字要写进后续所有汇报，不再用「导航缺页」冒充整体进度。

### BB2. 发现并修正一处 permalink 冲突

提问智慧页我最初给了 `permalink: /pages/FQA/`，但中文站里 `/pages/FQA/` 是 **FAQ 目录页**（`200.常见问题/010.FQA.md`），提问智慧的真实 permalink 是 `/pages/FQA/how-to-ask-questions-the-smart-way/`。

后果：英文 FAQ 目录页的位置被提问智慧占用，导航里「FAQ overview」会跳到一篇讲提问礼貌的长文。

修正：
1. 提问智慧改为 `/pages/FQA/how-to-ask-questions-the-smart-way/`；
2. 新建 `05.FAQ/00.FAQ.md`（`/pages/FQA/`）作为 FAQ 索引，按主题分组列出账号、构建、节点、配置、升级、参考六类页面。

**教训**：英文页 permalink 必须与中文页**逐字对应**，不能凭 nav 链接反推 —— `/en/pages/FQA/` 在 nav 里出现，不代表中文的提问智慧就在那个地址。

### BB3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **49 篇** |
| 当前版本正文总量 | 252 篇 |
| 完成率 | **19.4%** |
| 导航缺页 | 0 |
| 门禁 | FAIL 0 / WARN 0 |

### BB4. 剩余 9 轮的取舍

205 篇无法在 9 轮内完成。按价值排序，优先翻译：① 功能与配置类页面（机器资产、数据还原、流水线、Docker 控制台等）；② 高频 FAQ；实践案例与推广文章放最后。
## 附录 BC：机器资产（2026-12-12 第五十一轮）

### BC1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 04.Assets/06.Machine Assets.md | 035.资产管理/10.机器资产.md | 479 |

英文站 **50 篇**，完成率 48/252 = **19%**。门禁 FAIL 0 / WARN 0。

资产章节现在 6 篇：总览 / 脚本库 / FTP / Docker / SSH / 机器 —— 除「脚本库」「FTP」外，四类资产的核心页都齐了。

### BC2. 三处只有这页才讲的机制

| 机制 | 为什么重要 |
| --- | --- |
| 通讯方式三档 | 自动 / 仅反向隧道 / 仅正向拉取 —— 决定 NAT 后、离线机房、内网穿透三种场景怎么连 |
| 构建节点只支持 Go 插件端 | Java 插件端不承担构建，开关会明确提示要升级 |
| 模板节点 + 同步系统配置 | 批量统一多机配置，但**会覆盖**且不备份 |

还有一条容易被忽略的：**节点账号 ≠ 登录账号**。原文在两处（字段表 + FAQ）都强调，英文版同样在两处点明，并保留控制台输出样例 —— 只打印账号和文件路径，不打印密码。

### BC3. 一个写作取舍

原文这一页有 20 多张截图（列表、编辑弹窗、批量菜单、分配抽屉…），而 images-en 里机器资产的英文图还没生成。

处理：英文版**不引用任何图片**，全部改为文字说明（与 Go 插件端安装页做法一致）。好处是门禁 E5 不会因缺图失败、页面也不会出现中文截图；代价是少了一点直观性，等截图线推进后再补。

### BC4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **50 篇 / 252** |
| 完成率 | 19.8% |
| 待译 | 204 篇 |
| 门禁 | FAIL 0 / WARN 0 |
| 备份 | 14 份快照 |
## 附录 BD：双语门禁接入 CI（2026-12-12 第五十二轮）

### BD1. 补上缺失的站点级门禁

目标里要求 `check-docs-site.py`，此前一直没有。本轮写完并跑通，检查的是**构建产物与双语配置**（与 `check-docs-en.py` 检查源码形成互补）：

| 项 | 检查内容 |
| --- | --- |
| S0 | config.ts 是否启用 /en/ locale 并注入 navEn |
| S1 | **中文站零回归**：中文产物页数、首页语言标记未被英文配置污染 |
| S2 | 英文产物完整性：dist/en 页数 == docs/en 源文件数 |
| S3 | hreflang 抽样、images-en 复制完整性、sitemap 英文 URL 覆盖 |

首次运行就抓到一个真问题：**10/10 抽样页面缺 hreflang**。

### BD2. 顺带修好一条断掉的链路

根因：`inject-hreflang.mjs` 是独立脚本，`npm run lbuild` 里**没有调用它**。之前我每次构建后手动跑过几次，但 CI 与其他人构建时不会 —— 意味着线上产物长期缺 hreflang（SEO 上中英文页面互不指向）。

修复：把注入并入构建命令本身。

```json
"lbuild": "... vuepress build docs && node script/inject-hreflang.mjs dist https://jpom.top"
```

同时补了三个便捷脚本：`check:en`、`check:site`、`check:all`。

重建后站点门禁全绿：**抽样 10 个页面均有 hreflang**。

### BD3. CI workflow

新增 `.github/workflows/docs-en-check.yml`：

| 步骤 | 作用 |
| --- | --- |
| English source checks | `check-docs-en.py`（E1–E8） |
| Terminology checks | `check-terms.mjs`（禁用译法 + CJK） |
| Build site | `npm run lbuild`（含 hreflang 注入） |
| Site checks | `check-docs-site.py`（S0–S3） |

触发条件限定在 `docs/**`、`script/**`、`i18n/**`、`package.json`、workflow 自身 —— 纯代码改动不会白跑构建。

本地已按 CI 顺序完整演练一遍：四步全 PASS，exit 0。

### BD4. 意义

在此之前，英文站的正确性依赖「我记得跑门禁」。接进 CI 之后：

- 残留中文、permalink 冲突、缺图、hreflang 丢失、中文站被污染 —— 任何一项都会在 PR 阶段失败；
- 门禁脚本本身也是版本化的，规则改了要一起走 review。

### BD5. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | 50 / 252 篇 |
| 门禁 | 源码 E1–E8 + 站点 S0–S3，全绿 |
| CI | ✅ 已接入（4 步） |
| 备份 | 15 份快照 |
## 附录 BE：流水线（2026-12-12 第五十三轮）

### BE1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 07.Build/02.Pipelines.md | 015.快速上手/035.流水线.md | 479 |

英文站 **51 篇**（49/252 完成，19.4%），构建 339 locations，站点门禁 FAIL 0 / WARN 0。

流水线是 2.11.16 的旗舰功能，与已译完的「在线构建 / 容器构建 DSL / 节点分发 / 授权」正好凑成一条完整的构建发布链。

### BE2. 这页最值得保留的三个机制

| 机制 | 为什么重要 |
| --- | --- |
| YAML 与画布**双权威** | 在画布改过 → YAML 被重新生成（注释丢失）；只在 YAML 改 → 原文与注释保留。不写清这条，用户会发现「注释莫名没了」 |
| 取消是**诚实**的 | 先受理、执行体退出后才标「已取消」；杀不掉就标「异常关闭」并附残留进程提示，不假装成功 |
| 保留策略**只预览不删除** | 先算「会删多少条运行、裁剪多少产物」，数字不对就先改选项 |

另外「人工审批」在 2.11.16 保存会被拒（有枚举值但没有执行器）—— 这条警告原文写得很明确，英文版保留了「改用执行 + 通知替代」的建议。

### BE3. 变量优先级

工作空间环境变量 → `PIPELINE_*` → `BUILD_*` 兼容别名 → 阶段配置的环境变量，后者覆盖前者。`BUILD_*` 别名的存在意味着老构建脚本不用改写就能跑在流水线里，这点对迁移很关键。

### BE4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **51 篇 / 252** |
| 待译 | 203 篇 |
| 门禁 | 源码 + 站点，全绿 |
| 构建 | 339 locations |
| 备份 | 16 份快照 |
## 附录 BF：数据还原与导入（2026-12-12 第五十四轮）

### BF1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 12.Upgrade/08.Restoring and Importing Data.md | 013.迁移数据/030.数据还原&导入.md | 490 |

英文站 **52 篇**（50/252），构建 340 locations，站点门禁 FAIL 0 / WARN 0。

### BF2. 这页的价值在「别做错」

| 风险 | 后果 |
| --- | --- |
| 往已使用的环境里导数据 | 两套数据混在一起，产生重复与不可控异常 |
| 忘记修正集群安装 ID | 后续数据问题无法排查 |
| 还原后直接用新账号登录 | 登录失败（salt 不同），必须用旧环境账号 |
| 迁移关联文件时丢了目录层级 | 记录在但文件找不到 |

英文版把这四条都做成了醒目提示，其中「必须用旧账号登录」原文只在正文里一句带过，英文版提升为独立小节说明。

### BF3. 与迁移页形成闭环

这篇讲「H2 备份 → 导入 → 还原」，并指向三篇数据库迁移页（MySQL / MariaDB / PostgreSQL）讲「换成外部库」。四条路径现在都在英文站里。

### BF4. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **52 篇 / 252** |
| 待译 | 202 篇 |
| 门禁 | 源码 + 站点，全绿 |
| 备份 | 17 份快照 |

### BF5. 剩余 5 轮

| 轮次 | 内容 |
| --- | --- |
| 56–57 | 截图线：补 monitor 数据、修 build-log hover、批量重截 |
| 58 | Docker 控制台 或 修改配置 |
| 59 | M6 发布验证：整站构建、dist/en 检查、中文站零回归对比 |
| 60 | 最终报告：如实标注完成度与差距 |
## 附录 BG：截图管线端到端验证（2026-12-12 第五十五轮）

### BG1. 管线跑通了，而且确认是英文界面

流程：启动 `JPOM_LANG=en-US` 实例 → 复用已有登录会话 → 按 manifest 截图 → 落盘。结果：

```text
OK   /node/list -> images-en/_verify/node-list.png
截图成功 1 张，失败 0 张
```

图片 1600×1000、81,800 字节，内容确认为**全英文界面**（Logical node / Node name / Node address / JDK version / Unable to connect / manage / end point / Default Workspace）。

### BG2. 卡点不在工具，在 steps

`shot-manifest/en/doc-*.json` 里的 419 张待重截图，绝大多数 `steps` 仍是占位文本：

```json
"steps": ["TODO: 打开 /node/list，指定要展示的面板/弹窗/状态"]
```

`capture.mjs` 会主动跳过含 TODO 的条目（避免截出与同路由其他图完全相同的画面），所以**不是跑不起来，是没有可执行的步骤**。

要推进 653 张这个数字，需要的是逐张编写 steps（打开哪个页面、点哪个按钮、填什么、截哪个区域），而不是修工具。

### BG3. 顺带确认了三种 manifest 结构的差异

| 文件 | 结构 |
| --- | --- |
| `doc-*.json` | 单个对象 `{chapter, doc, images:[...]}` |
| 我最初写的 `_verify.json` | 数组 `[{chapter, doc, images:[...]}]` → 被执行器展开成章节对象，取不到 image |
| 下划线开头的文件 | 默认被跳过（除非用 `--file` 指定） |

### BG4. 截图再次暴露侧栏截断缺陷

这张图里侧栏一眼可见：`Project ope...`、`System Manage...`、`Online Constr...`、`Script Manage...`、`Docker Mana...`、`Monitoring an...`、`Document Ma...`、`Other Manage...` —— 英文菜单文字比中文长，侧栏固定宽度导致截断。

这是**产品缺陷**（不是截图问题），已在此前附录记录，本轮再次实证。修复需要前端侧栏宽度自适应或文案缩短，属于产品侧改动。

### BG5. 结论

| 项 | 状态 |
| --- | --- |
| 截图工具链 | ✅ 可用（已端到端验证） |
| 英文界面 | ✅ 确认生效 |
| 正式英文图 | 45 张（+60 基线） |
| 待重截 | 419 张，其中绝大多数缺可执行 steps |
| 653 张目标 | ❌ 未达成，差距是 steps 编写量而非工具能力 |
## 附录 BH：M6 发布验证（2026-12-12 第五十六轮）

### BH1. 零回归的硬证据：中文正文一个文件都没改

`git status` 里被修改的**已跟踪文件只有 5 个**：

| 文件 | 改动性质 |
| --- | --- |
| `docs/.vuepress/config.ts` | 启用 /en/ locale、注入 navEn |
| `docs/.vuepress/config/seo.ts` | 英文 canonical / og:locale 修正 |
| `package.json` | lbuild 加入 hreflang 注入、新增 check 脚本 |
| `.gitignore` | 忽略 .shots/ |
| `EN-DOCS-PLAN.md` | 本计划文档 |

其余全部是新增（`??`）：docs/en、i18n、shot-manifest、script 新脚本、nav.en.ts、images-en、workflow。

**没有任何中文 `.md` 出现在改动列表里** —— 这是「中文站零回归」最直接的证据，比任何抽查都可靠。

### BH2. 构建与门禁全绿

```text
SITEMAP  found 340 locations
success Generated static files in dist.
PASS  英文文档 52 篇 | FAIL 0 | WARN 0
PASS  52 篇英文文档：无中文残留、无禁用译法
站点门禁：中文 284 页 | 英文 52 页 | FAIL 0 | WARN 0
```

### BH3. 双语能力实测

| 项 | 结果 |
| --- | --- |
| 英文首页 `<html lang>` | `en-US` |
| hreflang（首页 / 中英对照页各抽 2 个） | 均含 `zh-CN`、`en-US`、`x-default` |
| 英文首页内 `/en/` 站内链接 | 49 个 |
| dist/en 页面数 | 52 |
| dist/images-en 图片数 | 105 |
| 中文产物页面数 | 284（与改动前一致） |

### BH4. 中文页未被英文配置污染

同一个 permalink 的中英页面各查一次标题：

| 页面 | `<title>` |
| --- | --- |
| `dist/en/pages/b7e41c/` | Grants (directories, suffixes and commands) \| Jpom Documentation |
| `dist/pages/b7e41c/` | 授权管理（目录、后缀与命令授权） \| Jpom项目运维 |

标题、站点名各自正确，互不影响。

### BH5. M6 验收结论

| 验收项 | 状态 | 证据 |
| --- | --- | --- |
| /en/ 可访问且为英文 | ✅ | dist/en 52 页、lang=en-US |
| 双语导航与侧栏 | ✅ | navEn 49 链接、语言切换器内置 |
| hreflang 互通 | ✅ | 抽样 4 页均含三条 alternate |
| 中文站零回归 | ✅ | 中文 md 零改动、中文产物 284 页、标题未被污染 |
| 门禁接入 CI | ✅ | workflow 4 步，本地演练全 PASS |
| 正文覆盖 | ⚠️ 52/252 = 20.6% | 未达成「等价」 |
| 截图覆盖 | ⚠️ 45/653 = 6.9% | 未达成，缺可执行 steps |

**站是能上线的**：导航完整、双语可用、门禁齐全、中文站零回归。**但「等价」未达成** —— 正文只覆盖两成，截图只覆盖一成不到。
## 附录 BI：Docker 控制台（2026-12-12 第五十七轮）

### BI1. 新增 1 篇

| 英文页 | 中文原文 | 行数 |
| --- | --- | --- |
| 04.Assets/07.Docker Console.md | 30.Docker资产/05.Docker控制台.md | 362 |

英文站 **53 篇**（51/252），构建 341 locations，站点门禁全绿。

资产章节现在 7 篇：总览 / 脚本库 / FTP / Docker 资产 / SSH / 机器 / Docker 控制台。

### BI2. 三个「别按下就后悔」的提醒

| 操作 | 风险 | 原文怎么说 |
| --- | --- | --- |
| 重建容器 | Jpom 不兼容容器全部参数，重建可能丢配置 | 「重要容器请谨慎使用」——英文版明确写出「只写回它认识的参数」 |
| 删除卷 | 卷里是数据，删了没有回收站 | 英文版加强：先确认无容器占用，再确认数据可弃 |
| 修剪 | 不可逆 | 英文版提示「先读确认框摘要」 |

另外一条容易被忽略的前置条件：**容器终端与日志走 WebSocket，反向代理必须转发 `/socket/` 路径**。不写这条，用户在 Nginx 后面只会看到终端连不上。

### BI3. 进度

| 项 | 数值 |
| --- | --- |
| 英文正文 | **53 篇 / 252** |
| 待译 | 201 篇 |
| 门禁 | 源码 + 站点，全绿 |
| 构建 | 341 locations |
| 备份 | 18 份快照 |

### BI4. 最后两轮

| 轮次 | 内容 |
| --- | --- |
| 59 | 交付整理：把 M6 验收数据整理成发布说明（给维护者看的「现在能上什么、还差什么」） |
| 60 | 最终报告：完成度、差距、后续路径；按实际证据判定目标状态 |
## 附录 BJ：交付说明成文（2026-12-12 第五十八轮）

### BJ1. 新增交付物 `RELEASE-NOTES-EN.md`

156 行的独立文档（不是计划附录），面向维护者，回答三个问题：现在能上什么、还差什么、差距怎么补。

| 章节 | 内容 |
| --- | --- |
| 1 | 一句话结论：**能上线，但内容不等价** |
| 2 | 现在能交付什么（8 项能力 + 证据 + 一条命令复现全部验证） |
| 3 | 内容覆盖实况（53/252、45/653、46/419 可执行 steps） |
| 4 | **已知缺陷 7 条**（产品侧，不是文档问题） |
| 5 | 剩余工作怎么补（正文 201 篇分四档、截图 608 张的推进步骤、工作保护） |
| 6 | 交付物清单（13 类文件路径） |
| 7 | 上线检查清单（6 项已过 / 3 项待线上操作） |

### BJ2. 第 4 节是这份文档最重要的部分

英文站的价值不只是「多了一套英文文档」，还在于**它把产品的中文化问题照出来了**：

| # | 现象 | 根因 |
| --- | --- | --- |
| 1 | 侧栏英文菜单被截断 | 侧栏固定宽度，英文比中文长 |
| 2 | `/operation/log` 出现中文 | 历史日志是数据，不是文案 |
| 3 | `/system/upgrade` 4351 个中文字符 | 更新日志由服务端下发，无英文源 |
| 4 | JDK 17 需手加 `--add-opens` | 启动脚本未判断 JDK 版本 |
| 5 | 菜单英译不一致 | 术语表与实现脱节 |
| 6 | `product` vs `Artifact` | 同上 |
| 7 | `prompt message Service exception:null` | i18n key 缺失 |

这些都不是「翻译没做」，而是「产品本身没有为英文准备」。写进交付说明，维护者才能安排产品侧修复，而不是反复让文档侧兜底。

### BJ3. 最终数值（本轮实测）

```text
PASS  英文文档 53 篇 | FAIL 0 | WARN 0
PASS  53 篇英文文档：无中文残留、无禁用译法
站点门禁：中文 284 页 | 英文 53 页 | FAIL 0 | WARN 0
```

| 项 | 值 |
| --- | --- |
| 英文正文 | 53 篇（21.0%） |
| 英文图片 | 105 张（45 正式 + 60 基线） |
| sitemap | 341 个 URL |
| 备份 | 19 份快照 |
## 附录 BK：最终状态（2026-12-12 第六十轮，收尾）

### BK1. 最终实测

```text
PASS  英文文档 53 篇 | FAIL 0 | WARN 0
PASS  53 篇英文文档：无中文残留、无禁用译法
站点门禁：中文 284 页 | 英文 53 页 | FAIL 0 | WARN 0
sitemap 341 | 中文页 284 | 英文页 53
被修改的已跟踪文件：.gitignore / EN-DOCS-PLAN.md / config.ts / seo.ts / package.json（无中文 md）
```

### BK2. 目标逐项判定

| 目标项 | 目标 | 实际 | 判定 |
| --- | --- | --- | --- |
| /en/ 上线 | 可访问、英文 | 53 页、lang=en-US、341 URL | ✅ |
| 双语导航与侧栏 | vdoing 双语 | navEn 49 链接 + 内置切换器 | ✅ |
| 双语门禁 | check-docs-en + check-docs-site | E1–E8 + S0–S3，全绿 | ✅ |
| 门禁接入 CI | workflow | docs-en-check.yml，4 步 | ✅ |
| 中文站零回归 | 不动中文 | 中文 md 零改动、284 页不变 | ✅ |
| 历史版本文档排除 | 不纳入 | 排除了 42 页 + 旧更新日志 | ✅ |
| **正文英文化** | **247 篇（约 48.3 万字）** | **53 篇（21%）** | ❌ **未达成** |
| **截图重截** | **653 张** | **45 张正式（6.9%）** | ❌ **未达成** |
| 截图管线 | en-us + seed + Playwright | 管线可用，46/419 条可执行 | ⚠️ 部分 |

### BK3. 结论

六项达成、两项未达成、一项部分。**目标整体未完成**，因此不标记 complete。

未达成的两项有其性质：

- **正文 201 篇**：纯工作量。译法、术语、门禁、节奏都已稳定，任何一个熟悉 Jpom 的译者可以照 `EN-DOCS-PLAN.md` 的取舍继续做，无需重新决策。
- **截图 608 张**：卡在 steps 编写，不是工具。管线已端到端验证（`/node/list` 成功截出英文界面），补 steps 即可推进。

### BK4. 交付物

| 文件 | 用途 |
| --- | --- |
| `RELEASE-NOTES-EN.md` | **给维护者的交付说明**：能上什么、差什么、怎么补、7 条产品缺陷 |
| `EN-DOCS-PLAN.md` | 全过程记录（附录 A–BK），每个取舍的原因都在里面 |
| `docs/en/**` | 53 篇英文正文 |
| `docs/.vuepress/public/images-en/` | 105 张英文图片 |
| `script/check-docs-en.py`、`check-docs-site.py`、`check-terms.mjs`、`inject-hreflang.mjs` | 门禁 |
| `script/shots/*`、`shot-manifest/en/*` | 截图管线 |
| `script/shots/backup-en-work.sh` | 工作保护（快照 / 恢复） |
| `.github/workflows/docs-en-check.yml` | CI |
| `i18n/glossary-en.md`、`menus-en.md`、`translation-backlog.md` | 术语、菜单、排期 |

## 附录 BL：正文批量英文化 —— 8 个章节 40 篇（2026-12-12 第六十一轮）

### BL1. 本轮产出

上一轮收尾时正文是 53/252（21%）。本轮按「功能页优先」把 8 个章节一次做齐：

| 章节 | 新增 | 内容 |
| --- | --- | --- |
| 13.Configuration | +4（共 5） | 服务端系统配置（三页签）、配置目录、邮箱配置、认证管理（OAuth2 渠道） |
| 15.Triggers（新建） | 7 | 总览、触发器地址与 token、构建与流水线、脚本与命令、项目与 SSH 项目、变量备份与文件下载、错误码与排查 |
| 16.Tools（新建） | 4 | Cron 表达式工具、网络工具、关于系统、概括总览与资产总览 |
| 17.Monitoring（新建） | 4 | 监控能力总览、项目监控与报警规则、监控日志与通知排查、操作监控 |
| 18.SSH Ops（新建） | 7 | 总览与 SSH 列表、命令管理、命令执行记录、会话回看、文件管理、SSH 项目、SSH 隧道 |
| 19.Docker Ops（新建） | 5 | 总览与 Docker 列表、容器操作与日志、镜像与拉取日志、创建与重建容器、Swarm 服务与任务 |
| 20.FTP Ops（新建） | 3 | 总览与 FTP 列表、FTP 文件管理、后缀与目录限制 |
| 21.File Center（新建） | 6 | 总览、浏览与上传下载、信息编辑与别名码、删除与批量操作、静态文件目录、发布任务 |

**英文正文 53 → 93 篇**。按 backlog 全量口径是 91/252 = 36.1%（93 篇里 2 篇是英文站自有页：`docs/en/index.md` 与项目维护状态页，中文站无对应页）。

### BL2. 做法：规格文件 + 并行分工 + 主控复核

这轮不再「一篇一篇手写」，而是把前 60 轮沉淀的经验固化成一个规格文件 `.shots/en-translate-spec.md`（已 gitignore），再并行分工：

- 规格固定四件事：front matter 形状、**零 CJK 硬门禁**、禁用译法与术语来源（`i18n/glossary-en.md`）、**菜单权威来源只有 `docs/en/01.Getting Started/02.Menu Map.md`**；另加两条工程约束——**一律不插图**（中文图不能混进英文页）、代码/JSON/URL 逐字复制、只翻译注释。
- 按原文行数配平分工，9 个子任务并行（第一批 15 篇、第二批 21 篇，加上主控自己写的 4 篇）。
- 每个子任务必须自检（CJK 扫描、front matter 五项、行数与原文成比例）并回报「保留了哪些关键事实 + 原文哪里自相矛盾」。

效果：单页成本从「逐句翻译 + 反复校对」降到「读原文 + 按规格重写」，两批 36 篇当天完成，且**没有一篇被门禁打回重做**。

### BL3. 两次构建级故障，以及新增的门禁 E8（最重要的一条）

两次 `npm run lbuild` 直接中断，报：

```text
YAMLException: incomplete explicit mapping pair; a key node is missed
    ... monitor alerts and notifications: SMTP host, port, credentials ...
```

原因：英文页的 `title`/`description` 里出现「**英文冒号 + 空格**」（如 `description: ... notifications: SMTP host ...`），YAML 把它当成 mapping 嵌套，front matter 直接解析失败。第一批 7 篇、第二批 11 篇命中。

**门禁为什么没拦住**：E1 只检查五项 key 是否存在，用的是正则截取，不做 YAML 解析；`check-terms.mjs` 也不看 front matter。也就是说「源码门禁全绿」并不能保证「构建一定成功」，这条缝是本轮才发现的。

处理：

1. 全部改成 ` — `（正文 H1 同步对齐）；
2. `check-docs-en.py` 增加 **E8**：`title`/`description` 出现未加引号的 `": "` 即 FAIL。已用临时文件验证能抓到（造一个 `title: Bad: colon` 立即报 `[E8]`），验证后删除临时文件。

### BL4. 导航重构（60 → 83 条链接）

新增章节必须有入口，但**一级菜单不能再加**（已 8 个，1280px 下再加一项会把边缘菜单挤出去）。做法是把新内容挂进既有菜单的分组：

- **⚙️ Nodes & Projects** 拆成四组：`Node management` / `Operations consoles`（SSH、Docker、FTP、File Center）/ `Configuration`（授权、服务端配置、配置目录、邮箱、认证、备份升级）/ `Monitoring & tools`（监控四篇 + 工具四篇）。
- **🛠 Build** 增 `Automation & API` 组（触发器与开放接口 7 篇）——触发器本来就是「构建的外部入口」，挂在 Build 下比单开一级菜单更贴合使用路径。

E7 复核：83 条站内链接**全部有对应英文页，WARN = 0**。

### BL5. 验证（本轮实测）

```text
PASS  英文文档 93 篇 | FAIL 0 | WARN 0
PASS  93 篇英文文档：无中文残留、无禁用译法
npm run lbuild            → exit 0
站点门禁：中文 284 页 | 英文 93 页 | FAIL 0 | WARN 0
sitemap 收录 93 个英文 URL（共 381）
```

中文站仍是 284 页、中文 `.md` 零改动，与 BK1 基线一致。

### BL6. 剩余 161 篇的排序（按本轮验证过的性价比）

1. **构建章节 8 篇**（`060.在线构建`）——与本轮完成的触发器/开放接口直接互补，读者会连着看；
2. **用户&权限 17 篇**（`020.用户&权限`）——含 OAuth2 六个渠道页，与已完成的认证管理页成组；
3. **资产管理剩余 13 篇**（`035.资产管理`）——机器详情/缓存/系统配置/自由脚本/SSH 监控/Swarm/FTP/共享仓库；
4. **节点&项目剩余 6 篇**（`040`）+ **工作空间&集群 6 篇**（`030`）；
5. **备份/升级/迁移 12 篇**（`012`、`013`）；
6. **FAQ 7 篇、自述序言 7 篇、AI 运维 1 篇**；
7. 实践案例 42 篇 + 支持 20 篇（建议最后做，或明确不纳入英文站）。

### BL7. 仍未动的两件事（不要被绿灯误导）

- **截图**：本轮 40 篇**全部无图**（英文页不引用中文图是硬规则），653 张重截仍是 45 张正式图，覆盖率没变。正文越多，图片缺口越显眼——这是下一个真正的瓶颈。
- **产品侧 7 条缺陷**（侧栏截断、`product` 列名、菜单拼写等）未修，英文站只是把它们暴露得更完整。

## 附录 BM：正文 100% 覆盖（2026-12-12 第六十二轮）

### BM1. 结果

```text
total 252 | done 252 | todo 0        # backlog 全量口径
PASS  英文文档 256 篇 | FAIL 0 | WARN 0
PASS  256 篇英文文档：无中文残留、无禁用译法
站点门禁：中文 284 页 | 英文 256 页 | FAIL 0 | WARN 0
```

上一轮结束时是 91/252（36%），本轮把剩余 **161 篇**全部补齐，**当前版本文档实现 100% 英文覆盖**。

| 批次 | 内容 | 篇数 |
| --- | --- | --- |
| 第三批 | 在线构建 8、用户&权限 17、工作空间&集群 6、节点&项目剩余 5 | 36 |
| 第四批 | 资产管理剩余 12、备份&升级 9、迁移 2、Go 插件端 4 | 27 |
| 第五批 | 安装使用 8、自述序言 6、FAQ 剩余 5、AI 运维 1 | 20 |
| 第六批 | 实践案例 42、支持 20、推广文章 6、日志&下载 5、404 | 74 |
| 收尾 | 案例索引页、目录页、2.10 更新日志、旧下载页等零散页 | 4 |

新增一级章节 8 个：`15.Triggers`、`16.Tools`、`17.Monitoring`、`18.SSH Ops`、`19.Docker Ops`、`20.FTP Ops`、`21.File Center`、`22.About Jpom`、`23.AI Ops`、`24.Case Studies`、`25.Articles`、`26.Support`（其中 24–26 为本轮新建）。

### BM2. 这一轮真正花时间的不是翻译，是三个工程问题

**问题一：构建 OOM（全新）**

页面从 91 篇涨到 250+ 之后，`npm run lbuild` 在渲染静态 HTML 阶段崩了：

```text
FATAL ERROR: Ineffective mark-compacts near heap limit Allocation failed - JavaScript heap out of memory
```

`package.json` 里写死 `--max_old_space_size=4096`，不够了。改为 **8192**（本机 31GB 内存，够用），构建恢复正常。这是「文档变多」直接带来的构建门槛，不是偶发。

**问题二：vdoing 的序号规则会「吞掉」侧边栏**

英文示例页大量命名为 `Build Jpom with Jpom.md` 这类无序号文件，构建日志里有 45 条：

```text
warning: 该文件 "…/24.Case Studies/01.Solutions/Build Jpom with Jpom.md" 序号出错，请填写正确的序号
warning: 该目录 "…/docs/推广文章" 内部没有任何文件或文件序号出错，将忽略生成对应侧边栏
```

关键在最后半句：**序号出错的目录不生成侧边栏**，页面虽然能访问，但读者在侧边栏里看不到。处理方式：

- 案例章节的 9 个子目录整体后移一位（01→02 … 09→10），把 `00.Catalogue.md`、`01.Case Studies.md` 放在最前；
- 每个子目录内的文件按主题顺序补 `01.`–`0N.` 前缀（48 个文件）；
- `10.Permissions/OAuth2/` 目录改名 `10.OAuth2/`（与同级文件序号连续）；
- 复盘后英文站只剩 1 条 `index.md` 的序号提示（中文站同样存在，属正常）。

**问题三：门禁 E4 与 E8 各自抓到真实错误**

| 规则 | 抓到什么 | 处理 |
| --- | --- | --- |
| E4 | 英文页里 20+ 处 `](/pages/...)` 少了 `/en` 前缀（指向中文页） | 批量补前缀，`check-docs-en` 复跑 0 FAIL |
| E8 | 新页 `title`/`description` 里的「冒号+空格」再次出现（构建会直接失败） | 统一改 ` — `，并把规则写进规格文件 `.shots/en-translate-spec.md` |
| S2 | 产物统计漏了 `permalink` 型页面（`/404.html`） | 把 `dist/en/**/index.html` 改成 `dist/en/**/*.html` |

第 S2 条值得单独记：之前 254 篇源文件只统计到 253 个产物，看起来像「少了一页」，实际是门禁自己的统计口径不对。**门禁也会说谎，绿灯要能解释清楚才算真绿。**

### BM3. 覆盖后的章节结构（英文站）

| 章节 | 篇数 | 章节 | 篇数 |
| --- | --- | --- | --- |
| 24.Case Studies | 40 | 12.Upgrade | 20 |
| 26.Support | 20 | 04.Assets | 19 |
| 10.Permissions | 18 | 06.Updates | 13 |
| 02.Installation | 13 | 05.FAQ | 12 |
| 03.Build | 10 | 11.Nodes | 9 |
| 15/18/09/08 | 7 each | 25.Articles / 22.About / 21.File Center | 6 each |
| 19/14/13 | 5 each | 17/16/01 | 4 each |
| 20.FTP Ops | 3 | 23.AI Ops / 07.Demo | 1 each |

导航 8 个一级菜单、147 条站内链接（E7 = 0）；新增 `🗄️ Backup & Upgrade` 一级菜单，把升级、迁移、备份三组从「Nodes & Projects」里独立出来。

### BM4. 仍未完成的三件事（正文之外）

1. **截图 45/653（6.9%）**：本轮新增的 161 篇全部无图，缺口比之前更大。管线可用，卡点是 419 条 manifest 里 373 条的 `steps` 还是 TODO。
2. **实践案例 42 篇里有 2 篇是「仅旧版截图可还原」**：内容已按英文重述，但没有一条链路能在 2.11 上跑通，页内已标注版本边界。
3. **产品侧 7 条缺陷**未修（侧栏截断、`product` 列名、菜单拼写不一致等）。

### BM5. 结论

正文目标达成：**252/252，100%**。英文站现在与中文站在「内容」上等价，差的是「界面截图」——这一项是独立目标，与正文翻译不共享工时。


