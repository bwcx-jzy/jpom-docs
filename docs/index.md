---
home: true
description: Jpom 是一款开源的低侵入式项目运维管理系统，提供在线构建、自动部署、SSH 终端、定时脚本、Docker 管理与项目监控告警，支持一键安装与容器部署。
heroImage: /images/logo/jpom_logo_big.svg
heroText: 一款原生 ops 软件
tagline: 【dromara】🚀简而轻的低侵入式在线构建、自动部署、日常运维、项目运维监控软件
actions:
  - actionText: 🛠️开始安装
    actionLink: /pages/install/
  - actionText: ⚡️支持我们
    actionLink: /pages/praise/
    actionClass: action-button-diy
  - actionText: 🤝了解我们
    actionLink: /pages/readme/
    actionClass: action-button-diy
bannerBg: none # auto => 网格纹背景(有bodyBgImg时无背景)，默认 | none => 无 | '大图地址' | background: 自定义背景样式       提示：如发现文本颜色不适应您的背景时可以到palette.styl修改$bannerTextColor变量

features: # 可选的
- title: 节点管理
  details: 集群节点，统一管理多节点的项目，实现快速一键分发项目文件
- title: 项目管理
  details: 创建、启动、停止、实时查看项目控制台日志，管理项目文件
  link: /pages/practice/project-dsl-java/
- title: SSH 终端
  details: 在浏览器中执行 SSH 终端，方便进行日常运维,记录执行命令记录
  link: /pages/practice/ssh-terminal/
- title: 在线构建
  details: 在线拉取 GIT、SVN 仓库快速构建项目包，不用运维人员手动上传项目包
  link: /pages/practice/build-java-ssh-release/
- title: 在线脚本
  details: 在线管理脚本、定时执行脚本、webhook 钩子执行、执行日志等
  link: /pages/practice/node-script-backup-docker-mysql/
- title: DOCKER 管理
  details: 在线管理镜像、容器、SWARM 集群。界面化管理 DOCKER
  link: /pages/practice/docker-cli/
- title: 用户管理
  details: 多用户管理,实现不同用户不同权限，用户操作、管理日志完善记录
- title: 项目监控
  details: 实时监控项目当前状态、如果异常自动触发邮件、钉钉报警通知
  link: /pages/practice/monitor-notice/
- title: NGINX 配置、SSL 证书
  details: 在线快速方便的修改 NGINX 配置文件，SSL 证书统一管理
  link: /pages/practice/node-nginx/

# 文章列表显示方式: detailed 默认，显示详细版文章列表（包括作者、分类、标签、摘要、分页等）| simple => 显示简约版文章列表（仅标题和日期）| none 不显示文章列表
postList: none
---


::: danger ⚠️ 安全提示：请升级到 2.11.13
Jpom **2.11.13 已修复多项安全漏洞**（含 CVE-2026-120201 等，最高 CVSS 9.8），**2.11.12 及更早版本均受影响**。请使用旧版本的用户尽快升级到 **2.11.13**。

- [查看 2.11.13 安全公告（CVE 列表、升级方式与注意事项）](/pages/security/2.11.13/)
- [全部安全公告](/pages/security/) ｜ [下载 2.11.13](/pages/all-downloads/) ｜ [升级说明](/pages/FQA/upgrade/)

**项目状态**：Jpom 自 **2026-02-05** 起暂停的是**常规功能迭代**；自 **2026-11-02** 起**暂时继续使用 AI 开发、继续维持更新**，优先级为**安全漏洞问题优先 → BUG 其次 → 其他功能根据反馈和作者评估**。现有文档、安装包和下载服务继续保留，欢迎继续使用，也欢迎社区继续提交 PR，我们仍会审查并合并。[查看《项目维护状态公告》](/pages/project-suspended/)
:::


<br/>

<p align="center">
  <a class="become-sponsor" href="/pages/practice/">实践案例</a>
  <a class="become-sponsor" href="/pages/FQA/">常见问题</a>
  <a class="become-sponsor" href="/pages/FQA/proper-noun/">名词解释</a>
  <a class="become-sponsor" href="/pages/praise/">支持这个项目</a>
  <a class="become-sponsor" href="/pages/aishop/">AI 订阅代充</a>
</p>

