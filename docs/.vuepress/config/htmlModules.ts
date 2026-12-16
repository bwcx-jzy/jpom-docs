// 通过 config/themeConfig.ts 的 htmlModules 字段注入页面
// 中英各一份：英文站用 locales['/en/'].htmlModules，避免首页侧栏出现中文社群文案。
// 当前投放：自家站点 AiShop（https://aishop.amail.win/ ）
//   - sidebarT 所有文档页左侧边栏顶部（赞助商广告位，原 5 个赞助商轮播已下架，现在只放 AiShop 一张卡）
//   - 首页广告位在 docs/index.md、docs/en/index.md 的 .aishop-banner 横幅里：
//     首页右侧栏被 index.md 自己的 .main-right{display: none} 关掉了，homeSidebarB 不会渲染，
//     所以首页投放放在横幅上；哪天恢复右侧栏，可把首页卡片挪回 homeSidebarB。
// 样式在 styles/ad.styl（由 styles/index.styl 通过 @require 引进来），改文案时中英两份同步改。

import { VdoingThemeConfig } from "vuepress-theme-vdoing/types";
/** 插入自定义html模块 (可用于插入广告模块等)
 * {
 *   homeSidebarB: htmlString, 首页侧边栏底部
 *
 *   sidebarT: htmlString, 所有左侧边栏顶部
 *   sidebarB: htmlString, 所有左侧边栏底部
 *   pageT: htmlString, 页面顶部
 *   pageB: htmlString, 页面底部
 *   pageTshowMode: string, 页面顶部-显示方式：未配置默认所有页面；'article' => 仅文章页①； 'custom' => 仅自定义页①
 *   pageBshowMode: string, 页面底部-显示方式：未配置默认所有页面；'article' => 仅文章页①； 'custom' => 仅自定义页①
 *
 *   windowLB: htmlString, 全局窗口左下角②
 *   windowRB: htmlString, 全局窗口右下角②
 * }
 *
 * ①注：在.md文件front matter配置`article: false`的页面是自定义页，未配置的默认是文章页（首页除外）。
 * ②注：windowLB 和 windowRB：1.展示区块宽高最大是200*200px。2.请给自定义元素定一个不超过200px的固定宽高。3.在屏宽小于960px时无论如何都不会显示。
 */

// 文档页左侧边栏顶部：AiShop 投放卡（中文）
const sidebarAdZh = `
  <div class="aishop-ad-wrap">
    <a class="aishop-ad" href="https://aishop.amail.win/" target="_blank" rel="noopener nofollow">
      <span class="aishop-ad-head"><span class="aishop-ad-tag">赞助商广告</span><span class="aishop-ad-brand"><span class="aishop-ad-mark">A</span>AiShop · AI 订阅充值</span></span>
      <span class="aishop-ad-title">ChatGPT Plus / Pro 直充</span>
      <span class="aishop-ad-desc">支付宝 / 微信付款，秒发卡密 <span class="aishop-ad-cta">去看看 →</span></span>
    </a>
    <button type="button" class="aishop-ad-close" aria-label="关闭广告" onclick="this.closest('.aishop-ad-wrap').remove()">收</button>
  </div>`;

// 文档页左侧边栏顶部：AiShop 投放卡（英文）
const sidebarAdEn = `
  <div class="aishop-ad-wrap">
    <a class="aishop-ad" href="https://aishop.amail.win/" target="_blank" rel="noopener nofollow">
      <span class="aishop-ad-head"><span class="aishop-ad-tag">Sponsored</span><span class="aishop-ad-brand"><span class="aishop-ad-mark">A</span>AiShop · AI Subscriptions</span></span>
      <span class="aishop-ad-title">ChatGPT Plus / Pro top-up</span>
      <span class="aishop-ad-desc">Alipay / WeChat payment, card code issued instantly <span class="aishop-ad-cta">View site →</span></span>
    </a>
    <button type="button" class="aishop-ad-close" aria-label="Close ad" onclick="this.closest('.aishop-ad-wrap').remove()">×</button>
  </div>`;

