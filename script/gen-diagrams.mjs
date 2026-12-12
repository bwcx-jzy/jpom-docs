// 生成中英两套「架构图 / 发展史时间线」SVG，并渲染 PNG（rsvg-convert 需可用）。
// 用法：node script/gen-diagrams.mjs
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";

const ROOT = path.resolve(import.meta.dirname, "..");
const ZH_IMG = path.join(ROOT, "docs/.vuepress/public/images");
const EN_IMG = path.join(ROOT, "docs/.vuepress/public/images-en");

const FONT = "'Noto Sans CJK SC','Noto Sans',sans-serif";

const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

function rect(x, y, w, h, o = {}) {
  const fill = o.fill || "#ffffff";
  const stroke = o.stroke || "#CBD5E1";
  const rx = o.rx === undefined ? 8 : o.rx;
  const sw = o.sw === undefined ? 1.5 : o.sw;
  const dash = o.dash ? ' stroke-dasharray="' + o.dash + '"' : "";
  return '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" rx="' + rx + '" fill="' + fill + '" stroke="' + stroke + '" stroke-width="' + sw + '"' + dash + "/>";
}

function txt(x, y, s, o = {}) {
  const size = o.size || 18;
  const weight = o.weight || "normal";
  const fill = o.fill || "#1F2937";
  const anchor = o.anchor || "middle";
  return '<text x="' + x + '" y="' + y + '" font-family="' + FONT + '" font-size="' + size + '" font-weight="' + weight + '" fill="' + fill + '" text-anchor="' + anchor + '">' + esc(s) + "</text>";
}

function vtext(x, y, s, o = {}) {
  const size = o.size || 21;
  const fill = o.fill || "#7C2D12";
  return '<text x="' + x + '" y="' + y + '" font-family="' + FONT + '" font-size="' + size + '" font-weight="bold" fill="' + fill + '" text-anchor="middle" transform="rotate(-90 ' + x + ' ' + y + ')">' + esc(s) + "</text>";
}

function chip(cx, cy, w, h, label, o = {}) {
  const size = o.size || 17;
  const fill = o.fill || "#F8FAFC";
  const stroke = o.stroke || "#C7D2FE";
  const color = o.color || "#1F2937";
  const weight = o.weight || "normal";
  return rect(cx - w / 2, cy - h / 2, w, h, { fill: fill, stroke: stroke, rx: 7, sw: 1.2 }) +
    txt(cx, cy + size * 0.36, label, { size: size, fill: color, weight: weight });
}

const svg = (w, h, body) => '<svg xmlns="http://www.w3.org/2000/svg" width="' + w + '" height="' + h + '" viewBox="0 0 ' + w + ' ' + h + '"><rect width="' + w + '" height="' + h + '" fill="#ffffff"/>' + body + "</svg>";

