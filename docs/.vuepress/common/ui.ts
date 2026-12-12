/**
 * 主题内固定文案（中/英）
 *
 * 背景：vdoing 主题把「目录」「最近更新」「阅读全文」等文案硬编码在组件模板里。
 * 为了英文站不出现中文，这里维护一份按语言分组的文案表：
 *   - 中文站：themeConfig.ui = zhUi
 *   - 英文站：themeConfig.locales['/en/'].ui = enUi
 * 主题侧（已通过 patches/ 的 patch 支持）在 mixins/posts.js 里提供 `ui` 计算属性，
 * 组件模板统一用 `ui.xxx` 渲染，并带中文兜底。
 *
 * 加新文案的步骤：两处都加同名 key，再在组件模板里引用 ui.key。
 */
export interface UiText {
  [key: string]: string;
}

export const zhUi: UiText = {
  // 右侧目录 / 侧边栏按钮
  toc: "目录",
  // 悬浮按钮
  backToTop: "返回顶部",
  goToComment: "去评论",
  themeMode: "主题模式",
  modeAuto: "跟随系统",
  modeLight: "浅色模式",
  modeDark: "深色模式",
  modeRead: "阅读模式",
  // 文章信息
  home: "首页",
  category: "分类",
  tags: "标签",
  author: "作者",
  createdAt: "创建时间",
  // 首页侧栏
  allCategories: "全部分类",
  articleCategories: "文章分类",
  allTags: "全部标签",
  hotTags: "热门标签",
  moreSpace: "更多 ...",
  moreTight: "更多...",
  // 文章页底部
  recentlyUpdated: "最近更新",
  moreArticles: "更多文章>",
  readMore: "阅读全文",
  // 页脚
  siteTheme: "本站主题",
  // 分页器
  prevPage: "上一页",
  nextPage: "下一页",
  prevTwo: "上两页",
  nextTwo: "下两页",
  // 归档页
  totalArticles: "总共",
  articleUnit: "篇文章",
  yearUnit: "篇",
  // 文章页信息（PageInfo 组件注入）
  pageViews: "本文浏览量",
  words: "文章字数",
  readTime: "预阅读时长",
  loading: "正在获取...",
};

export const enUi: UiText = {
  toc: "On this page",
  backToTop: "Back to top",
  goToComment: "Go to comments",
  themeMode: "Theme",
  modeAuto: "System",
  modeLight: "Light",
  modeDark: "Dark",
  modeRead: "Reading",
  home: "Home",
  category: "Category",
  tags: "Tags",
  author: "Author",
  createdAt: "Created",
  allCategories: "All categories",
  articleCategories: "Categories",
  allTags: "All tags",
  hotTags: "Popular tags",
  moreSpace: "More ...",
  moreTight: "More...",
  recentlyUpdated: "Recently updated",
  moreArticles: "All docs >",
  readMore: "Read more",
  siteTheme: "Site theme",
  prevPage: "Previous page",
  nextPage: "Next page",
  prevTwo: "Previous two pages",
  nextTwo: "Next two pages",
  totalArticles: "Total",
  articleUnit: "articles",
  yearUnit: "posts",
  pageViews: "Page views",
  words: "Word count",
  readTime: "Estimated reading time",
  loading: "Loading...",
};

export default { zhUi, enUi };