const lcayunAdZh = `
  <div class="aishop-ad-wrap">
    <a class="aishop-ad" href="https://www.lcayun.com/?utm_source=jpom&utm_medium=referral&utm_campaign=jpom_docs" target="_blank" rel="noopener nofollow">
      <span class="aishop-ad-head"><span class="aishop-ad-tag">赞助商广告</span><span class="aishop-ad-brand"><img class="aishop-ad-logo" src="/images/friends/ad/lcayun-logo.png" alt="莱卡云">莱卡云</span></span>
      <span class="aishop-ad-title">用云服务器部署 Jpom</span>
      <span class="aishop-ad-desc">香港、日本、新加坡等多地区可选，按需配置云服务器。 <span class="aishop-ad-cta">去看看 →</span></span>
    </a>
    <button type="button" class="aishop-ad-close" aria-label="关闭广告" onclick="this.closest('.aishop-ad-wrap').remove()">收</button>
  </div>`;

const lcayunAdEn = `
  <div class="aishop-ad-wrap">
    <a class="aishop-ad" href="https://www.lcayun.com/?utm_source=jpom&utm_medium=referral&utm_campaign=jpom_docs" target="_blank" rel="noopener nofollow">
      <span class="aishop-ad-head"><span class="aishop-ad-tag">Sponsored</span><span class="aishop-ad-brand"><img class="aishop-ad-logo" src="/images/friends/ad/lcayun-logo.png" alt="Lcayun">Lcayun</span></span>
      <span class="aishop-ad-title">Deploy Jpom on cloud servers</span>
      <span class="aishop-ad-desc">Hong Kong, Japan, Singapore and more; cloud servers on demand. <span class="aishop-ad-cta">View site →</span></span>
    </a>
    <button type="button" class="aishop-ad-close" aria-label="Close ad" onclick="this.closest('.aishop-ad-wrap').remove()">×</button>
  </div>`;

const htmlModule: VdoingThemeConfig["htmlModules"] = {
  sidebarT: lcayunAdZh + sidebarAdZh,
  homeSidebarB: `<div style="padding: 0.95rem">
         <p style="
           color: var(--textColor);
           opacity: 0.9;
           font-size: 20px;
           font-weight: bold;
           margin: 0 0 8px 0;
         ">社区讨论</p>
         <img  loading="lazy" src="/images/wx_qrcode2.png"  style="width:100%;" />
         添加小助手：备注 <b>Jpom</b> 进群
        </div>`,
  // 万维广告
  pageT: `
  <div class="wwads-cn wwads-horizontal page-wwads" data-id="188" style="display: flex !important"></div>
  `,
  //
  pageB: `

  `,
  windowRB: `
<!--  <div class="custom-block danger"><p class="custom-block-title">系统公告</p> <p>近期我们下载中心受到持续的恶意刷流量，给我们的长期运营带来了很大的挑战。我们已经将下载中心迁移至 cloudflare，部分网络环境下使用可能不便还请谅解。</p>-->
<!--  <p><a href="/pages/malice-fraudulent/" target="_blank">点击查看详情</a></p>-->
<!--  </div>-->
  `,
};

export const htmlModulesEn: VdoingThemeConfig["htmlModules"] = {
  sidebarT: lcayunAdEn + sidebarAdEn,
  homeSidebarB: `<div style="padding: 0.95rem">
         <p style="
           color: var(--textColor);
           opacity: 0.9;
           font-size: 20px;
           font-weight: bold;
           margin: 0 0 8px 0;
         ">Community</p>
         <img  loading="lazy" src="/images/wx_qrcode2.png"  style="width:100%;" />
         Add the assistant on WeChat and mention <b>Jpom</b> to join the group
        </div>`,
  pageT: htmlModule.pageT,
  pageB: htmlModule.pageB,
  windowRB: htmlModule.windowRB,
};

export default htmlModule;
