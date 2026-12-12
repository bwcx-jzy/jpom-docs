#!/usr/bin/env node
/**
 * seed-node.mjs — 给英文截图环境加一台真实机器资产（agent 已在本机 2123 运行）
 *
 * Jpom 2.11 的模型：机器资产（machine）-> 分配到工作空间 -> 成为节点（node）。
 * 所以这里走 /system/assets/machine/* 接口，而不是旧的 /node/save.json。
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
// 注意：jpomUrl 只写 host:port，协议由 jpomProtocol 提供；写成 http://... 会被当成 hostname "http"
const nodeUrl = arg('url', '127.0.0.1:2123')
const name = arg('name', 'demo-node-01')
const agentUser = arg('user', 'jpomAgent')
const agentPwd = arg('pwd', 'jpomAgentPwd')
const wsId = arg('workspace', 'DEFAULT')
const sessionFile = arg('session', '.shots/run/en-session.json')

async function main() {
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(fs.existsSync(sessionFile) ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  await page.goto(base + '/#/system/assets/machine-list', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(3500)

  const token = await page.evaluate(() => localStorage.getItem('Jpom-Token') || '')
  if (!token) { console.log('未登录，先跑 capture.mjs'); await browser.close(); return 1 }
  const call = async (method, url, form) => {
    const res = await page.request[method](base + url, { headers: { Authorization: token, workspaceId: wsId }, form })
    return await res.json().catch(() => ({ code: -1 }))
  }

  console.log('before: ' + JSON.stringify(await call('post', '/system/assets/machine/list-data', {})).slice(0, 300))

  const edit = await call('post', '/system/assets/machine/edit', {
    name,
    groupName: 'Demo',
    connectMode: '0',
    jpomProtocol: 'http',
    jpomUrl: nodeUrl,
    jpomUsername: agentUser,
    jpomPassword: agentPwd,
    cycle: '10',
    openStatus: 'on',
  })
  console.log('edit machine: ' + JSON.stringify(edit).slice(0, 300))

  const after = await call('post', '/system/assets/machine/list-data', {})
  console.log('after: ' + JSON.stringify(after).slice(0, 600))

  const rows = ((after.data && (after.data.result || after.data.list)) || [])
  const row = rows[0]
  if (row && row.id) {
    const dist = await call('post', '/system/assets/machine/distribute', { ids: row.id, workspaceId: wsId })
    console.log('distribute: ' + JSON.stringify(dist).slice(0, 200))
  }
  const nodes = await call('post', '/node/list_data.json', {})
  console.log('nodes: ' + JSON.stringify(nodes).slice(0, 600))

  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