/* ------------------------------ 架构图 ------------------------------ */
const ARCH = {
  zh: {
    title: "Jpom 整体功能架构",
    sub: "2.11.x",
    layers: { access: "访问层", edge: "接入层", server: "服务端", channel: "通道", node: "节点侧" },
    access: ["浏览器（Vue 3 · 浅色/深色主题）", "开放接口调用方（Token）"],
    edge: ["HTTP REST / OpenAPI", "WebSocket（控制台 · 终端 · 日志）", "SSH 隧道（-L / -R / SOCKS5）"],
    groups: [
      { title: "业务模块（按工作空间隔离）", cols: 4,
        chips: ["节点项目", "SSH 项目", "DSL 项目", "在线构建", "流水线", "脚本 & 触发器", "文件中心", "版本快照"],
        hot: ["流水线", "SSH 项目", "在线构建"] },
      { title: "资产管理", cols: 5, chips: ["机器资产", "SSH 资产", "FTP 资产", "Docker / Swarm", "证书管理"] },
      { title: "系统与安全", cols: 6, chips: ["用户与权限", "审计日志", "系统配置", "在线升级", "OpenAPI", "AI 运维（MCP）"] },
      { title: "监控与告警", cols: 3, chips: ["项目状态与控制台", "系统监控", "邮件 / 钉钉 / 微信 / Webhook"] },
    ],
    base: "权限控制 · 操作与登录日志 · 数据库（H2 / MySQL / MariaDB / PostgreSQL）",
    channel: ["正向拉取（HTTP）", "反向隧道（插件端主动注册）", "SSH 直连（免插件端）"],
    nodes: [
      { title: "Java 插件端", lines: ["项目 / 脚本 / DSL", "文件 / 监控 / 在线升级"] },
      { title: "Go 插件端（2.11.x 新增）", lines: ["项目 / 脚本 / 构建", "隧道 / 轻量部署"], hot: true },
      { title: "无插件端", lines: ["SSH 项目（生命周期脚本）", "FTP 发布"], hot: true },
    ],
  },
  en: {
    title: "Jpom architecture",
    sub: "2.11.x",
    layers: { access: "Access", edge: "Edge", server: "Server", channel: "Channel", node: "Node side" },
    access: ["Browser (Vue 3 · light / dark)", "OpenAPI caller (token)"],
    edge: ["HTTP REST / OpenAPI", "WebSocket (console · terminal · log)", "SSH tunnel (-L / -R / SOCKS5)"],
    groups: [
      { title: "Delivery modules (isolated per workspace)", cols: 4,
        chips: ["Node projects", "SSH projects", "DSL projects", "Online build", "Pipeline", "Scripts & triggers", "File center", "Version snapshots"],
        hot: ["Pipeline", "SSH projects", "Online build"] },
      { title: "Assets", cols: 5, chips: ["Machine assets", "SSH assets", "FTP assets", "Docker / Swarm", "Certificates"] },
      { title: "System & security", cols: 6, chips: ["Users & permissions", "Audit log", "System settings", "Online upgrade", "OpenAPI", "AI Ops (MCP)"] },
      { title: "Monitoring & alerts", cols: 3, chips: ["Project state & console", "System metrics", "Email / DingTalk / WeChat / Webhook"] },
    ],
    base: "Permission control · Operation & login logs · H2 / MySQL / MariaDB / PostgreSQL",
    channel: ["Pull (HTTP)", "Reverse tunnel (agent-initiated)", "SSH direct (agentless)"],
    nodes: [
      { title: "Java agent", lines: ["Projects / scripts / DSL", "Files / monitoring / upgrade"] },
      { title: "Go agent (new in 2.11.x)", lines: ["Projects / scripts / builds", "Tunnels / lightweight install"], hot: true },
      { title: "Agentless", lines: ["SSH projects (lifecycle scripts)", "FTP release"], hot: true },
    ],
  },
};

