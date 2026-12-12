import { defineConfig4CustomTheme } from "vuepress/config";

import plugins from "./config/plugins";
import head from "./config/head";
import themeConfig from "./config/themeConfig";
import { penName, title } from "./common/info";
import navZh from "./common/nav";
import navEn from "./common/nav.en";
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
  // 按语言覆盖导航：vdoing 的 NavLinks 读取 $themeLocaleConfig.nav，
  // 因此中英文各一份 nav 即可，无需改动主题源码。
  themeConfig: {
    ...themeConfig,
    locales: {
      "/": { label: "简体中文", selectText: "选择语言", nav: navZh },
      "/en/": { label: "English", selectText: "Languages", nav: navEn },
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
