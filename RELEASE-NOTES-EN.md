# 英文站 /en/ 交付说明

> 编制：2026-12-12 ｜ 适用：Jpom 文档站（VuePress 1.9.5 + vdoing 1.12.9）
> 本文面向维护者：说明**现在能上线什么、还差什么、差距怎么补**。全部数据为本机实测。

---

## 1. 一句话结论

**英文站可以上线**：导航完整、双语切换可用、SEO 互通、门禁已进 CI、中文站零回归。
**但内容不等价**：正文覆盖 91/252（36.1%），截图覆盖 45/653（6.9%）。

---

## 2. 现在能交付什么

| 能力 | 状态 | 证据 |
| --- | --- | --- |
| `/en/` 可访问且为英文 | ✅ | `dist/en` 93 页，`<html lang="en-US">` |
| 双语导航与侧栏 | ✅ | `nav.en.ts` 49 个站内链接，主题内置语言切换器 |
| 中英文 SEO 互通 | ✅ | 每个页面注入 `hreflang` zh-CN / en-US / x-default |
| 中文站零回归 | ✅ | 中文 `.md` **零改动**；中文产物 284 页；中文页标题未被覆盖 |
| 源码门禁 | ✅ | `check-docs-en.py` E1–E8 全通过 |
| 站点门禁 | ✅ | `check-docs-site.py` S0–S3 全通过 |
| CI 接入 | ✅ | `.github/workflows/docs-en-check.yml`，4 步 |
| 构建 | ✅ | 341 个 URL，`npm run lbuild`（内含 hreflang 注入） |

### 2.1 一条命令复现全部验证

```bash
npm install
python3 script/check-docs-en.py      # 源码：front matter / permalink / CJK / 图片登记 / 导航
node script/check-terms.mjs docs/en  # 术语：禁用译法 + CJK 残留
npm run lbuild                       # 构建（含 hreflang 注入）
python3 script/check-docs-site.py    # 产物：中文零回归 / 英文完整 / hreflang / 图片 / sitemap
```

或直接 `npm run check:all`。

---

## 3. 内容覆盖实况

| 项 | 已完成 | 总量 | 覆盖率 |
| --- | --- | --- | --- |
| 当前版本正文 | **91 篇** | 252 篇 | **36.1%** |
| 界面截图（正式） | **45 张** | 653 张 | **6.9%** |
| 截图管线 | 419 条 manifest 中 **46 条可执行** | 419 | 11.0% |

口径说明：252 = `docs/` 下所有 `.md`，排除 `docs/en`、`.vuepress`、`@pages`、`_posts`、历史版本文档、旧版本更新日志。

### 3.1 已完成的正文分布

| 章节 | 篇数 |
| --- | --- |
| 快速上手 / 安装（含一键、容器、下载） | 8 |
| 资产（总览、脚本库、FTP、SSH、机器、Docker 资产、Docker 控制台） | 7 |
| DSL（介绍、配置、Java、Python、排障、容器构建） | 6 |
| 升级（2.8→2.9、2.9→2.10、2.10→2.11、备份、还原、三库迁移、还原导入） | 8 |
| FAQ（账号、构建、术语、更多问题、提问智慧、索引） | 6 |
| 构建 / 流水线 / 工作空间 / 权限 / 节点 / 分发 / 更新日志 / 下载页 / 演示 / Go 插件端 | 16 |
| 配置管理（授权、服务端配置、配置目录、邮箱、认证） | 5 |
| 触发器与开放接口 | 7 |
| 工具与排障（Cron、网络工具、关于系统、两个总览） | 4 |
| 监控（总览、报警规则、监控日志、操作监控） | 4 |
| SSH 运维（列表、命令、执行记录、回放、文件、项目、隧道） | 7 |
| Docker 运维（列表、容器、镜像、创建/重建、Swarm） | 5 |
| FTP 运维（列表、文件管理、授权限制） | 3 |
| 文件中心（总览、上传下载、别名码、删除、静态目录、发布任务） | 6 |
| 英文站自有页（`index.md`） | 1 |

---

## 4. 已知缺陷（产品侧，需另行修复）

这些是**产品问题**，不是文档问题；英文站只是把它们暴露出来。

| # | 现象 | 影响 | 建议 |
| --- | --- | --- | --- |
| 1 | 侧栏英文菜单被截断（`System Manage...`、`Online Constr...`、`Monitoring an...`） | 英文用户看不清菜单名 | 侧栏宽度自适应，或缩短英文文案 |
| 2 | `/operation/log` 显示历史中文日志行 | 英文界面出现中文 | 日志内容是数据，需数据侧清理 |
| 3 | `/system/upgrade` 显示 4351 个中文字符（服务端下发的更新日志） | 同上 | 更新日志需提供英文源 |
| 4 | JDK 17 启动需手加 `--add-opens java.base/java.lang=ALL-UNNAMED` | 用户在 JDK17 上起不来 | 启动脚本自动判断 JDK 版本追加 |
| 5 | 菜单英译用语不一致（`Warehouse information`、`environement variable`、`Online Construction`） | 术语混乱 | 统一到 `Repositories`、`Environment variables`、`Online build` |
| 6 | 构建列表列名 `product`，术语表为 `Artifact` | 同上 | 统一 |
| 7 | `/system/config` 提示 `prompt message Service exception:null` | 英文消息未本地化 | 补 i18n key |