function buildArch(cfg, lang) {
  const W = 1240;
  const PAD = 26;
  const LABEL_W = 116;
  const X0 = PAD + LABEL_W + 16;
  const CW = W - X0 - PAD;
  const rowH = 84;
  const chipH = 44;
  const zh = lang === 'zh';
  const head = [];
  const body = [];
  const layerBars = [];

  head.push(rect(PAD, 22, W - PAD * 2, 76, { fill: '#EEF2FF', stroke: '#C7D2FE', rx: 10 }));
  head.push(txt(W / 2, 60, cfg.title, { size: 34, weight: 'bold', fill: '#1E3A8A' }));
  head.push(txt(W / 2, 86, cfg.sub, { size: 17, fill: '#64748B' }));

  let y = 118;
  const layer = (name, h) => layerBars.push({ name: name, y: y, h: h });
  const band = (list, opt) => {
    const n = list.length;
    const gap = opt.gap;
    const w = (CW - 32 - gap * (n - 1)) / n;
    list.forEach((item, i) => body.push(chip(X0 + 16 + w / 2 + i * (w + gap), y + opt.h / 2, w, chipH, item, opt.chip)));
  };

  // 访问层
  layer(cfg.layers.access, rowH);
  body.push(rect(X0, y, CW, rowH, { fill: '#F8FAFC', stroke: '#D6DEEA', rx: 10, dash: '6 5' }));
  band(cfg.access, { h: rowH, gap: 16, chip: { size: zh ? 18 : 16, fill: '#EFF6FF', stroke: '#93C5FD' } });
  y += rowH + 16;

  // 接入层
  layer(cfg.layers.edge, rowH);
  body.push(rect(X0, y, CW, rowH, { fill: '#FFFBEB', stroke: '#FDE68A', rx: 10, dash: '6 5' }));
  band(cfg.edge, { h: rowH, gap: 14, chip: { size: zh ? 17 : 15, fill: '#FEF3C7', stroke: '#FCD34D' } });
  y += rowH + 16;

  // 服务端：先量出各分组位置，再按「背景 -> 标题 -> 卡片」顺序绘制
  const serverTop = y;
  const innerX = X0 + 16;
  const innerW = CW - 32;
  const groups = [];
  let sy = y + 40;
  cfg.groups.forEach((g) => {
    const rows = Math.ceil(g.chips.length / g.cols);
    const gap = 12;
    const w = (innerW - gap * (g.cols - 1)) / g.cols;
    groups.push({ g: g, titleY: sy - 12, w: w, gap: gap, top: sy });
    sy += 16 + rows * (chipH + 8) + 26;
  });
  const baseY = sy;
  const serverBottom = baseY + 54;

  body.push(rect(X0, serverTop, CW, serverBottom - serverTop + 12, { fill: '#F5F3FF', stroke: '#C4B5FD', rx: 10, dash: '6 5' }));
  groups.forEach((it) => {
    body.push(txt(innerX + 4, it.titleY, it.g.title, { size: 18, weight: 'bold', fill: '#5B21B6', anchor: 'start' }));
    it.g.chips.forEach((c, i) => {
      const r = Math.floor(i / it.g.cols), col = i % it.g.cols;
      const cx = innerX + it.w / 2 + col * (it.w + it.gap);
      const cy = it.top + 16 + r * (chipH + 8) + chipH / 2;
      const isHot = (it.g.hot || []).indexOf(c) >= 0;
      body.push(chip(cx, cy, it.w, chipH, c, {
        size: zh ? 17 : 15,
        fill: isHot ? '#EDE9FE' : '#F8FAFC',
        stroke: isHot ? '#A78BFA' : '#C7D2FE',
        weight: isHot ? 'bold' : 'normal',
        color: isHot ? '#5B21B6' : '#1F2937',
      }));
    });
  });
  body.push(rect(innerX, baseY, innerW, 40, { fill: '#FFFFFF', stroke: '#DDD6FE', rx: 8 }));
  body.push(txt(innerX + innerW / 2, baseY + 26, cfg.base, { size: zh ? 17 : 15, fill: '#4C1D95' }));
  layer(cfg.layers.server, serverBottom + 12 - serverTop);
  y = serverBottom + 28;

  // 通道
  layer(cfg.layers.channel, 78);
  body.push(rect(X0, y, CW, 78, { fill: '#ECFEFF', stroke: '#A5F3FC', rx: 10, dash: '6 5' }));
  band(cfg.channel, { h: 78, gap: 14, chip: { size: zh ? 17 : 15, fill: '#CFFAFE', stroke: '#67E8F9' } });
  y += 78 + 16;

  // 节点侧
  const nodeH = 176;
  layer(cfg.layers.node, nodeH);
  body.push(rect(X0, y, CW, nodeH, { fill: '#F0FDF4', stroke: '#BBF7D0', rx: 10, dash: '6 5' }));
  {
    const n = cfg.nodes.length, gap = 16, w = (CW - 32 - gap * (n - 1)) / n;
    cfg.nodes.forEach((nd, i) => {
      const bx = X0 + 16 + i * (w + gap);
      body.push(rect(bx, y + 16, w, nodeH - 32, { fill: '#FFFFFF', stroke: nd.hot ? '#4ADE80' : '#BBF7D0', rx: 9 }));
      body.push(txt(bx + w / 2, y + 46, nd.title, { size: zh ? 19 : 17, weight: 'bold', fill: '#166534' }));
      nd.lines.forEach((l, k) => body.push(txt(bx + w / 2, y + 78 + k * 27, l, { size: zh ? 16 : 14, fill: '#334155' })));
    });
  }
  y += nodeH + 22;

  // 图层竖排标签放最上层
  layerBars.forEach((lb) => {
    body.push(rect(PAD, lb.y, LABEL_W, lb.h, { fill: '#FDBA74', stroke: '#FB923C', rx: 8 }));
    body.push(vtext(PAD + LABEL_W / 2, lb.y + lb.h / 2, lb.name, { size: 21 }));
  });

  return svg(W, y, head.join('') + body.join(''));
}

