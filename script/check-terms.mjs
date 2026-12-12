#!/usr/bin/env node
/**
 * check-terms.mjs — 英文站正文术语与中文残留检查
 *
 * 规则来源：i18n/glossary-en.md
 * 用法：node script/check-terms.mjs docs/docs/en
 * 退出码：0 通过；1 有 FAIL
 */
import fs from "node:fs";
import path from "node:path";

const root = process.argv[2] || "docs/en";

// 禁用译法：正则 -> 说明
const BANNED = [
  [/work\s+space/i, "用 Workspace，不写 work space"],
  [/\bnode ?server\b/i, "Node 不写 node server"],
  [/\boutput file\b/i, "产物统一为 Artifact"],
];
// 允许保留中文的上下文（专有名词、社区名、扫码等）
const CJK_ALLOW = [/Jpom 中文社区/, /微信/, /公众号/, /赞赏/, /赞助/, /周边/];
// 中文标点（英文正文不该出现）
const CJK_PUNCT = /[，。：；！？（）【】“”‘’、]/;

function walk(dir) {
  const out = [];
  for (const name of fs.readdirSync(dir)) {
    const p = path.join(dir, name);
    const st = fs.statSync(p);
    if (st.isDirectory()) out.push(...walk(p));
    else if (name.endsWith(".md")) out.push(p);
  }
  return out;
}

function stripCode(text) {
  // 去掉围栏代码块与行内代码，只检查正文
  return text
    .replace(/^---[\s\S]*?\n---/m, "") // front matter
    .replace(/```[\s\S]*?```/g, "")
    .replace(/`[^`\n]*`/g, "")
    .replace(/\]\\([^)]*\\)/g, "]()"); // 链接地址
}

const fails = [];
let files = 0;
for (const file of walk(root)) {
  files++;
  const raw = fs.readFileSync(file, "utf8");
  const body = stripCode(raw);
  const lines = body.split("\n");
  lines.forEach((line, i) => {
    if (CJK_ALLOW.some((re) => re.test(line))) return;
    const cjk = line.match(/[\u4e00-\u9fff]+/g);
    if (cjk) fails.push({ file, line: i + 1, rule: "CJK", detail: cjk.join(",") });
    else if (CJK_PUNCT.test(line)) fails.push({ file, line: i + 1, rule: "CJK_PUNCT", detail: line.trim().slice(0, 60) });
    for (const [re, msg] of BANNED) {
      if (re.test(line)) fails.push({ file, line: i + 1, rule: "TERM", detail: msg });
    }
  });
}

if (fails.length) {
  console.log(`FAIL  ${fails.length} 处，涉及 ${files} 篇英文文档`);
  for (const f of fails.slice(0, 40)) console.log(`  ${f.file}:${f.line} [${f.rule}] ${f.detail}`);
  if (fails.length > 40) console.log(`  ... 其余 ${fails.length - 40} 条省略`);
  process.exit(1);
} else {
  console.log(`PASS  ${files} 篇英文文档：无中文残留、无禁用译法`);
}