<!-- 首页广告位：AiShop（https://aishop.amail.win/ ），样式见 .vuepress/styles/ad.styl 的 .aishop-banner -->
<a class="aishop-banner" href="https://aishop.amail.win/" target="_blank" rel="noopener nofollow">
  <span class="aishop-banner-mark">A</span>
  <span class="aishop-banner-body">
    <span class="aishop-banner-title">AiShop · AI 订阅充值<i class="aishop-banner-tag">赞助商广告</i></span>
    <span class="aishop-banner-desc">ChatGPT Plus / Pro 卡密直充、Gemini Pro / Ultra 开卡 · 支付宝 / 微信付款，付款后秒发卡密</span>
  </span>
  <span class="aishop-banner-cta">去看看 →</span>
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

.friends-item {
  width: 38%;
  max-width: 8em;
  height:3em;
  flex:1;
  text-align: center;
  display: inline-block;
  margin: 5px;
  border: 1px solid var(--borderColor);
  box-shadow: 0 2px 12px 0 rgb(0 0 0 / 10%);
  border-radius: 8px;
  padding: 10px;
}

.friends-item-img {
  object-fit: contain;
  /* max-width:150px !important; */
  height: 100%;
}
</style>


<div class="wwads-cn wwads-horizontal wwads-sticky" data-id="188" style="display: flex !important;"></div>


## 😭 日常开发中，您是否有以下痛点？

- <font color="red">**团队中没有专业的运维，开发还要做运维的活**</font>，需要自己手动构建、部署项目。
- 不同的项目有不同的构建、部署命令。
- 有开发、测试、生产等多环境打包的需求。
- 需要同时监控多个项目的运行状态。
- <u>需要下载 SSH 工具</u>远程连接服务器。
- *需要下载 FTP 工具* 传输文件到服务器。
- 多台服务器时，在不同电脑之间账号密码同步不方便。
- 想使用一些自动化工具，但是对服务器性能太高，搭建太麻烦。
- 对自动化工具有个性化的需求，想自己修改项目，但是市面上的工具太复杂了。

