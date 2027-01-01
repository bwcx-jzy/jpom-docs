---
home: true
description: Jpom is an open-source, low-intrusion operations platform for online build, automated deployment, SSH terminal, scheduled scripts, Docker management and project monitoring.
heroImage: /images/logo/jpom_logo_big.svg
heroText: Native Ops Software
tagline: "[dromara] 🚀 Lightweight, low-intrusion online build · automated deployment · daily operations · project monitoring"
actions:
  - actionText: 🛠️ Get started
    actionLink: /en/pages/quickstart/
  - actionText: ⚡️ Install
    actionLink: /en/pages/install/
    actionClass: action-button-diy
  - actionText: 🤝 Support us
    actionLink: /en/pages/praise/
    actionClass: action-button-diy
bannerBg: none
features:
  - title: Node management
    details: Manage many nodes from one console, and distribute project files to all of them in one click.
  - title: Project management
    details: Create, start and stop projects, stream the console log live, and manage project files in the browser.
    link: /en/pages/b3e508/
  - title: SSH terminal
    details: Run an SSH terminal in the browser, record every command, and audit it later.
  - title: Online build
    details: Pull from Git or SVN, build on a node, and release the artifact without uploading jars by hand.
    link: /en/pages/build-guide/
  - title: Scheduled scripts
    details: Manage scripts online, run them on a schedule or by webhook, and keep the execution log.
  - title: Docker management
    details: Manage images, containers and Swarm clusters from the UI.
  - title: Users and permissions
    details: Multiple users with per-permission scopes, plus a full audit trail of operations.
  - title: Monitoring and alerts
    details: Watch project state in real time and notify by email or DingTalk when something breaks.
  - title: NGINX and certificates
    details: Edit NGINX configuration and manage SSL certificates in one place.
postList: none
title: Jpom Documentation
date: 2026-12-12 13:56:53
permalink: /
article: false
---


::: danger ⚠️ Security notice: upgrade to 2.11.13
Jpom **2.11.13 fixes several security vulnerabilities** (including CVE-2026-120201, CVSS 9.8 — administrator privilege takeover), and **2.11.12 and every earlier version are affected**. If you run an older version, upgrade to **2.11.13** (the latest release is **2.11.16**) as soon as you can.

- [Read the 2.11.13 security advisory (CVE list, upgrade steps, mitigations)](/en/pages/security/2.11.13/)
- [All security advisories](/en/pages/security/) | [Downloads](/en/pages/all-downloads/) | [Upgrade notes](/en/pages/FQA/upgrade/)

**Project status**: what Jpom paused on **2026-02-05** was **routine feature development**. Since **2026-11-02** the project **continues with AI-assisted development and keeps publishing updates** — security issues first, then bugs, then other features by feedback and author assessment. Documentation, installers and download services stay available, and community pull requests are still reviewed and merged. [Read the project maintenance status notice](/en/pages/project-suspended/)
:::


<br/>

<p align="center">
  <a class="become-sponsor" href="/en/pages/practice/">Case studies</a>
  <a class="become-sponsor" href="/en/pages/FQA/">FAQ</a>
  <a class="become-sponsor" href="/en/pages/FQA/proper-noun/">Glossary</a>
  <a class="become-sponsor" href="/en/pages/praise/">Support the project</a>
  <a class="become-sponsor" href="/en/pages/aishop/">AI subscription top-up</a>
</p>

