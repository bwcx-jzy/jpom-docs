/**
 * English navigation (/en/).
 *
 * 与中文站 strict 对齐（见 `common/nav.ts`）：
 *   中文 7 个一级菜单 ↔ 英文 7 个一级菜单，顺序、emoji、语义一一对应，
 *   这样两种语言在 1280px 及以下的笔记本屏幕上宽度基本一致，不会再向右溢出。
 *
 * 约束（改之前先读）：
 * 1. **一级菜单最多 7 个、标签控制在 2 个单词以内**；英文标签天生比中文长，
 *    超过 7 个或标签过长会挤掉右侧的语言切换（1280px 下溢出）。
 * 2. 所有 link 以 /en/ 开头，permalink 严格等于「/en」+ 中文页 permalink，
 *    这样 vdoing 内建语言切换（currentLink.replace(localePath)）零配置可跳转；
 *    门禁脚本 check-docs-en.py 的 E7 会校验每个站内链接都有对应英文页。
 * 3. 导航只放「入口页」，深层页面交给各章节的自动侧边栏 + 菜单地图，
 *    避免下拉菜单过长（与中文站一致）。
 * 4. 英文站没有归档/分类/标签页（vdoing 只在根目录生成一份），
 *    因此不要在这里链到 /archives/、/categories/、/tags/。
 */
