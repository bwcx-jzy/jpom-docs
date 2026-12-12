import { defineConfig4CustomTheme } from "vuepress/config";

import plugins from "./config/plugins";
import head from "./config/head";
import themeConfig from "./config/themeConfig";
import { penName, title } from "./common/info";
import navZh from "./common/nav";
import navEn from "./common/nav.en";
import { zhUi, enUi } from "./common/ui";
import { zhFooter, enFooter } from "./common/footer";
import htmlModules, { htmlModulesEn } from "./config/htmlModules";
import webpack from "webpack"

export default defineConfig4CustomTheme({
  theme: "vdoing", // 使用npm包主题
  // 如果使用 locales 的 title 和 description，则下方的 title 和 description 失效
  // title: penName + title,
  // description: 'Young Kbt个人博客, VuePress搭建, 使用了 Vdoing 主题, 学习Java, Web, 框架, 微服务, 工具, 前端等相关知识, 记录生活和技术路程, 同时分享编程技巧。',
  // lang: "zh-CN",
  // base: "/", // 格式：'/<仓库名>/'， 默认'/'

  port: 2216,
  markdown: {
    lineNumbers: true, // 显示代码块的行号
    extractHeaders: ["h2", "h3", "h4"], // 支持 h2、h3、h4 标题
    plugins: [
      'image-lazy-loading'
    ]
  },
  // 多语言支持：/ 为中文站，/en/ 为英文站
  // 英文页 permalink 约定为「/en」+ 中文页 permalink（如 /pages/install/ -> /en/pages/install/），
  // 这样 vdoing 内建语言切换（currentLink.replace($localeConfig.path, path)）无需额外映射即可跳转。
  locales: {
    "/": {
      lang: "zh-CN",
      title: penName + title,
      description:
        "一款简而轻的低侵入式在线构建、自动部署、日常运维、项目监控开源软件",
    },
    "/en/": {
      lang: "en-US", // 将会被设置为 <html> 的 lang 属性
      title: "Jpom Documentation",
      description:
        "Jpom is a lightweight, low-intrusion open-source tool for online build, automated deployment, daily operations and project monitoring.",
    },
  },
  // 监听文件变化并重新构建
  extraWatchFiles: [".vuepress/config.ts"],
  dest: "dist",
  // 按语言覆盖主题配置：vdoing 组件读 $themeLocaleConfig（= themeConfig.locales[localePath]，
  // 只做单层取值、不与 themeConfig 合并），因此这里每个语言都要给全本语言会用到的字段。
  //   导航 nav / 页脚 footer / 主题固定文案 ui / 自定义 html 块 htmlModules /
  //   更新时间与编辑链接文案 lastUpdated、editLinkText / 底部「更多文章」跳转 updateBar
  themeConfig: {
    ...themeConfig,
    locales: {
      "/": {
        label: "简体中文",
        selectText: "选择语言",
        nav: navZh,
        lastUpdated: "更新时间",
        editLinkText: "帮助我们改善此文档",
        // 中文站没有英文归档页干扰，这里保持指向归档
        updateBar: { showToArticle: true, moreArticle: "/archives" },
        ui: zhUi,
        footer: zhFooter,
        htmlModules,
      },
      "/en/": {
        label: "English",
        selectText: "Languages",
        ariaLabel: "Select language",
        nav: navEn,
        lastUpdated: "Last updated",
        editLinkText: "Help us improve this page",
        // 英文站有独立的 /en/archives/ 归档页（docs/en/archives.md）
        updateBar: { showToArticle: true, moreArticle: "/en/archives/" },
        ui: enUi,
        footer: enFooter,
        htmlModules: htmlModulesEn,
      },
    },
  },
  head,
  plugins,
  configureWebpack: (config, isServer) => {
    if (!isServer) {
      config.plugins.push(
        new webpack.optimize.LimitChunkCountPlugin({
          maxChunks: 10, // 来限制 chunk 的最大数量
        }),
        // new webpack.optimize.MinChunkSizePlugin({
        //   minChunkSize: 1048576 // 1mb
        // })
      );
    }
  },
});
