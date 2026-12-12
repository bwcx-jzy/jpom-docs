/**
 * English navigation (/en/).
 *
 * 结构原则与中文站一致（见 `common/nav.ts`）：
 * 1. 一级菜单保持精简，同类收进下拉分组；
 * 2. 所有 link 均以 /en/ 开头，permalink 严格等于「/en」+ 中文页 permalink，
 *    这样 vdoing 内建语言切换（currentLink.replace(localePath)）零配置可跳转；
 * 3. 导航只放「入口页」，深层页面交给自动侧边栏（sidebar: structuring），避免下拉过长。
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
        text: "Install",
        items: [
          { text: "Installation overview", link: "/en/pages/install/" },
          { text: "Download & install", link: "/en/pages/db3065/" },
          { text: "One-click install", link: "/en/pages/fe28e9/" },
          { text: "Container install", link: "/en/pages/820286/" },
          { text: "Docker Compose", link: "/en/pages/a06a94/" },
          { text: "Install as a service", link: "/en/pages/929085/" },
          { text: "Build from source", link: "/en/pages/e6e8bf/" },
          { text: "Auxiliary installer (JDK/Maven/Node)", link: "/en/pages/feb7c1/" },
        ],
      },
      {
        text: "Platforms & access",
        items: [
          { text: "Accessing the server", link: "/en/pages/892df7/" },
          { text: "Initializing the server", link: "/en/pages/269bdc/" },
          { text: "Windows installation", link: "/en/pages/a13d8d/" },
          { text: "Baota installation", link: "/en/pages/40765e/" },
          { text: "Nginx reverse proxy", link: "/en/pages/FQA/nginx-conf" },
        ],
      },
    ],
  },
  {
    text: "📦 Assets",
    link: "/en/pages/350118/",
    items: [
      {
        text: "Machines",
        items: [
          { text: "Asset overview", link: "/en/pages/350118/" },
          { text: "Machine assets", link: "/en/pages/3f268f/" },
          { text: "Machine detail & monitoring", link: "/en/pages/89935f/" },
          { text: "Machine cache & orphan data", link: "/en/pages/024be7/" },
          { text: "Machine system config & logs", link: "/en/pages/fc93df/" },
          { text: "Machine scripts", link: "/en/pages/d8a932/" },
        ],
      },
      {
        text: "SSH & FTP",
        items: [
          { text: "SSH assets", link: "/en/pages/d2df49/" },
          { text: "SSH import, export & assignment", link: "/en/pages/52ac44/" },
          { text: "SSH monitoring & logs", link: "/en/pages/703038/" },
          { text: "SSH tunnels (asset side)", link: "/en/pages/9c4f2a/" },
          { text: "Add an FTP asset", link: "/en/pages/ftp/add/" },
          { text: "FTP grants & file management", link: "/en/pages/ftp/manage/" },
        ],
      },
      {
        text: "Docker & shared",
        items: [
          { text: "Add & remove Docker", link: "/en/pages/4d0c1b/" },
          { text: "Docker console (asset side)", link: "/en/pages/81c6ca/" },
          { text: "Docker Swarm management", link: "/en/pages/6af9e1/" },
          { text: "Swarm console", link: "/en/pages/ccc0ae/" },
          { text: "Assigning Docker", link: "/en/pages/bb772f/" },
          { text: "Shared repository", link: "/en/pages/35dd81/" },
          { text: "Script library", link: "/en/pages/b4b78d/" },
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
          { text: "Logical nodes", link: "/en/pages/285484/" },
          { text: "Project console & logs", link: "/en/pages/node/console-log/" },
          { text: "Project file management", link: "/en/pages/node/project-file/" },
          { text: "Distribution file release", link: "/en/pages/node/dispatch-release/" },
          { text: "Reverse tunnels", link: "/en/pages/reverse-tunnel/" },
        ],
      },
      {
        text: "Workspaces & clusters",
        items: [
          { text: "Workspaces & clusters", link: "/en/pages/workspace/d3f985/" },
          { text: "Cluster management", link: "/en/pages/workspace/cluster/" },
          { text: "Workspace environment variables", link: "/en/pages/workspace/env-var/" },
          { text: "Workspace grants (read-only view)", link: "/en/pages/workspace/grant-readonly/" },
        ],
      },
      {
        text: "Users & permissions",
        items: [
          { text: "Permissions overview", link: "/en/pages/permissions/ca90a5/" },
          { text: "Signing in and account lockout", link: "/en/pages/be7a7b/" },
          { text: "Permission groups", link: "/en/pages/permissions/group-auth/" },
          { text: "OAuth2 sign-in", link: "/en/pages/oauth/898d2e/" },
          { text: "MFA two-step verification", link: "/en/pages/885659/" },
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
          { text: "AI Ops integration (MCP / skills)", link: "/en/pages/ai-ops-skill-mcp/" },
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
          { text: "Online build overview", link: "/en/pages/build/overview/" },
          { text: "Build wizard (modes, flow, release)", link: "/en/pages/build/wizard-mode/" },
          { text: "Build history & artifacts", link: "/en/pages/build/history/" },
          { text: "Build failure troubleshooting", link: "/en/pages/build/troubleshooting/" },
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
    text: "🗄️ Backup & Upgrade",
    link: "/en/pages/2026d1/",
    items: [
      {
        text: "Upgrading",
        items: [
          { text: "Upgrading the version", link: "/en/pages/FQA/upgrade/" },
          { text: "v2.10.X to v2.11.X", link: "/en/pages/upgrade/2.10.x-to-2.11.x/" },
          { text: "v2.9.X to v2.10.X", link: "/en/pages/upgrade/2.9.x-to-2.10.x/" },
          { text: "v2.8.X to v2.9.X", link: "/en/pages/upgrade/2.8.x-to-2.9.x/" },
          { text: "v2.11.16 to v2.11.16.1", link: "/en/pages/upgrade/2.11.16-to-2.11.16.1/" },
          { text: "v2.11.15 to v2.11.16", link: "/en/pages/upgrade/2.11.15-to-2.11.16/" },
          { text: "v2.11.13 to v2.11.14", link: "/en/pages/upgrade/2.11.13-to-2.11.14/" },
        ],
      },
      {
        text: "Migration",
        items: [
          { text: "Choosing a migration method", link: "/en/pages/4d2ebc/" },
          { text: "Full & partial migration", link: "/en/pages/dec2a1/" },
          { text: "Container migration", link: "/en/pages/1ec490/" },
          { text: "Migrate to MySQL", link: "/en/pages/db/4cfb46/" },
          { text: "Migrate to MariaDB", link: "/en/pages/db/5622b5/" },
          { text: "Migrate to PostgreSQL", link: "/en/pages/db/e59f84/" },
          { text: "Migrate to Dameng", link: "/en/pages/db/e59f85/" },
        ],
      },
      {
        text: "Backup & restore",
        items: [
          { text: "Backing up data", link: "/en/pages/2026d1/" },
          { text: "Restoring & importing data", link: "/en/pages/643951/" },
          { text: "Database management", link: "/en/pages/db/672ad5/" },
          { text: "Database backup & restore", link: "/en/pages/db-backup/" },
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
    text: "📣 Updates",
    link: "/en/pages/changelog/new/",
    items: [
      {
        text: "Announcements",
        items: [
          { text: "🛡️ Security advisories", link: "/en/pages/security/" },
          { text: "2.11.13 advisory", link: "/en/pages/security/2.11.13/" },
          { text: "📢 Project maintenance status", link: "/en/pages/project-suspended/" },
        ],
      },
      {
        text: "Release notes",
        items: [
          { text: "Stable releases", link: "/en/pages/changelog/new/" },
          { text: "Beta releases", link: "/en/pages/changelog/new-beta/" },
          { text: "2.10.x release notes", link: "/en/pages/9b918a/" },
          { text: "2.10.x beta notes", link: "/en/pages/cc9ffc/" },
        ],
      },
      {
        text: "Downloads",
        items: [
          { text: "Stable downloads", link: "/en/pages/all-downloads/" },
          { text: "Beta downloads", link: "/en/pages/all-beta-downloads/" },
          { text: "2.10.x stable downloads", link: "/en/pages/downloads/508e7f/" },
        ],
      },
    ],
  },
];