export default [
  {
    text: "🚀 Quick start",
    link: "/en/pages/quickstart/",
    items: [
      {
        text: "First steps",
        items: [
          { text: "10-minute quick start", link: "/en/pages/quickstart/" },
          { text: "Menu map & path cheat sheet", link: "/en/pages/menu-map/" },
          { text: "Online demo (no install)", link: "/en/pages/2e4ffc/" },
        ],
      },
      {
        text: "Common tasks",
        items: [
          { text: "Node projects: create & start/stop", link: "/en/pages/b3e508/" },
          { text: "Node scripts: scheduled jobs", link: "/en/pages/8a95bf/" },
          { text: "Node distribution: multi-node release", link: "/en/pages/e35370/" },
          { text: "Log search: centralized logs", link: "/en/pages/c5cbe6/" },
          { text: "Online build: from repo to release", link: "/en/pages/build-guide/" },
          { text: "Monitoring & alerts", link: "/en/pages/monitor-guide/" },
          { text: "Release commands & failure judgement", link: "/en/pages/release-exit-code/" },
        ],
      },
    ],
  },
  {
    text: "📖 Install",
    link: "/en/pages/install/",
    items: [
      {
        text: "Install",
        items: [
          { text: "Installation overview", link: "/en/pages/install/" },
          { text: "One-click install (Linux)", link: "/en/pages/fe28e9/" },
          { text: "Download & install", link: "/en/pages/db3065/" },
          { text: "Container installation", link: "/en/pages/820286/" },
          { text: "Docker Compose installation", link: "/en/pages/a06a94/" },
          { text: "Install as a service", link: "/en/pages/929085/" },
          { text: "Build from source", link: "/en/pages/e6e8bf/" },
          { text: "Auxiliary install (JDK/Maven/Node)", link: "/en/pages/feb7c1/" },
        ],
      },
      {
        text: "Platforms & access",
        items: [
          { text: "Accessing the server", link: "/en/pages/892df7/" },
          { text: "Initializing the server", link: "/en/pages/269bdc/" },
          { text: "Windows installation", link: "/en/pages/a13d8d/" },
          { text: "Baota panel deployment", link: "/en/pages/40765e/" },
          { text: "Nginx reverse proxy", link: "/en/pages/FQA/nginx-conf" },
        ],
      },
      {
        text: "Upgrading",
        items: [
          { text: "Upgrading the version", link: "/en/pages/FQA/upgrade/" },
          { text: "v2.11.x → v2.12.x", link: "/en/pages/upgrade/2.11.x-to-2.12.x/" },
          { text: "v2.10.x → v2.11.x", link: "/en/pages/upgrade/2.10.x-to-2.11.x/" },
          { text: "v2.9.x → v2.10.x", link: "/en/pages/upgrade/2.9.x-to-2.10.x/" },
          { text: "v2.8.x → v2.9.x", link: "/en/pages/upgrade/2.8.x-to-2.9.x/" },
          { text: "v2.11.16.1 → v2.11.16.2", link: "/en/pages/upgrade/2.11.16.1-to-2.11.16.2/" },
        ],
      },
      {
        text: "Browse docs",
        items: [
          { text: "Categories", link: "/en/categories/" },
          { text: "Tags", link: "/en/tags/" },
          { text: "All pages", link: "/en/archives/" },
        ],
      },
      {
        text: "Migration & backup",
        items: [
          { text: "Choosing a migration method", link: "/en/pages/4d2ebc/" },
          { text: "Migrate to MySQL", link: "/en/pages/db/4cfb46/" },
          { text: "Migrate to MariaDB", link: "/en/pages/db/5622b5/" },
          { text: "Migrate to PostgreSQL", link: "/en/pages/db/e59f84/" },
          { text: "Backing up data", link: "/en/pages/2026d1/" },
          { text: "Restoring & importing data", link: "/en/pages/643951/" },
        ],
      },
    ],
  },
  {
    text: "🔥 Case studies",
    link: "/en/pages/practice/",
    items: [
      { text: "Case studies catalogue", link: "/en/pages/practice/catalogue/" },
      {
        text: "Deploy & operate",
        items: [
          { text: "One-click installation walkthrough", link: "/en/pages/practice/15b7a2/" },
          { text: "Docker container installation", link: "/en/pages/practice/c846d3/" },
          { text: "Offline installation", link: "/en/pages/practice/af288b/" },
          { text: "Installing & using Jpom for operations", link: "/en/pages/practice/4f8e47/" },
        ],
      },
      {
        text: "Build pipelines",
        items: [
          { text: "Auto build after a Gitee push", link: "/en/pages/practice/gitee-webhook-trigger-build/" },
          { text: "Auto build after a GitLab push", link: "/en/pages/practice/gitlab-webhook-trigger-build/" },
          { text: "Build a Vue project & release to a node", link: "/en/pages/practice/build-node-release/" },
          { text: "Build a Java project & release over SSH", link: "/en/pages/practice/build-java-ssh-release/" },
          { text: "Build a Docker image online", link: "/en/pages/practice/d4a57d/" },
          { text: "Build Jpom with Jpom", link: "/en/pages/practice/build-jpom/" },
        ],
      },
      {
        text: "Management recipes",
        items: [
          { text: "DSL for Nginx", link: "/en/pages/practice/dc2837/" },
          { text: "DSL for Tomcat", link: "/en/pages/practice/dc2836/" },
          { text: "DSL for Elasticsearch", link: "/en/pages/practice/8017a2/" },
          { text: "Certificate management on the server", link: "/en/pages/practice/jpom-server-cert-manage/" },
          { text: "Scheduled MySQL backup in Docker", link: "/en/pages/practice/node-script-backup-docker-mysql/" },
        ],
      },
    ],
  },
  {
    text: "💡 DSL",
    link: "/en/pages/FQA/DSL/",
    items: [
      {
        text: "DSL basics",
        items: [
          { text: "What DSL is and what it can do", link: "/en/pages/FQA/DSL/" },
          { text: "Configuration reference (YAML)", link: "/en/pages/dsl-config/" },
          { text: "Project structure & field examples", link: "/en/pages/dsl-structure/" },
          { text: "Troubleshooting", link: "/en/pages/9c85bc/" },
        ],
      },
      {
        text: "Examples",
        items: [
          { text: "Manage a Java project (JDK versions)", link: "/en/pages/519020/" },
          { text: "Manage a Python project", link: "/en/pages/eb9c6e/" },
          { text: "Container build with DSL", link: "/en/pages/5020f7/" },
        ],
      },
    ],
  },
  {
    text: "❓ FAQ",
    link: "/en/pages/FQA/",
    items: [
      {
        text: "Questions",
        items: [
          { text: "FAQ overview", link: "/en/pages/FQA/" },
          { text: "More questions", link: "/en/pages/FQA/fa9335/" },
          { text: "Asking questions the smart way", link: "/en/pages/FQA/how-to-ask-questions-the-smart-way/" },
          { text: "Glossary", link: "/en/pages/FQA/proper-noun/" },
        ],
      },
      {
        text: "Troubleshooting",
        items: [
          { text: "Startup failures", link: "/en/pages/FQA/a1e454/" },
          { text: "Cannot access the console", link: "/en/pages/FQA/ba6ff8/" },
          { text: "Server-side errors", link: "/en/pages/FQA/d0b0c3/" },
          { text: "Changing the configuration", link: "/en/pages/FQA/98500f/" },
          { text: "Project file backup", link: "/en/pages/FQA/project-file-backup/" },
          { text: "Maven private repositories", link: "/en/pages/FQA/maven-conf/" },
          { text: "Account problems", link: "/en/pages/FQA/839836/" },
        ],
      },
      {
        text: "About the project",
        items: [
          { text: "About Jpom", link: "/en/pages/readme/" },
          { text: "About the documentation", link: "/en/pages/ac6961/" },
          { text: "Command reference", link: "/en/pages/0171cb/" },
          { text: "Artifact directories", link: "/en/pages/d05224/" },
          { text: "Reporting bugs effectively", link: "/en/pages/0facbd/" },
        ],
      },
    ],
  },
  {
    text: "💖 Community",
    link: "/en/pages/shop/",
    items: [
      {
        text: "Support the project",
        items: [
          { text: "🙏 Personal appreciation", link: "/en/pages/praise/" },
          { text: "📑 Appreciation overview", link: "/en/pages/praise/publicity/" },
          { text: "🎁 Exclusive souvenirs", link: "/en/pages/souvenir/" },
          { text: "🤖 AI subscription top-up", link: "/en/pages/aishop/" },
          { text: "💬 Join the community", link: "/en/pages/praise/join/" },
        ],
      },
      {
        text: "Contribute",
        items: [
          { text: "💪🏻 How to contribute", link: "/en/pages/dc18b8/" },
          { text: "👥 Contributors", link: "/en/pages/praise/friends/" },
          { text: "🚩 Our users", link: "/en/pages/user/" },
          { text: "🤝 Enterprise services", link: "/en/pages/enterprise-service/" },
        ],
      },
      {
        text: "Repositories",
        items: [
          { text: "Gitee", link: "https://gitee.com/dromara/Jpom" },
          { text: "GitHub", link: "https://github.com/dromara/Jpom" },
          { text: "Gitcode", link: "https://gitcode.com/dromara/Jpom/" },
        ],
      },
    ],
  },
  {
    text: "📣 Updates",
    link: "/en/pages/changelog/new/",
    items: [
      {
        text: "Announcements",
        items: [
          { text: "🛡️ Security advisories", link: "/en/pages/security/" },
          { text: "2.11.13 security advisory", link: "/en/pages/security/2.11.13/" },
          { text: "📢 Project maintenance status", link: "/en/pages/project-suspended/" },
        ],
      },
      {
        text: "Release notes",
        items: [
          { text: "Stable releases (2.11.x)", link: "/en/pages/changelog/new/" },
          { text: "Beta releases (2.11.x)", link: "/en/pages/changelog/new-beta/" },
          { text: "MCP Server changelog", link: "/en/pages/mcp-changelog/" },
          { text: "2.10.x release notes", link: "/en/pages/9b918a/" },
        ],
      },
      {
        text: "Downloads",
        items: [
          { text: "Stable downloads (2.11.x)", link: "/en/pages/all-downloads/" },
          { text: "Beta downloads (2.11.x)", link: "/en/pages/all-beta-downloads/" },
          { text: "2.10.x stable downloads", link: "/en/pages/downloads/508e7f/" },
        ],
      },
    ],
  },
];
