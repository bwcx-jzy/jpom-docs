#!/usr/bin/env node
/**
 * inject-hreflang.mjs — 构建后为中文页/英文页注入 hreflang 互指
 *
 * VuePress 1 只支持页面级 meta 与 canonicalLink，不支持任意 <link>，
 * 所以在 dist 产出后统一注入（对爬虫有效，纯静态 HTML）。
 *
 * 映射规则：/pages/install/ <-> /en/pages/install/（英文 permalink = 「/en」+ 中文 permalink）
 * 只对「对侧页面真实存在」的 URL 注入，避免把 404 指给爬虫。
 *
 * 用法：node script/inject-hreflang.mjs dist https://jpom.top
 */
import fs from "node:fs";
import path from "node:path";

const dist = process.argv[2] || "dist";
const host = (process.argv[3] || "https://jpom.top").replace(/\/$/, "");

function walk(dir, out = []) {
  for (const name of fs.readdirSync(dir)) {
    const p = path.join(dir, name);
    const st = fs.statSync(p);
    if (st.isDirectory()) walk(p, out);
    else if (name === "index.html") out.push(p);
  }
  return out;
}

/** dist 文件 -> 站点路径，如 dist/en/pages/install/index.html -> /en/pages/install/ */
function toUrlPath(file) {
  const rel = path.relative(dist, path.dirname(file)).split(path.sep).join("/");
  return rel === "" ? "/" : `/${rel}/`;
}

const files = walk(dist);
const urls = new Set(files.map(toUrlPath));

const ALT = {
  "/": "/en/",
  "/en/": "/",
};
function counterpart(u) {
  if (ALT[u]) return ALT[u];
  return u.startsWith("/en/") ? u.slice(3) : `/en${u}`;
}

let touched = 0;
for (const file of files) {
  const url = toUrlPath(file);
  const other = counterpart(url);
  const hasOther = urls.has(other);
  const isEn = url === "/en/" || url.startsWith("/en/");
  const zh = isEn ? (hasOther ? other : null) : url;
  const en = isEn ? url : hasOther ? other : null;

  const links = [];
  if (zh) links.push(`<link rel="alternate" hreflang="zh-CN" href="${host}${zh}"/>`);
  if (en) links.push(`<link rel="alternate" hreflang="en-US" href="${host}${en}"/>`);
  if (zh || en) links.push(`<link rel="alternate" hreflang="x-default" href="${host}${zh || en}"/>`);
  if (!links.length) continue;

  let html = fs.readFileSync(file, "utf8");
  if (html.includes('hreflang="zh-CN"')) continue;
  const block = links.join("");
  const at = html.indexOf("</head>");
  if (at < 0) continue;
  html = html.slice(0, at) + block + html.slice(at);
  fs.writeFileSync(file, html);
  touched++;
}
console.log(`hreflang: ${touched} 个页面已注入（${files.length} 个页面扫描）`);
