/**
 * English navigation (/en/).
 *
 * 结构原则与中文站一致（见 `common/nav.ts`）：
 * 1. 一级菜单不超过 7 个，短标签，1280px 屏幕不横向溢出；
 * 2. 同类收进下拉分组；
 * 3. 所有 link 均以 /en/ 开头，permalink 严格等于「/en」+ 中文页 permalink，
 *    这样 vdoing 内建语言切换（currentLink.replace(localePath)）零配置可跳转。
 */
export default [
  {
    text: "🚀 Getting Started",
    link: "/en/pages/quickstart/",
    items: [
      {
        text: "First steps",
        items: [
          { text: "10-minute quick start", link: "/en/pages/quickstart/" },
          { text: "Menu map & path cheat sheet", link: "/en/pages/menu-map/" },
        ],
      },
      {
        text: "Try it first",
        items: [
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
        ],
      },
    ],
  },
  {
    text: "📖 Installation",
    link: "/en/pages/install/",
    items: [
      {
        text: "Install now",
        items: [
          { text: "One-click install", link: "/en/pages/fe28e9/" },
          { text: "Download & install", link: "/en/pages/db3065/" },
          { text: "Container install", link: "/en/pages/820286/" },
          { text: "Install as a service", link: "/en/pages/929085/" },
          { text: "Go agent (install / switch / upgrade)", link: "/en/pages/go-agent/install/" },
        ],
      },
      {
        text: "Major upgrades",
        items: [
          { text: "v2.10.X to v2.11.X", link: "/en/pages/upgrade/2.10.x-to-2.11.x/" },
          { text: "v2.9.X to v2.10.X", link: "/en/pages/upgrade/2.9.x-to-2.10.x/" },
          { text: "v2.8.X to v2.9.X", link: "/en/pages/upgrade/2.8.x-to-2.9.x/" },
        ],
      },
      {
        text: "Data migration",
        items: [
          { text: "Migrate to MySQL", link: "/en/pages/db/4cfb46/" },
          { text: "Migrate to MariaDB", link: "/en/pages/db/5622b5/" },
          { text: "Migrate to PostgreSQL", link: "/en/pages/db/e59f84/" },
        ],
      },
    ],
  },
  {
    text: "📦 Assets",
    link: "/en/pages/350118/",
    items: [
      {
        text: "Machine assets",
        items: [
          { text: "Asset overview", link: "/en/pages/350118/" },
          { text: "Machine assets", link: "/en/pages/350118/" },
          { text: "SSH assets", link: "/en/pages/d2df49/" },
          { text: "Script library", link: "/en/pages/b4b78d/" },
        ],
      },
      {
        text: "Other assets",
        items: [
          { text: "Docker assets", link: "/en/pages/4d0c1b/" },
          { text: "FTP assets", link: "/en/pages/ftp/add/" },
        ],
      },
    ],
  },
  {
    text: "⚙️ Nodes & Projects",
    link: "/en/pages/b3e508/",
    items: [
      {
        text: "Node management",
        items: [
          { text: "Nodes & projects", link: "/en/pages/b3e508/" },
          { text: "Workspaces & clusters", link: "/en/pages/workspace/d3f985/" },
          { text: "Users & permissions", link: "/en/pages/permissions/ca90a5/" },
        ],
      },
      {
        text: "Operations consoles",
        items: [
          { text: "SSH Console", link: "/en/pages/ssh-ops-overview/" },
          { text: "Docker Console", link: "/en/pages/docker-ops-overview/" },
          { text: "FTP Console", link: "/en/pages/ftp-ops-overview/" },
          { text: "File Center", link: "/en/pages/file/overview/" },
        ],
      },
      {
        text: "Configuration",
        items: [
          { text: "Grants (directories, suffixes, commands)", link: "/en/pages/b7e41c/" },
          { text: "Server system configuration", link: "/en/pages/config-system/" },
          { text: "Configuration directory (conf/)", link: "/en/pages/config-ext/" },
          { text: "Mail configuration (SMTP)", link: "/en/pages/config-mail/" },
          { text: "Authentication management (OAuth2)", link: "/en/pages/config-oauth/" },
          { text: "Backup & upgrade", link: "/en/pages/2026d1/" },
        ],
      },
      {
        text: "Monitoring & tools",
        items: [
          { text: "Monitoring overview", link: "/en/pages/monitor-overview/" },
          { text: "Project monitoring rules", link: "/en/pages/monitor-project/" },
          { text: "Monitor log", link: "/en/pages/monitor-log/" },
          { text: "Operation monitoring", link: "/en/pages/monitor-operate/" },
          { text: "Overview & asset summary", link: "/en/pages/tools-overview/" },
          { text: "Cron expression tool", link: "/en/pages/tools-cron/" },
          { text: "Network tools", link: "/en/pages/tools-network/" },
          { text: "About the system", link: "/en/pages/tools-about/" },
        ],
      },
    ],
  },
  {
    text: "🛠 Build",
    link: "/en/pages/build-guide/",
    items: [
      {
        text: "Online build",
        items: [
          { text: "Build guide", link: "/en/pages/build-guide/" },
          { text: "Build FAQ", link: "/en/pages/FQA/6a1f29/" },
        ],
      },
      {
        text: "Automation & API",
        items: [
          { text: "Triggers & OpenAPI overview", link: "/en/pages/trigger-overview/" },
          { text: "Trigger URLs & tokens", link: "/en/pages/trigger-token/" },
          { text: "OpenAPI: builds & pipelines", link: "/en/pages/openapi-build-pipeline/" },
          { text: "OpenAPI: scripts & commands", link: "/en/pages/openapi-scripts/" },
          { text: "OpenAPI: projects & SSH projects", link: "/en/pages/openapi-project/" },
          { text: "OpenAPI: variables, backups & files", link: "/en/pages/openapi-assets/" },
          { text: "OpenAPI errors & troubleshooting", link: "/en/pages/openapi-errors/" },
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
        ],
      },
      {
        text: "By topic",
        items: [
          { text: "Glossary", link: "/en/pages/FQA/proper-noun/" },
          { text: "Account", link: "/en/pages/FQA/839836/" },
          { text: "Build", link: "/en/pages/FQA/6a1f29/" },
          { text: "Workspace", link: "/en/pages/workspace/d3f985/" },
          { text: "Permissions", link: "/en/pages/permissions/ca90a5/" },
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
          { text: "📢 Project maintenance status", link: "/en/pages/project-suspended/" },
        ],
      },
      {
        text: "Release notes",
        items: [
          { text: "Stable releases", link: "/en/pages/changelog/new/" },
          { text: "Beta releases", link: "/en/pages/changelog/new-beta/" },
        ],
      },
      {
        text: "Downloads",
        items: [
          { text: "Stable downloads", link: "/en/pages/all-downloads/" },
          { text: "Beta downloads", link: "/en/pages/all-beta-downloads/" },
        ],
      },
    ],
  },
];