/* ------------------------------ 发展史时间线 ------------------------------ */
const TL = {
  zh: {
    rows: [
      [
        ["2017年09月", "诞生", ["第一个 commit"]],
        ["2019年01月", "v1.0", ["正式开源发版"]],
        ["2019年03月", "荣获 GVP", ["Gitee 最有价值项目"]],
        ["2019年04月", "v2.4.0", ["支持多节点管理"]],
        ["2021年03月", "v2.5.0", ["Vue2 重写 UI", "加入 Dromara 社区"]],
        ["2021年07月", "v2.6.0", ["支持 H2 数据库"]],
        ["2021年11月", "v2.7.0", ["替代 JSON 文件存储"]],
        ["2021年12月", "v2.8.0", ["引入工作空间概念", "支持容器安装"]],
        ["2022年02月", "v2.8.8", ["容器管理 / 容器构建"]],
        ["2022年06月", "v2.9.0", ["H2 数据库不兼容更新"]],
      ],
      [
        ["2022年08月", "v2.9.7", ["启用独立下载站点"]],
        ["2022年12月", "v2.10.0", ["下线 JSON 存储", "支持 MySQL（v2.10.9）"]],
        ["2023年03月", "v2.10.37", ["开启 beta 计划"]],
        ["2024年01月", "v2.11.0", ["全新 UI 与主题", "资产 / 概览总览"]],
        ["2024年12月", "v2.11.11", ["常规功能迭代"]],
        ["2025年05月", "v2.11.12", ["常规功能迭代"]],
        ["2026年02月", "暂停迭代", ["常规功能迭代暂停", "安全修复继续"], "2026年02月05日"],
        ["2026年11月", "恢复更新", ["AI 辅助开发", "安全优先 → BUG 其次"], "2026年11月02日"],
        ["2026年11月", "v2.11.13", ["安全版本 · 修复 3 个 CVE"], "2026年11月07日"],
        ["2026年11月", "v2.11.15", ["SSH 项目管理", "发布任一目标失败即终止"], "2026年11月24日"],
        ["2026年12月", "v2.11.16", ["流水线模块", "SSH 隧道 / 会话回放"], "2026年12月04日"],
      ],
    ],
  },
  en: {
    rows: [
      [
        ["Sep 2017", "Born", ["first commit"]],
        ["Jan 2019", "v1.0", ["first public release"]],
        ["Mar 2019", "GVP", ["Gitee Most Valuable Project"]],
        ["Apr 2019", "v2.4.0", ["multi-node management"]],
        ["Mar 2021", "v2.5.0", ["Vue 2 UI rewrite", "joined dromara"]],
        ["Jul 2021", "v2.6.0", ["H2 database support"]],
        ["Nov 2021", "v2.7.0", ["JSON storage replaced"]],
        ["Dec 2021", "v2.8.0", ["workspace concept", "container install"]],
        ["Feb 2022", "v2.8.8", ["containers & builds"]],
        ["Jun 2022", "v2.9.0", ["H2 incompatible update"]],
      ],
      [
        ["Aug 2022", "v2.9.7", ["standalone download site"]],
        ["Dec 2022", "v2.10.0", ["JSON storage retired", "MySQL (v2.10.9)"]],
        ["Mar 2023", "v2.10.37", ["beta programme"]],
        ["Jan 2024", "v2.11.0", ["new UI and themes", "asset overview"]],
        ["Dec 2024", "v2.11.11", ["routine releases"]],
        ["May 2025", "v2.11.12", ["routine releases"]],
        ["Feb 2026", "Paused", ["feature work paused", "security fixes continue"], "2026-02-05"],
        ["Nov 2026", "Resumed", ["AI-assisted dev", "security first"], "2026-11-02"],
        ["Nov 2026", "v2.11.13", ["security release, 3 CVEs"], "2026-11-07"],
        ["Nov 2026", "v2.11.15", ["SSH projects", "fail-fast release"], "2026-11-24"],
        ["Dec 2026", "v2.11.16", ["pipeline module", "SSH tunnels, session replay"], "2026-12-04"],
      ],
    ],
  },
};

const TL_STYLE = {
  '暂停迭代': { fill: '#FEE2E2', stroke: '#F87171', color: '#991B1B' },
  'Paused': { fill: '#FEE2E2', stroke: '#F87171', color: '#991B1B' },
  '恢复更新': { fill: '#DCFCE7', stroke: '#4ADE80', color: '#166534' },
  'Resumed': { fill: '#DCFCE7', stroke: '#4ADE80', color: '#166534' },
  'v2.11.13': { fill: '#FEF3C7', stroke: '#F59E0B', color: '#92400E' },
};

