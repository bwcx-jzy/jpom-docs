#!/usr/bin/env node
/**
 * seed-project.mjs — 配白名单目录 + 建一个节点项目（解锁项目列表类截图）
 *
 * 依赖链：agent 白名单目录 -> 项目可创建 -> (Dsl)可启动 -> 有日志。
 * 本脚本完成前两环，第三个环（启动）留给 Dsl 项目。
 */
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'

const require = createRequire(import.meta.url)
// playwright-core 不在站点依赖里：可用 PLAYWRIGHT_MODULES 指向任意已安装目录，否则按模块名解析
const E2E_MODULES = process.env.PLAYWRIGHT_MODULES || ''
const { chromium } = require(E2E_MODULES ? path.join(E2E_MODULES, 'playwright-core') : 'playwright-core')

function arg(name, def) {
  const i = process.argv.indexOf('--' + name)
  return i > -1 && process.argv[i + 1] ? process.argv[i + 1] : def
}
const base = arg('base', 'http://127.0.0.1:2122')
const wsId = arg('workspace', 'DEFAULT')
const sessionFile = arg('session', '.shots/run/en-session.json')
const projDir = arg('dir', path.resolve('.shots/projects'))

async function main() {
  fs.mkdirSync(projDir, { recursive: true })
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(fs.existsSync(sessionFile) ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  await page.goto(base + '/#/node/search', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(3500)
  const token = await page.evaluate(() => localStorage.getItem('Jpom-Token') || '')
  if (!token) { console.log('未登录'); await browser.close(); return 1 }
  const call = async (method, url, form) => {
    const res = await page.request[method](base + url, { headers: { Authorization: token, workspaceId: wsId }, form })
    return await res.json().catch(() => ({ code: -1 }))
  }

  const nl = await call('post', '/node/list_data.json', {})
  const nodes = (nl.data && (nl.data.result || nl.data.list)) || []
  const node = nodes[0]
  console.log('nodes: ' + JSON.stringify(nodes.map((n) => ({ id: n.id, name: n.name, machineId: n.machineId }))))
  if (!node) { console.log('没有节点，先跑 seed-node.mjs'); await browser.close(); return 1 }

  const wl = await call('post', '/node/system/whitelistDirectory_submit', {
    nodeId: node.id, machineId: node.machineId, project: projDir,
  })
  console.log('whitelist: ' + JSON.stringify(wl).slice(0, 200))

  const proj = await call('post', '/node/manage/saveProject', {
    nodeId: node.id,
    id: 'demoweb',
    name: 'demo-web',
    group: 'Demo',
    runMode: 'File',
    whitelistDirectory: projDir,
    lib: 'demo-web',
    autoStart: 'false',
  })
  console.log('save project: ' + JSON.stringify(proj).slice(0, 300))

  const list = await call('post', '/node/project_list', { nodeId: node.id })
  console.log('project list: ' + JSON.stringify(list).slice(0, 500))

  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
