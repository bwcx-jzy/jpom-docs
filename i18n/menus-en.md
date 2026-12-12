# 菜单中英对照（界面权威来源）

来源：jpom-parent/modules/server/src/main/resources/menus/ 下的 en-US 与 zh-CN 定义。
英文文档里写菜单路径必须用这里的英文，否则读者按图找不到入口。
生成脚本：python3 script/gen-menus-en.py

## 业务界面（项目运维）

| 一级菜单（中 / 英） | 二级菜单（中 -> 英） |
| --- | --- |
| 概括总览 / Overview | - |
| 节点&项目 / Node & Project | 逻辑节点 -> Logical node<br>SSH 项目 -> SSH Project<br>项目列表 -> List of projects<br>分发列表 -> Distribution List<br>分发日志 -> Distribution log<br>本空间授权（只读） -> Workspace grants (read-only)<br>日志搜索 -> Log Search |
| 在线构建 / Online Construction | 仓库信息 -> Warehouse information<br>构建列表 -> Build List<br>构建历史 -> Building History<br>流水线 -> Pipeline |
| SSH 运维 / SSH Console | SSH列表 -> SSH List<br>SSH 隧道 -> SSH Tunnel<br>命令管理 -> Command Management<br>命令执行记录 -> Command execution record<br>会话回看 -> Session Replay |
| FTP 运维 / FTP Console | FTP列表 -> FTP List |
| 脚本管理 / Script Management | 节点脚本列表 -> List of node scripts<br>脚本列表 -> List of scripts<br>脚本执行记录 -> Script execution record<br>环境变量 -> environement variable |
| Docker管理 / Docker Management | Docker列表 -> List of Docker<br>集群列表 -> Cluster List |
| 监控管理 / Monitoring and management | 监控列表 -> Watch list<br>监控日志 -> Monitor log<br>操作监控 -> Operation monitoring |
| 文件管理 / Document Management | 文件列表 -> List of files<br>静态文件 -> Static file<br>发布任务 -> Publish task |
| 其他管理 / Other Management | 证书管理 -> Certificate Management<br>我的工作空间 -> My working space<br>网络工具 -> network tools<br>Cron表达式 -> Cron expression |

## 系统管理界面

| 一级菜单（中 / 英） | 二级菜单（中 -> 英） |
| --- | --- |
| 资产总览 / Asset Overview | - |
| 资产管理 / Asset Management | 机器管理 -> Machine Management<br>SSH 资产 -> SSH Assets<br>FTP 资产 -> FTP Assets<br>Docker管理 -> Docker Management<br>共享仓库 -> Shared warehouse<br>脚本库 -> Script Library |
| 配置管理 / Configuration Management | 认证管理 -> Certification Management<br>邮箱配置 -> Mailbox configuration<br>系统配置目录 -> System configuration directory<br>授权管理 -> Grants |
| 用户管理 / User Management | 用户列表 -> User List<br>权限组 -> permission group<br>操作日志 -> operation log<br>登录日志 -> Login log |
| 服务端配置 / Server Level Configuration | 工作空间&集群 -> Workspaces & Clusters<br>全局变量 -> Global Variable<br>缓存管理 -> Cache Management<br>系统日志 -> System log<br>在线升级 -> Online upgrade<br>系统配置 -> System Configuration<br>数据库备份 -> Database Backup<br>关于系统 -> About the System |

## 译法一致性问题（建议产品侧统一）

| 现状 | 建议 | 原因 |
| --- | --- | --- |
| Warehouse information | Repository | 指 Git 仓库，warehouse 是直译 |
| List of projects / List of scripts / List of Docker / List of files | Projects / Scripts / Docker / Files | 同层级风格不统一 |
| environement variable | Environment variables | 拼写错误（少一个 n），且与页面字段不一致 |
| My working space | My Workspace | 与 Workspace 术语不一致 |
| Online Construction | Online Build | 与页面内 Build List / Build History 不一致 |
| Monitoring and management | Monitoring | 冗长，且与 Monitor log 混用 |
| Document Management | File Management | 对应中文是「文件管理」，不是「文档管理」 |
| List of node scripts | Node scripts | 与 Node & Project 的 Node 保持一致 |

## 统计

- 菜单条目（含二级）：57
- 业务界面一级：10
- 系统管理一级：5