<!-- Homepage ad slot: AiShop (https://aishop.amail.win/ ), styles in .vuepress/styles/ad.styl (.aishop-banner) -->
<a class="aishop-banner" href="https://aishop.amail.win/" target="_blank" rel="noopener nofollow">
  <span class="aishop-banner-mark">A</span>
  <span class="aishop-banner-body">
    <span class="aishop-banner-title">AiShop · AI Subscriptions<i class="aishop-banner-tag">Sponsored</i></span>
    <span class="aishop-banner-desc">ChatGPT Plus / Pro card-code top-ups, Gemini Pro / Ultra activation · Alipay / WeChat payment, code issued instantly</span>
  </span>
  <span class="aishop-banner-cta">View site →</span>
</a>


<style lang="stylus">
.action-button-diy
	margin 0.5rem 0 0 0.5rem
	display inline-block
	font-size 1.2rem
	background-color $accentColor
	padding 0.8rem 1.6rem
	border-radius 4px
	transition background-color 0.1s ease
	box-sizing border-box
	border-bottom 1px solid darken($accentColor, 10%)
	color #fff
	&:hover
		background-color lighten($accentColor, 10%)
</style>

<style>
.become-sponsor{
  padding: 8px 20px;
  display: inline-block;
  color: #4274F4;
  border-radius: 30px;
  box-sizing: border-box;
  border: 2px solid #4274F4;
  margin-top: 10px;
}

.main-right{
  display: none;
}
</style>


## 😭 Does this sound like your daily work?

- <font color="red">**There is no dedicated ops team, so developers also do the ops work**</font> — building and deploying by hand.
- Every project has its own build and deploy commands.
- You need builds for several environments: dev, test, production.
- Several projects have to be watched at the same time.
- <u>You have to download an SSH client</u> just to reach a server.
- *You have to download an FTP client* to upload files to it.
- With more than one server, keeping accounts and passwords in sync is painful.
- Automation tools you tried ask too much of the server, or are too hard to set up.
- You want to adapt the automation tool to your own needs, but the ones on the market are too complex.

> With a distributed project, every step above gets worse.
>
> Let [Jpom](https://gitee.com/dromara/Jpom) take care of it — and that is only the most basic part of what it does.

### 😁 After you start using [Jpom](https://gitee.com/dromara/Jpom)

- **Convenient user management**
  1. User-action monitoring: watch the actions of a given user and notify by email.
  2. Multiple users with independent project permissions (upload and delete rights are controllable), a complete operation log, and workspaces that isolate permissions.
  3. Accounts can enable <mark>MFA two-step verification</mark> to raise account security.
- **See project state, console log and project files live in the UI**
  1. Edit a project text file online.
- **Docker container and Docker Swarm cluster management** <Badge text="Docker UI"/>
- **An online SSH terminal, so you can manage a server without Xshell or FinalShell** <Badge text="SSH terminal"/>
  1. No need to know the server password after signing in to Jpom.
  2. Forbidden commands can be configured so high-risk commands are blocked, and every command is logged automatically.
  3. Set a file directory and view or manage the matching project files and configuration files online.
  4. SSH command templates can run scripts online, and on a schedule.
  5. Edit text files online.
  6. <mark>A lightweight implementation of a simple bastion host</mark>.
- **One-click project distribution for multi-machine deployment of a cluster**.
- **Online build, so a project never has to be built and uploaded by hand** <Badge text="Online build"/>
  1. Pull from Git and SVN repositories.
  2. <mark>Container builds (Docker)</mark> are supported.
  3. Release over SSH.
  4. Scheduled builds.
  5. Builds triggered by webhook.
- **Edit the NGINX configuration online, with automatic reload and more** <Badge text="NGINX"/>
  1. Manage NGINX state and SSL certificates.
- **Project monitoring, automatic alerts and automatic restart attempts**
  1. Email, DingTalk group and WeChat group notifications, so problems surface before users report them.
- **Node script templates, either scheduled or triggered, to extend what Jpom can do**.
- **An authorized-path mode for important paths, so a user cannot damage system files by accident**.


<br/>

## The story so far

Jpom started in 2017, shipped its first release in 2019, and has been through **150+ releases** since.

It began as a **single-machine** manager that kept data in **JSON files**, grew into **multi-node management**, **H2/MySQL storage** and **container builds**, and now in 2.11.x covers **pipelines**, **SSH projects**, the **Go agent** and **SSH tunnels** — the scope has always followed real operations work.

2026 also changed the pace: **routine feature development was paused on 2026-02-05** (documentation, installers and downloads stayed available, and security maintenance continued), and **development resumed on 2026-11-02 with AI-assisted development** — security issues first, then bugs, then other features by feedback. The `2.11.13` security release, `2.11.15` (SSH projects) and `2.11.16` (pipelines) followed.

<img  loading="lazy" class="no-zoom" :src="$withBase('/images-en/time-line.png')" alt="Jpom release timeline">

## Try it in minutes

### Online demo

The demo system at **<https://demo.jpom.top>** is reachable again — try node management, online build, Docker management and the rest of it right away:

- **Account**: `demo` | **Password**: `jpom666` (the login page also asks for the captcha it shows)
- The demo is restricted in permissions and endpoints, **do not put private or personal data in it**, and it may be reset at any time
- More details (higher-privilege account, restricted endpoints): [About the online demo](/en/pages/2e4ffc/)

### One-click install the Java agent (requires a JDK) [installation guide](/en/pages/install/)

Default port: `2123`

The Java agent requires a JDK (JDK 25 from 2.12.x, JDK 8 for 2.11.x and earlier); if the server has no matching JDK, the script installs it automatically

<code-group>
  <code-block title="centos" active>
```bash
# default layout
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default
# default layout + register as a system service
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default+service

# custom layout
yum install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Agent jdk
```
  </code-block>

  <code-block title="ubuntu">
```bash
# default layout
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default

# custom layout
apt-get install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Agent jdk
```
  </code-block>
</code-group>

::: tip Note
The agent is optional — install it only if your setup needs one. See the [installation guide](/en/pages/install/) for details.
:::

### One-click install the Go agent (no JDK) [installation guide](/en/pages/install/)

Default port: `2123`; the Go agent is a single binary and **needs no JDK**. On Linux it is one command too (the script picks the amd64 / arm64 package from `uname -m` and installs into `/usr/local/jpom-agent-go/`; root/sudo required):

```bash
# default layout
curl -fsSL https://jpom.top/docs/install.sh | bash -s AgentGo default
# default layout + register as a system service
curl -fsSL https://jpom.top/docs/install.sh | bash -s AgentGo default+service
```

::: tip Note
The Java and Go agents can share one configuration/data set for a switch, but only one runs at a time; macOS/Windows install the package manually. See [Go agent installation and deployment](/en/pages/go-agent/install/).
:::


### One-click install the server [installation guide](/en/pages/install/)

Default port: `2122`

If the server has no matching JDK, the script installs it automatically (JDK 25 from 2.12.x, JDK 8 for 2.11.x and earlier)

<code-group>
  <code-block title="centos" active>
```bash
# default layout
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default
# default layout + register as a system service
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default+service

# custom layout
yum install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Server jdk
```
  </code-block>

  <code-block title="ubuntu">
```bash
# default layout
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default
# default layout + register as a system service
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default+service

# custom layout
apt-get install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Server jdk
```
  </code-block>

<code-block title="docker">
```bash
# no data directory is mounted here (not recommended for production)
# Aliyun registry
docker run -p 2122:2122 --name jpom-server jpomdocker/jpom
# Docker Hub
docker run -p 2122:2122 --name jpom-server registry.cn-chengdu.aliyuncs.com/jpomdocker/jpom
```
  </code-block>
</code-group>


::: danger Note
If the management UI is not reachable, check whether a firewall is blocking it — port `2122` has to be open.

If the port is open on the operating system and you still cannot connect, and this is a cloud server, check the security-group rules in the cloud console as well.

⚠️ Careful: Linux has several firewalls (firewalld, iptables, SELinux and others), so check all of them.
:::

<br/>

## 🍭 Architecture

Redrawn for 2.11.x: the server side now covers **pipelines**, **SSH projects**, **version snapshots**, **FTP assets** and **AI Ops (MCP)**; the node side adds the **Go agent** and an **agentless** path (SSH projects / FTP release); and a node can be reached by pull, reverse tunnel or direct SSH.

<img  loading="lazy" class="no-zoom" :src="$withBase('/images-en/jpom-func-arch.png')" style="zoom: 120%;margin: auto;display: block;" alt="Jpom 2.11.x architecture">

<br/>

## 🏡 Source code

- [Gitee ![star](https://gitee.com/dromara/Jpom/badge/star.svg?theme=gvp)](https://gitee.com/dromara/Jpom/)
- [GitHub![star](https://img.shields.io/github/stars/dromara/Jpom.svg?style=social)](https://github.com/dromara/Jpom)
- [Gitcode![star](https://gitcode.com/dromara/Jpom/star/badge.svg)](https://gitcode.com/dromara/Jpom)

`Open source is not easy — your support is what keeps the releases coming. If Jpom helps you, please give it a star.`

<br/>

## 💪🏻 Contributing

Anyone is welcome to help improve <Badge text="Jpom"/> — pull requests are always welcome.

Read the [contribution guidelines](/en/pages/dc18b8/) first.

[Contributor list](/en/pages/praise/friends/)

> Submitting a contribution means you agree to the [CLA](https://gitee.com/dromara/Jpom/blob/master/CLA.md).

<br/>

<a href="https://github.com/dromara/Jpom/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=dromara/Jpom" alt="contributors"/>
</a>

Made with [contrib.rocks](https://contrib.rocks).