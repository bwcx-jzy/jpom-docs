# 主题固定文案与中英文一致性（维护说明）

英文站 `/en/` 上线后，正文由 `docs/en/**` 负责，但页面上还有一层**主题自带的固定文案**
（导航、页脚、目录、最近更新、更新时间、主题模式……）。这些文案 vdoing 原本硬编码中文，
本仓库用「配置 + 最小补丁」两层解决，本文是维护入口。

## 1. 文案放哪里

| 位置 | 管什么 | 谁读 |
| --- | --- | --- |
| `docs/.vuepress/common/ui.ts` | 主题内固定文案（目录 / 最近更新 / 更多文章 / 阅读全文 / 主题模式名……） | 主题补丁里的 `ui` 计算属性 |
| `docs/.vuepress/common/footer.ts` | 页脚两份：`zhFooter`（中文站）、`enFooter`（英文站，链接全部 `/en/pages/...`） | 主题 `Footer.vue` 读 `$themeLocaleConfig.footer` |
| `docs/.vuepress/config/htmlModules.ts` | 首页侧栏自定义 HTML：`htmlModules`（中文「社区讨论」）、`htmlModulesEn`（英文 Community） | `Home.vue` / `Page.vue` / `Layout.vue` |
| `docs/.vuepress/config.ts` → `themeConfig.locales` | 按语言给 `nav` / `lastUpdated` / `editLinkText` / `ui` / `footer` / `htmlModules` / `updateBar` | VuePress 注入 `$themeLocaleConfig` |

**关键坑**：VuePress 的 `$themeLocaleConfig` 只是 `themeConfig.locales[localePath]` 的**单层取值**，
不会和顶层 `themeConfig` 合并。所以英文 locale 对象里必须把要用的字段（`ui`、`footer`、`htmlModules`……）
给全，否则组件会回退到中文那份。

## 2. 主题补丁 `patches/`

```
patches/vuepress-theme-vdoing+1.12.9.patch        # 主题组件：文案走 ui + 文章数据按语言过滤
patches/vuepress-plugin-one-click-copy+1.0.6.patch # 代码块「复制成功」提示按 <html lang> 切换
```

`npm i` 的 `postinstall: patch-package` 会自动打上。**这两个包在 `package.json` 里是精确版本（`1.12.9` / `1.0.6`）**，
仓库没有 lockfile（`package-lock.json` 已 gitignore），用 `^1.12.6` 这类范围一旦解析到新版本，
补丁名对不上、`npm i` 会直接失败或英文站悄悄退回中文。升级主题时必须同时重新生成补丁并改版本号。

补丁做两件事：

1. **文案可配置**：`mixins/posts.js` 里加 `ui` 计算属性
   （`$themeLocaleConfig.ui` > `$themeConfig.ui` > 中文兜底），
   组件模板把硬编码中文换成 `{{ ui.xxx }}` 或 `:title="ui.xxx"`。
   涉及 UpdateArticle / RightMenu / SidebarButton / Buttons / ArticleInfo / PostList /
   CategoriesBar / TagsBar / Footer / PageEdit / Pagination。
2. **文章数据按语言隔离**：`$filterPosts` 只保留当前 locale 的文章，
   于是英文站的「Recently updated」、分类、标签不会再混进中文文章（中文站同样只显示中文文章）。
   顺带把 `htmlModules` 改成读 `$themeLocaleConfig`，英文首页侧栏不再出现中文社群文案。

### 改完主题后怎么维护

```bash
# 1. 直接改 node_modules/vuepress-theme-vdoing/... 里的文件
# 2. 重新生成补丁（会把整个 package 的改动重新采集，文件名带当前版本号）
npx patch-package vuepress-theme-vdoing
npx patch-package vuepress-plugin-one-click-copy
# 3. 删掉旧版本号的补丁文件，避免两个补丁重复应用
# 4. npm run lbuild 验证
```

> 注意：`patch-package` 需要联网到临时目录安装同版本包做对比。离线环境下只能手写补丁，
> 用 `git apply --check` 校验后再提交。

## 3. 导航（中英一致）

* 两个语言各 7 个一级菜单，顺序与语义一一对应：
  快速上手 / 安装部署 / 实践案例 / DSL 说明 / 常见问题 / 社区支持 / 更新公告
  ↔ Quick start / Install / Case studies / DSL / FAQ / Community / Updates
* 英文标签天生更长、站点名 `Jpom Documentation` 也更宽，所以
  `docs/.vuepress/styles/index.styl` 里按 1440 / 1300 / 1200 三档收紧
  「站点名字号、搜索框宽度、菜单字号与间距」，保证 1024 ~ 1920 全程不溢出、不压住站点名。
* 英文导航里**不要**链 `/archives/`、`/categories/`、`/tags/`：vdoing 只在根目录生成一份中文页。
  门禁 `script/check-docs-en.py` 的 E7 会校验英文导航的每个站内链接都有对应英文页。

## 4. 英文站的归档 / 分类 / 标签页

中文站这 3 个页面由 vdoing 在根 locale 自动生成（`docs/@pages/{archives,categories,tags}Page.md`）。
英文站需要自己建一份，否则英文页上的 `#tag`、首页分类/标签点进去会落到中文页：

```
docs/en/tags.md        tagsPage: true        permalink: /tags/        sidebar: false
docs/en/categories.md  categoriesPage: true  permalink: /categories/  sidebar: false
docs/en/archives.md    archivesPage: true    permalink: /archives/    sidebar: false
```

要点：

* `article: false` 让它们不进文章列表；`sidebar: false` 让布局与中文站一致（英文站有结构化侧边栏，
  不写这一项会顶出一个章节侧栏）。
* 页面数据来自 `$categoriesAndTags` / `$sortPostsByDate`，已经被 `$filterPosts` 按语言过滤，
  所以英文页只会出现英文文章。
* 组件里的页面跳转统一走补丁新增的 `localePathOf(to)`（全局 mixin，全局方法），
  它会把 `/tags/?tag=x` 自动变成 `/en/tags/?tag=x`。**新增跳这类页面的链接时务必用它**，
  不要硬编码 `/tags/`。
* `script/check-docs-sync.py` 已把 `docs/@pages` 的 permalink 计入「中文侧存在」，
  否则这 3 个英文页会被误判成 Y2 孤儿页。需要同步文件计数时记得这条口径。

## 5. 现状与已知边界

* 英文站固定文案已全英文，仅剩两类合法的中文：
  * 语言切换里的「简体中文」（语言名按惯例用本地写法）；
  * 备案号 `京ICP备17044819号`（法定编号，只在前面加 `ICP license` 说明）。
* 英文站的归档/分类/标签页已补齐（`/en/archives/`、`/en/categories/`、`/en/tags/`），
  导航「Install → Browse docs」与文章页 `#tag`、首页分类/标签、以及「Recently updated → All docs」
  都落在英文页，不会再跳中文。
