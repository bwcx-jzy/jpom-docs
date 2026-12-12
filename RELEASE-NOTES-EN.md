# 英文站 /en/ 交付说明

> 编制：2026-12-12 ｜ 适用：Jpom 文档站（VuePress 1.9.5 + vdoing 1.12.9）
> 本文面向维护者：说明**现在能上线什么、还差什么、差距怎么补**。全部数据为本机实测。

---

## 1. 一句话结论

**英文站可以上线**：导航完整、双语切换可用、SEO 互通、门禁已进 CI、中文站零回归。
**正文已经等价**：252/252（100%）。**差的是截图**：45/653（6.9%）。

---

## 2. 现在能交付什么

| 能力 | 状态 | 证据 |
| --- | --- | --- |
| `/en/` 可访问且为英文 | ✅ | `dist/en` 256 页，`<html lang="en-US">` |
| 双语导航与侧栏 | ✅ | `nav.en.ts` 147 个站内链接，主题内置语言切换器 |
| 中英文 SEO 互通 | ✅ | 每个页面注入 `hreflang` zh-CN / en-US / x-default |
| 中文站零回归 | ✅ | 中文 `.md` **零改动**；中文产物 284 页；中文页标题未被覆盖 |
| 源码门禁 | ✅ | `check-docs-en.py` E1–E8 全通过 |
| 站点门禁 | ✅ | `check-docs-site.py` S0–S3 全通过 |
| CI 接入 | ✅ | `.github/workflows/docs-en-check.yml`，4 步 |
| 构建 | ✅ | 544 个 URL，`npm run lbuild`（内含 hreflang 注入） |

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
| 当前版本正文 | **252 篇** | 252 篇 | **100%** |
| 界面截图（正式） | **45 张** | 653 张 | **6.9%** |
| 截图管线 | 419 条 manifest 中 **46 条可执行** | 419 | 11.0% |

口径说明：252 = `docs/` 下所有 `.md`，排除 `docs/en`、`.vuepress`、`@pages`、`_posts`、历史版本文档、旧版本更新日志。

### 3.1 正文分布（100%）

| 章节 | 篇数 |
| --- | --- |
| 章节 | 篇数 | 章节 | 篇数 |
| --- | --- | --- | --- |
| 实践案例（解决方案 / 在线构建 / Docker / 项目管理 / 监控 / 脚本 / SSH / 日常） | 40 | 备份 / 升级 / 迁移 | 20 |
| 支持（赞赏 / 周边 / 贡献 / 企业服务 / 社群） | 20 | 资产（机器 / SSH / FTP / Docker / 共享仓库） | 19 |
| 用户&权限（含 OAuth2 七个渠道页） | 18 | 安装使用（一键 / 容器 / Windows / Nginx / 宝塔） | 13 |
| 更新日志 / 下载 / 安全公告 | 13 | FAQ（账号 / 构建 / 启动 / 访问 / 报错 / 改配置 / maven） | 12 |
| 在线构建（含流水线） | 10 | 节点&项目（逻辑节点 / 控制台 / 文件 / 分发 / 反向隧道） | 9 |
| 触发器 / SSH 运维 / DSL / 工作空间 | 各 7 | 推广文章 | 6 |
| 关于项目 / 文件中心 | 各 6 | Docker 运维 / Go 插件端 / 配置管理 | 各 5 |
| 监控 / 工具 / 快速上手 | 各 4 | FTP 运维 | 3 |
| AI 运维 / 演示系统 | 各 1 | 英文站自有页（首页 / 目录页 / 404） | 3 |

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

### 5.1 正文：已完成（252/252）

```bash
python3 script/gen-translation-backlog.py   # 输出 total 252 | done 252 | todo 0
```

新增或修改英文页时，照 `EN-DOCS-PLAN.md` 附录 A–BM 记录的口径做即可；并行分工的规格文件在 `.shots/en-translate-spec.md`（已 gitignore），里面固定了 front matter 形状、零 CJK 门禁、禁用译法、菜单权威来源和 YAML 冒号规则。

维护规则（三条，都是踩过坑才写下的）：

1. **中文新增一页，英文要跟着补**：permalink 直接抄中文页 front matter，不要自己编；
2. **改完跑 `npm run check:all`**：E1–E8 + S0–S3，全绿再提交；
3. **构建内存**：`package.json` 的 `--max_old_space_size` 已从 4096 提到 8192，页面继续增长时先看这里。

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
| 英文正文 | `docs/en/**/*.md`（256 篇） |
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