function buildTimeline(cfg, lang) {
  const W = 2600;
  const LEFT = 156, RIGHT = W - 156;
  const chipW = 232, chipH = 86;
  const out = [];
  let rowTop = 34;
  let bottom = 0;
  const zh = lang === 'zh';

  cfg.rows.forEach((nodes, ri) => {
    const n = nodes.length;
    const step = (RIGHT - LEFT) / (n - 1);
    const axisY = rowTop + 190;

    out.push('<line x1="' + (LEFT - 24) + '" y1="' + axisY + '" x2="' + (RIGHT + 24) + '" y2="' + axisY + '" stroke="#94A3B8" stroke-width="2.5" stroke-dasharray="12 9"/>');
    out.push('<polygon points="' + (RIGHT + 24) + ',' + axisY + ' ' + (RIGHT + 2) + ',' + (axisY - 10) + ' ' + (RIGHT + 2) + ',' + (axisY + 10) + '" fill="#94A3B8"/>');

    nodes.forEach((node, i) => {
      const label = node[0], version = node[1], details = node[2], exact = node[3];
      const x = LEFT + i * step;
      const st = TL_STYLE[version] || {};
      const chipCy = axisY - 138;

      out.push('<line x1="' + x + '" y1="' + (chipCy + chipH / 2) + '" x2="' + x + '" y2="' + (axisY - 11) + '" stroke="' + (st.stroke || '#93C5FD') + '" stroke-width="2"/>');
      out.push(rect(x - chipW / 2, chipCy - chipH / 2, chipW, chipH, { fill: st.fill || '#EFF6FF', stroke: st.stroke || '#93C5FD', rx: 14, sw: 2 }));
      out.push(txt(x, chipCy - 11, label, { size: zh ? 26 : 25, weight: 'bold', fill: st.color || '#1E3A8A' }));
      out.push(txt(x, chipCy + 25, version, { size: zh ? 23 : 20, weight: 'bold', fill: st.color || '#2563EB' }));
      out.push('<circle cx="' + x + '" cy="' + axisY + '" r="9" fill="#ffffff" stroke="' + (st.stroke || '#3B82F6') + '" stroke-width="4"/>');

      details.forEach((d, k) => out.push(txt(x, axisY + 44 + k * 30, d, { size: zh ? 21 : 19, fill: '#475569' })));
      if (exact) out.push(txt(x, axisY + 44 + details.length * 30, exact, { size: 18, fill: '#94A3B8' }));
    });

    if (ri === 0) {
      const ey = axisY + 110;
      out.push('<path d="M ' + (RIGHT + 10) + ' ' + (axisY + 8) + ' C ' + (RIGHT + 70) + ' ' + (axisY + 140) + ', ' + (LEFT - 70) + ' ' + (ey + 40) + ', ' + LEFT + ' ' + (ey + 66) + '" fill="none" stroke="#CBD5E1" stroke-width="2.5" stroke-dasharray="9 8"/>');
      out.push('<polygon points="' + LEFT + ',' + (ey + 76) + ' ' + (LEFT - 4) + ',' + (ey + 54) + ' ' + (LEFT + 16) + ',' + (ey + 60) + '" fill="#CBD5E1"/>');
    }
    rowTop += 380;
    bottom = Math.max(bottom, axisY + 44 + 3 * 30 + 24);
  });

  return svg(W, bottom + 44, out.join(''));
}

/* ------------------------------ 输出 ------------------------------ */
function emit(name, dir, body, zoom) {
  const svgPath = path.join(dir, name + '.svg');
  const pngPath = path.join(dir, name + '.png');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(svgPath, body);
  execFileSync('rsvg-convert', ['-z', String(zoom), '-o', pngPath, svgPath]);
  console.log('rendered', path.relative(ROOT, pngPath), fs.statSync(pngPath).size + ' bytes');
}

emit('jpom-func-arch', ZH_IMG, buildArch(ARCH.zh, 'zh'), 2);
emit('jpom-func-arch', EN_IMG, buildArch(ARCH.en, 'en'), 2);
emit('time-line', ZH_IMG, buildTimeline(TL.zh, 'zh'), 1);
emit('time-line', EN_IMG, buildTimeline(TL.en, 'en'), 1);