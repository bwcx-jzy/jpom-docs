import { penName, footerTitle } from "./info";

interface Footer {
  createYear: number; // 博客创建年份
  copyrightInfo: string; // 博客版权信息，支持 a 标签
}

/**
 * 页脚文案（中/英各一份）
 *
 * 中文站：themeConfig.footer = zhFooter
 * 英文站：themeConfig.locales['/en/'].footer = enFooter
 * 主题侧（patches/ 的 patch）Footer.vue 优先读 $themeLocaleConfig.footer。
 *
 * 注意：站点内其他语言（含访问量、备案号）必须逐语言给出，
 * 否则 Footer.vue 会回退到 $themeConfig.footer（即中文那份）。
 */
export const zhFooter: Footer = {
  // 页脚信息
  createYear: 2019,
  copyrightInfo:
    " | " +
    penName +
    footerTitle +
    // " | " +
    '<p><a href="/pages/user/">我们用户</a> | <a href="/pages/praise/friends/">贡献者们</a> | <a href="/pages/souvenir/">专属纪念品</a> | <a href="/pages/aishop/">AI 订阅代充</a></p>'
    +
    "<span id='busuanzi_container_site_pv'>本站访问量：<span id='busuanzi_value_site_pv'>-</span></span>" +
    " | " +
    ' <a href="http://beian.miit.gov.cn/" target="_blank">京ICP备17044819号</a>',
};

/**
 * 英文站页脚
 *
 * - 站内链接必须是 /en/pages/... （英文站没有归档/分类页，也没有中文页的副本）
 * - 备案号是法定编号，保持原文，只在前面加英文说明
 */
export const enFooter: Footer = {
  createYear: 2019,
  copyrightInfo:
    " | " +
    "Jpom open-source project" +
    '<p><a href="/en/pages/user/">Our users</a> | <a href="/en/pages/praise/friends/">Contributors</a> | <a href="/en/pages/souvenir/">Souvenirs</a> | <a href="/en/pages/aishop/">AI subscription top-up</a></p>'
    +
    "<span id='busuanzi_container_site_pv'>Site visits: <span id='busuanzi_value_site_pv'>-</span></span>" +
    " | " +
    ' <a href="http://beian.miit.gov.cn/" target="_blank">ICP license 京ICP备17044819号</a>',
};

export default zhFooter;