> 如果是分布式的项目，以上步骤则更加繁琐。
>
> 让 [Jpom](https://gitee.com/dromara/Jpom) 来帮您解决这些痛点吧！然而，这些只是 [Jpom](https://gitee.com/dromara/Jpom) 解决的最基础的功能。

### 😁 使用 [Jpom](https://gitee.com/dromara/Jpom) 后

- **方便的用户管理**
  1. 用户操作监控，监控指定用户指定操作以邮件形式通知
  2. 多用户管理，用户项目权限独立（上传、删除权限可控制），完善的操作日志，使用工作空间隔离权限
  3. 账号可以开启 <mark>MFA 两步验证</mark>提高账号安全性
- **界面形式实时查看项目运行状态、控制台日志、管理项目文件**
  1. 在线修改项目文本文件
- **Docker 容器管理、Docker swarm 集群管理** <Badge text="Docker UI"/>
- **在线 SSH 终端，让您在没有 Xshell、FinalShell 等软件也能轻松管理服务器** <Badge text="SSH终端"/>
  1. 登录 Jpom 系统后不需要知道服务器密码
  2. 能指定 SSH 禁止执行的命令，避免执行高风险命令，并且能自动执行命令日志
  3. 设置文件目录，在线查看管理对应项目文件及配置文件
  4. SSH 命令模版在线执行脚本还能定时执行
  5. 在线修改文本文件
  6. <mark>轻量的实现了简单的"堡垒机"功能</mark>
- **使用项目分发一键搞定集群项目多机部署**
- **在线构建不用手动更新升级项目** <Badge text="在线构建"/>
  1. 支持拉取 GIT、SVN 仓库
  2. <mark>支持容器构建（docker）</mark>
  3. 支持 SSH 方式发布
  4. 支持定时构建
  5. 支持 WebHook 形式触发构建
- **支持在线编辑 nginx 配置文件并自动 reload 等操作** <Badge text="Nginx"/>
  1. 管理 nginx 状态，管理 SSL 证书
- **项目状态监控异常自动报警、自动尝试重启**
  1. 支持邮件 + 钉钉群 + 微信群通知，主动感知项目运行状况
- **节点脚本模版+定时执行或者触发器，拓展更多功能**
- **重要路径授权模式，杜绝用户误操作系统文件**


<br/>

## Jpom 发展史

Jpom 从 2017 年诞生、2019 年发布第一个版本，至今已经历 `150+` 个版本。

从最开始仅支持`单机管理`、数据采用 `JSON 文件存储`，到多`节点管理`、`支持 H2/MySQL 数据库`、`容器构建`，再到 2.11.x 的 `流水线`、`SSH 项目`、`Go 插件端`与 `SSH 隧道`，功能边界一直跟着真实的运维场景走。

2026 年也是节奏变化的一年：**2026-02-05 起暂停常规功能迭代**（文档、安装包与下载服务保留，安全维护继续），**2026-11-02 起以 AI 辅助开发的方式恢复更新**（安全漏洞优先 → BUG 其次 → 其他功能按反馈评估），随后发布了 `2.11.13` 安全版本、`2.11.15`（SSH 项目）与 `2.11.16`（流水线）。

<img  loading="lazy" class="no-zoom" :src="$withBase('/images/time-line.png')" alt="Jpom 版本发展史时间线">

## 快速体验

### 在线体验演示系统

演示系统 **<https://demo.jpom.top>** 已恢复访问，可直接体验节点管理、在线构建、Docker 管理等功能：

- **账号**：`demo` ｜ **密码**：`jpom666`（登录需输入页面验证码）
- 演示环境做了权限限制与接口限制，**请勿存放私有/隐私数据**，可能随时还原
- 更多说明（高权账号、限制的接口等）：[演示系统说明](/pages/2e4ffc/)

### 一键安装 Java 插件端（需要 JDK） [详细的安装说明文档](/pages/install/)

默认端口：`2123`

Java 插件端需要 JDK（2.12.x 起要求 JDK 25，2.11.x 及以前 JDK 8），如果服务器中没有匹配版本的 JDK 会自动安装（2.12.x 起 JDK 25，2.11.x 及以前 JDK 8）

<code-group>
  <code-block title="centos" active>
```bash
# 一键安装 使用默认的安装路径
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default
# 一键默认安装 + 自动配置开机自启服务
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default+service

# 自定义安装路径
yum install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Agent jdk
```
  </code-block>

  <code-block title="ubuntu">
```bash
# 一键安装 使用默认的安装路径
curl -fsSL https://jpom.top/docs/install.sh | bash -s Agent jdk+default

# 自定义安装路径
apt-get install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Agent jdk
```
  </code-block>
</code-group>

::: tip 说明
插件端是可选项，实际根据您使用情况来决定是否需要安装。详细说明请看[详细的安装说明文档](/pages/install/)
:::

### 一键安装 Go 插件端（免 JDK） [详细的安装说明文档](/pages/install/)

默认端口：`2123`；Go 插件端是单二进制，**不需要 JDK**。Linux 下同样一行命令安装（脚本按 `uname -m` 自动选择 amd64 / arm64 安装包，默认装到 `/usr/local/jpom-agent-go/`，需要 root/sudo）：

```bash
# 一键安装（默认路径）
curl -fsSL https://jpom.top/docs/install.sh | bash -s AgentGo default
# 一键默认安装 + 自动配置开机自启服务
curl -fsSL https://jpom.top/docs/install.sh | bash -s AgentGo default+service
```

::: tip 说明
Go 插件端与 Java 插件端可共用一份 conf/data 互切，但同一时间只能运行一个；macOS/Windows 请手动下载安装包，完整说明见 [Go 插件端安装与部署](/pages/go-agent/install/)。
:::

### 一键安装服务端 [详细的安装说明文档](/pages/install/)

默认端口：`2122`

如果服务器中没有匹配版本的 JDK 会自动安装（2.12.x 起 JDK 25，2.11.x 及以前 JDK 8）

<code-group>
  <code-block title="centos" active>
```bash
# 一键安装 使用默认的安装路径
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default
# 一键默认安装 + 自动配置开机自启服务
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default+service

# 自定义安装路径
yum install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Server jdk
```
  </code-block>

  <code-block title="ubuntu">
```bash
# 一键安装 使用默认的安装路径
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default
# 一键默认安装 + 自动配置开机自启服务
curl -fsSL https://jpom.top/docs/install.sh | bash -s Server jdk+default+service

# 自定义安装路径
apt-get install -y wget && \
wget -O install.sh https://jpom.top/docs/install.sh && \
bash install.sh Server jdk
```
  </code-block>

<code-block title="docker">
```bash
# 此方式未挂载数据目录（不推荐）
# 阿里云仓库
docker run -p 2122:2122 --name jpom-server jpomdocker/jpom
# docker hub 仓库
docker run -p 2122:2122 --name jpom-server registry.cn-chengdu.aliyuncs.com/jpomdocker/jpom
```
  </code-block>
</code-group>


::: danger 说明
如无法访问管理系统，检查下是否开启了防火墙 ， 需要放行 `2122` 端口。

如果在操作系统上放行了端口仍无法访问，并且您使用的是云服务器，请到云服务器后台中检查安全组规则是否放行 2122 端口。

⚠️注意： Linux 系统中有多种防火墙：Firewall、Iptables、SELinux 等，再检查防火墙配置时候需要都检查一下。
:::

<br/>

## 🍭架构图

按 2.11.x 功能重画：服务端补上 `流水线`、`SSH 项目`、`版本快照`、`FTP 资产`、`AI 运维（MCP）`；节点侧新增 **Go 插件端** 与 **免插件端**（SSH 项目 / FTP 发布）；通道支持正向拉取、反向隧道与 SSH 直连。

<img  loading="lazy" class="no-zoom" :src="$withBase('/images/jpom-func-arch.png')" style="zoom: 120%;margin: auto;display: block;" alt="Jpom 2.11.x 整体功能架构">

<br/>

## 🏡代码托管

- [Gitee ![star](https://gitee.com/dromara/Jpom/badge/star.svg?theme=gvp)](https://gitee.com/dromara/Jpom/)
- [Github![star](https://img.shields.io/github/stars/dromara/Jpom.svg?style=social)](https://github.com/dromara/Jpom)
- [Gitcode![star](https://gitcode.com/dromara/Jpom/star/badge.svg)](https://gitcode.com/dromara/Jpom)

`开源不易请大家多多支持，有了您的支持我们会更有动力持续迭代，请给个 star 支持一下，谢谢！`

<br/>

## 💪🏻参与贡献

欢迎各路好汉一起来参与完善 <Badge text="Jpom"/>，我们期待您的 PR！

如果想贡献，请先查看[贡献准则](/pages/dc18b8/)。

[贡献成员列表](/pages/praise/friends/)

> 提交贡献即认为签署了 [CLA](https://gitee.com/dromara/Jpom/blob/master/CLA.md) 协议

<br/>

<a href="https://github.com/dromara/Jpom/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=dromara/Jpom" alt="contributors"/>
</a>

Made with [contrib.rocks](https://contrib.rocks).

## 🤝 dromara 组织项目

<p align="center">
<b><a href="https://dromara.org/zh/projects/" target="_blank">为往圣继绝学，一个人或许能走的更快，但一群人会走的更远。</a></b>
</p>

<p align="center">
<a class="friends-item" href="https://hutool.cn/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/hutool2.png')" alt="🍬小而全的Java工具类库，使Java拥有函数式语言般的优雅，让Java语言也可以“甜甜的”。">
</a>
<a class="friends-item" href="https://sa-token.cc/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/sa-token.png')" alt="一个轻量级 java 权限认证框架，让鉴权变得简单、优雅！">
</a>
<a class="friends-item" href="https://liteflow.yomahub.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/liteflow-logo.png')" alt="轻量，快速，稳定，可编排的组件式流程引擎">
</a>
<a class="friends-item" href="https://jpom.top/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/jpom-logo.svg')" alt="一款简而轻的低侵入式在线构建、自动部署、日常运维、项目监控软件">
</a>
<a class="friends-item" href="https://gitee.com/dromara/TLog" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/tlog-logo.png')" alt="一个轻量级的分布式日志标记追踪神器，10分钟即可接入，自动对日志打标签完成微服务的链路追踪">
</a>
<a class="friends-item" href="https://easy-es.cn/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/easy-es2.png')" alt="🚀傻瓜级ElasticSearch搜索引擎ORM框架">
</a>
<a class="friends-item" href="https://gitee.com/dromara/hmily" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/hmily.png')" alt="高性能一站式分布式事务解决方案。">
</a>
<a class="friends-item" href="https://gitee.com/dromara/Raincat" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/raincat.png')" alt="强一致性分布式事务解决方案。">
</a>
<a class="friends-item" href="https://gitee.com/dromara/myth" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/myth.png')" alt="可靠消息分布式事务解决方案。">
</a>
<a class="friends-item" href="https://cubic.jiagoujishu.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/cubic.png')" alt="一站式问题定位平台，以agent的方式无侵入接入应用，完整集成arthas功能模块，致力于应用级监控，帮助开发人员快速定位问题">
</a>
<a class="friends-item" href="http://forest.dtflyx.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/forest-logo.png')" alt="Forest能够帮助您使用更简单的方式编写Java的HTTP客户端" nf>
</a>
<a class="friends-item" href="https://su.usthe.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/sureness.png')" alt="面向 REST API 的高性能认证鉴权框架">
</a>
<a class="friends-item" href="https://gitee.com/dromara/northstar" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/northstar_logo.png')" alt="Northstar盈富量化交易平台">
</a>
<a class="friends-item" href="https://www.jeesuite.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/mendmix.png')" alt="开源分布式云原生架构一站式解决方案">
</a>
<a class="friends-item" href="https://gitee.com/dromara/koalas-rpc" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/koalas-rpc2.png')" alt="企业生产级百亿日PV高可用可拓展的RPC框架。">
</a>
<a class="friends-item" href="https://dynamictp.cn/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/dynamic-tp.png')" alt="🔥🔥🔥 基于配置中心的轻量级动态可监控线程池">
</a>
<a class="friends-item" href="https://maxkey.top/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/maxkey3.png')" alt="业界领先的身份管理和认证产品">
</a>
<a class="friends-item" href="https://plugins.sheng90.wang/fast-request/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/fastrequest-logo.png')" alt="Idea 版 Postman，为简化调试API而生">
</a>
<a class="friends-item" href="https://async.sizegang.cn/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/gobrsasync-logo.png')" alt="🔥 配置极简功能强大的异步任务动态编排框架">
</a>
<a class="friends-item" href="https://www.x-easypdf.cn" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/xeasypdf-logo.png')" alt="一个用搭积木的方式构建pdf的框架（基于pdfbox）">
</a>
<a class="friends-item" href="http://dromara.gitee.io/image-combiner" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/imagecombiner-logo.png')" alt="一个专门用于图片合成的工具，没有很复杂的功能，简单实用，却不失强大">
</a>
<a class="friends-item" href="https://www.herodotus.cn/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/dantecloud-logo.png')" alt="Dante-Cloud 是一款企业级微服务架构和服务能力开发平台。">
</a>
<a class="friends-item" href="https://gitee.com/dromara/go-view" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/goview-logo.png')" alt="让每一位开源爱好者，体会到开源的快乐。">
</a>
<a class="friends-item" href="https://akali.yomahub.com/" target="_blank">
	<img  loading="lazy" class="no-zoom friends-item-img hover-alt" :src="$withBase('/images/friends/link/akali-logo.png')" alt="轻量级本地化热点检测/降级框架">
</a>
</p>

<div>
<img  loading="lazy" class="no-zoom" style="height:200px;display: inline-block;" :src="$withBase('/images/zsxq.jpg')" alt="扫码加入知识星球，了解学习更多知识">

</div>

## 🧲友情链接
<div align="center">
<div class="friends-item" style="background-color: var(--imgBgColor);">
    <a href="https://shop108037867.taobao.com" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/yuanlaiyishe.png')" class="no-zoom friends-item-img hover-alt" alt="yuanlaiyishe">
    </a>
</div>
<div class="friends-item">
    <a href="http://www.layui-vue.com" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/layui-vue.png')" class="no-zoom friends-item-img hover-alt" alt="layui-vue">
    </a>
</div>
<div class="friends-item" >
    <a href="https://weihongbin.com/" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/weihongbin.png')" class="no-zoom friends-item-img hover-alt"  alt="weihongbin">
    </a>
</div>
<div class="friends-item">
    <a href="https://www.wxy97.com/" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/wxy97.png')" class="no-zoom friends-item-img hover-alt"  alt="王旭阳个人博客">
    </a>
</div>
<div class="friends-item">
    <a href="https://www.luckyhe.com/" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/luckyhe.png')" class="no-zoom friends-item-img hover-alt"  alt="牧码人博客">
    </a>
</div>
<div class="friends-item" >
    <a href="https://www.xiaonuo.vip?from=jpom" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/xiaonuo.png')" class="no-zoom friends-item-img hover-alt"  alt="国内首个国密前后端分离快速开发平台">
    </a>
</div>
<div class="friends-item" >
    <a href="https://uniadmin.jiangruyi.com/?from=jpom" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/uniadmin.png')" class="no-zoom friends-item-img hover-alt"  alt="UiAdmin是一套零前端代码通用后台，采用前后端分离技术，数据交互采用json格式">
    </a>
</div>
<div class="friends-item" >
    <a href="http://aizuda.com/?from=jpom" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/aizuda.png')" class="no-zoom friends-item-img hover-alt"  alt="AIZUDA - 低代码开源技术交流社区">
    </a>
</div>
<div class="friends-item" >
    <a href="https://baomidou.com/?from=jpom" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/baomidou.svg')" class="no-zoom friends-item-img hover-alt"  alt="MyBatis-Plus 🚀为简化开发而生">
    </a>
</div>
<div class="friends-item" >
    <a href="https://springdoc.cn/?from=jpom" target="_blank">
        <img  loading="lazy" :src="$withBase('/images/friends/springdoc.cn.png')" class="no-zoom friends-item-img hover-alt"  alt="spring 中文网">
    </a>
</div>
</div>
<br/>