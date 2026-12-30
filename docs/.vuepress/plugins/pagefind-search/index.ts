import path from "path";

/**
 * Pagefind 搜索框：覆盖主题 Navbar 使用的 @SearchBox 别名。
 * 搜索索引由构建后步骤 `npm run pagefind` 生成到 dist/pagefind。
 */
export default () => ({
  alias: {
    "@SearchBox": path.resolve(__dirname, "SearchBox.vue"),
  },
});