---

## 5. 剩余工作怎么补

### 5.1 正文：161 篇

```bash
python3 script/gen-translation-backlog.py   # 按原文行数从大到小排序
```

建议顺序：

1. **在线构建章节**（`060.在线构建`）—— 8 篇，与已完成的触发器/开放接口直接互补，价值最高；
2. **用户&权限**（含 OAuth2 六个渠道页）—— 17 篇，与已完成的认证管理页成组；
3. **资产管理剩余**（机器详情、缓存、系统配置、自由脚本、SSH 监控、Swarm、FTP、共享仓库）—— 13 篇；
4. **节点&项目剩余 6 篇 + 工作空间&集群 6 篇**；
5. **备份 / 升级 / 迁移** —— 12 篇；
6. **FAQ 细分页 7 篇、自述序言 7 篇、AI 运维 1 篇**；
7. **实践案例 42 篇 + 支持 20 篇** —— 最后做，或明确不纳入英文站。

单篇译法已经稳定（见 `EN-DOCS-PLAN.md` 附录 A–BL 记录的所有取舍），新人可照做；附录 BL 还记录了并行分工的规格文件做法（`.shots/en-translate-spec.md`）。

### 5.2 截图：608 张

**卡点不是工具，是 steps**。`shot-manifest/en/doc-*.json` 里 419 条中只有 46 条写好了可执行步骤，其余是：

```json
"steps": ["TODO: 打开 /node/list，指定要展示的面板/弹窗/状态"]
```

`capture.mjs` 会主动跳过含 TODO 的条目（避免截出与同路由其他图完全相同的画面）。

推进方式：

1. 启动英文实例：`bash script/shots/start-shots-server.sh`（`JPOM_LANG=en-US`）；
2. 逐条把 TODO 换成真实步骤（`clickText:` / `clickNth:` / `fill:` / `wait:` / `scroll:`）；
3. 跑：`node script/shots/capture.mjs --base http://127.0.0.1:2122 --manifest shot-manifest/en --session .shots/run/en-session.json --user jpom --pwd <pwd>`；
4. 抽查产物并登记到 `shot-manifest`。

已实测：管线端到端可用（`/node/list` 截图成功，英文界面确认）。

### 5.3 工作保护

```bash
bash script/shots/backup-en-work.sh          # 快照到 .shots/backup（被 gitignore，stash 不会收走）
bash script/shots/backup-en-work.sh restore  # 一键恢复
```

> 本项目遭遇过一次 `git stash --include-untracked` 把所有在办工作收走（发版窗口的常规操作）。文件在 stash 里，用 `git archive` 恢复了。**建议每个里程碑 commit 到独立分支**，或在提交前先跑一次备份。

---

## 6. 交付物清单

| 类型 | 路径 |
| --- | --- |
| 英文正文 | `docs/en/**/*.md`（93 篇） |
| 英文图片 | `docs/.vuepress/public/images-en/`（105 张） |
| 英文导航 | `docs/.vuepress/common/nav.en.ts` |
| 站点配置 | `docs/.vuepress/config.ts`、`config/seo.ts` |
| 门禁脚本 | `script/check-docs-en.py`、`check-docs-site.py`、`check-terms.mjs`、`inject-hreflang.mjs` |
| 截图管线 | `script/shots/*`、`shot-manifest/en/*` |
| 备份工具 | `script/shots/backup-en-work.sh` |
| CI | `.github/workflows/docs-en-check.yml` |
| 术语与排期 | `i18n/glossary-en.md`、`i18n/menus-en.md`、`i18n/translation-backlog.md` |
| 完整过程记录 | `EN-DOCS-PLAN.md`（附录 A–BI） |

---

## 7. 上线检查清单

- [x] `npm run check:all` 全绿
- [x] `dist/en` 页数与 `docs/en` 源文件数一致
- [x] 中文产物页数与改动前一致（284）
- [x] 每个页面含三条 `hreflang`
- [x] `dist/images-en` 与源目录图片数一致
- [x] 语言切换器在任意页面可用
- [ ] Cloudflare / CDN 缓存规则确认（`/en/*` 不额外缓存 HTML 长于中文站）
- [ ] Search Console 提交 `/en/` sitemap
- [ ] 上线后抽查 5 个英文页的中文侧链接未 404
