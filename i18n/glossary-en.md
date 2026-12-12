# 英文文档术语表（English glossary）

> 用途：英文站翻译与**截图**的唯一用词来源。正文、图片里的界面文字、导航条目必须一致。
> 依据：`jpom-parent/web-vue/src/i18n/locales/en_us.json`（3620 键，已 100% 覆盖）、`jpom-parent/modules/common/src/main/resources/i18n/messages_en_US.properties`。
> 维护规则：**界面用词优先**。本文档若与界面冲突，先按界面写，同时登记到 §4 待修正清单。

---

## 1. 核心名词（必须统一）

| 中文 | 英文（规范） | 界面实测用词 | 备注 |
| --- | --- | --- | --- |
| 服务端 | Server | `server` | 指 `server.jar` 进程与控制台 |
| 插件端 | Agent | `Agent` / `Java agent` / `Go agent` | 不写 "plugin"、"client"。注意：**构建插件**（java/maven/node 等）在英文界面里就叫 plugin，不要混淆 |
| 节点 | Node | `Node` | 一个 agent 实例 |
| 项目 | Project | `Project` | 被节点托管的进程/服务 |
| 构建 | Build | `Build` | 一次构建用 "a build"，编号 `#1` |
| 工作空间 | Workspace | `Workspace` / `Workspaces` | 不写 "work space" |
| 集群 | Cluster | `cluster` | Docker Swarm 场景写 `Swarm` |
| 资产 | Asset | `Asset` | SSH / Docker / FTP 资源的统称 |
| 机器 | Machine | `Machine` / `Machines` | 与 Node 区分：Machine 是物理/虚拟主机 |
| 脚本 | Script | `Script` / `Scripts` | 脚本库 `Script library` |
| 容器 | Container | `Container` | |
| 仓库 | Repository | `Repository` | Git 仓库 |
| 流水线 | Pipeline | `Pipeline` | 2.11+ 新模块 |
| 监控 | Monitor | `monitor` | 名词场景用 `Monitoring`，动词 `Monitor` |
| 日志 | Log | `log` | 构建日志 `Build log` |
| 回滚 | Rollback | `Rollback` / `Roll back` | 按钮用 `Roll back`，名词用 `Rollback` |
| 触发器 | Trigger | `Trigger` | |
| 权限 | Permission | `permission` | |
| 令牌 | Token | `token` | |
| 状态 | Status | `Status` | |
| 运行中 | Running | `Running` | |
| 已停止 | Stopped | `Stopped` | |
| 在线 / 离线 | Online / Offline | `Offline` / `online` | |
| 备份 | Backup | `backups` | |
| 升级 | Upgrade | `upgrade` | |
| 迁移 | Migration / Migrate | `migrate` | 名词 `Migration`，动作 `Migrate` |
| 产物 | **Artifact** | `product` | ⚠️ 见 §4，文档统一用 Artifact |

## 2. 动作词（按钮 / 菜单）

| 中文 | 英文 |
| --- | --- |
| 新增 | Add |
| 编辑 | Edit |
| 删除 | Delete |
| 保存 | Save |
| 取消 | Cancel |
| 确认 | Confirm |
| 搜索 | Search |
| 刷新 | Refresh |
| 更多 | More |
| 启动 / 停止 / 重启 | Start / Stop / Restart |
| 发布 | Release |
| 部署 | Deploy |
| 分配 | Assign |
| 授权 | Authorize |
| 导入 / 导出 | Import / Export |
| 批量操作 | Batch operations |

## 3. 写作规范

1. **大小写**：界面标签用 Title Case（`Build List`、`Node Project`），正文句中使用小写（`create a build`）。
2. **路径**：菜单路径用 ` → ` 连接，且与英文界面一致：`Node & Projects → Projects`。中文站的 `节点&项目` 对应 `Node & Projects`。
3. **端口/文件**：`server.jar`、`agent.jar`、`2122`、`/opt/jpom-server` 一律保持原样，不翻译、不本地化。
4. **代码块**：命令、YAML、DSL 配置**逐字符保持**，只翻译注释。
5. **版本号**：`v2.11.x` 小写 v，与中文站一致。
6. **禁用译法**：plugin（→ Agent）、node server（→ Node）、work space（→ Workspace）、artifact 以外的"product/output file"（→ Artifact）。

## 4. 待修正清单（界面与文档不一致）

| 位置 | 现状 | 建议 | 影响 |
| --- | --- | --- | --- |
| 构建列表列名"产物" | 界面 `product`（实测截图确认） | 改 `Artifact` | 英文文档与截图会不一致，需产品侧改 key 或文档让步 |
| 告警相关 | 语言包中未见 `alert` 独立值 | 确认监控告警模块是否已接 i18n | 截图可能出现中文/缺失 |
| 左侧菜单 | 英文下被截断：`System Manage…` / `Online Constr…` | 侧栏最小宽度按语言适配 | 英文截图观感差、菜单名不可读 |
| 工作空间切换 | 英文界面仍显示中文「默认」 | 该名称来自用户数据，截图数据集改用 `Default Workspace` | 英文截图混入中文，抽样会失败 |
| 逻辑节点 | 界面 `Logical node` | 与 `Build node` 区分并在本文档登记 | 正文需与界面对应，避免混用 |

## 5. 校验方式

翻译入库前跑一次术语检查（正文命中禁用译法即失败）：

```bash
# 在 docs 仓库根执行
node script/check-terms.mjs docs/en
```

脚本规则见 `script/check-terms.mjs`：读取本表 §1/§2 的规范词，检查英文页正文（排除代码块）是否出现禁用译法与中文残留。
