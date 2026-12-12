# Shot manifest — 英文截图清单

> 每张英文截图 = 一条记录。这是「图 ↔ 页面 ↔ 数据集 ↔ 操作」的唯一事实源。
> 用途：`docs-shots.mjs` 按此驱动 Playwright 截图；门禁按此校验"英文页引用的每张图都已登记"。

## 目录

```
shot-manifest/en/
  00-index.json        # 章节索引：文档 -> manifest 文件
  getting-started.json # 按中文目录分批，便于多人并行
  build.json
  ...
```

## 单条记录字段

| 字段 | 必填 | 说明 |
| --- | --- | --- |
| `doc` | 是 | 对应的**中文**源文档路径（英文页镜像同位置） |
| `image` | 是 | 英文图输出路径，`/images-en/...`，**文件名与中文图完全一致** |
| `zhImage` | 是 | 原中文图路径，用于人工中英比对 |
| `kind` | 是 | `ui`（Jpom 界面，脚本重截）/ `thirdparty`（第三方控制台）/ `diagram`（架构流程图） |
| `route` | ui 必填 | 前端路由，如 `/build/list`；完整 URL = `<baseUrl>/#<route>` |
| `dataset` | ui 必填 | 演示数据集合名（由本地幂等种子脚本组合产出，种子脚本不随仓提交） |
| `preconditions` | 是 | 进入截图前必须成立的状态（节点在线、项目运行中…） |
| `steps` | 是 | 操作序列，纯文本，供执行器与人工共用 |
| `viewport` | 是 | 截图视口，默认 `{"width":1600,"height":1000}` |
| `clip` | 否 | 裁剪区域，`null` 表示整屏 |
| `assert` | 是 | 断言，至少含 `lang=en-US`；禁止出现 CJK 时可加 `no-cjk` |

## 示例

```json
{
  "doc": "docs/文档/040.节点&项目/10.项目管理.md",
  "images": [
    {
      "image": "/images-en/node-project/01-project-list.png",
      "zhImage": "/images/node-project/01-project-list.png",
      "kind": "ui",
      "route": "/node/project/list",
      "dataset": "en-demo-basic",
      "preconditions": ["demo-node-01 online", "demo-app running", "demo-api stopped"],
      "steps": ["wait rows >= 3", "click status filter -> Running"],
      "viewport": { "width": 1600, "height": 1000 },
      "clip": null,
      "assert": ["lang=en-US", "no-cjk"]
    }
  ]
}
```

## 英文演示数据（dataset 定义）

| dataset | 内容 |
| --- | --- |
| `en-demo-basic` | 1 节点（`demo-node-01` 在线）+ 3 项目（`demo-app` 运行中 / `demo-api` 已停止 / `demo-web` 启动失败） |
| `en-demo-build` | 4 条构建（成功 / 失败 / 构建中 / 未构建），分组 `Demo`，产物路径 `target/demo-app.jar` |
| `en-demo-assets` | SSH（在线 / 离线各一）、Docker（本机 + 远程）、FTP（在线 / 协议错误） |
| `en-demo-dsl` | 1 个 DSL 项目（`demo-nginx`），含启动 / 停止 / 状态脚本 |

种子实现：本地幂等演示数据脚本按上表组合调用（脚本不进公开仓），每套可重复执行，执行前会清理本套数据。

## 执行

```bash
# 用本地浏览器截图执行器（依赖 playwright-core，不随仓提交）按本目录 manifest 产出：
#   <executor> --manifest shot-manifest/en --out docs/.vuepress/public/images-en
```

## 校验

- 图片必须存在：`check-docs-site.py` S3 扩展覆盖 `images-en`。
- 无未登记图：每个英文页引用的 `/images-en/` 图都必须在某个 manifest 里出现（E5）。
- 英文界面：`assert` 含 `lang=en-US`；随机抽样 OCR 无 CJK。
