#!/usr/bin/env node
/** seed-monitor.mjs — 造一条监控项（让监控列表/日志截图有内容） */
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
// playwright-core 不在站点依赖里：可用 PLAYWRIGHT_MODULES 指向任意已安装目录，否则按模块名解析
const E2E_MODULES = process.env.PLAYWRIGHT_MODULES || ''
const { chromium } = require(E2E_MODULES ? path.join(E2E_MODULES, 'playwright-core') : 'playwright-core')
function arg(n, d) { const i = process.argv.indexOf('--' + n); return i > -1 && process.argv[i + 1] ? process.argv[i + 1] : d }
const base = arg('base', 'http://127.0.0.1:2122')
const wsId = arg('workspace', 'DEFAULT')
const sessionFile = arg('session', '.shots/run/en-session.json')
async function main() {
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(fs.existsSync(sessionFile) ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  await page.goto(base + '/#/monitor/list', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(3000)
  const token = await page.evaluate(() => localStorage.getItem('Jpom-Token') || '')
  if (!token) { console.log('未登录'); await browser.close(); return 1 }
  const call = async (method, url, form) => (await (await page.request[method](base + url, { headers: { Authorization: token, workspaceId: wsId }, form })).json().catch(() => ({})))
  console.log('before: ' + JSON.stringify(await call('post', '/monitor/getMonitorList', {})).slice(0, 300))
  const nodes = await call('post', '/node/list_data.json', {})
  const node = ((nodes.data || {}).result || [])[0]
  console.log('node: ' + (node && node.id))
  const projects = JSON.stringify([{ projectId: 'demopp', nodeId: node && node.id, projectName: 'demo-app' }])
  // projects 是对象数组，必须走 JSON body（form 编码会被后端当成字符串，导致空指针）
  const res = await page.request.post(base + '/monitor/updateMonitor', {
    headers: { Authorization: token, workspaceId: wsId, 'Content-Type': 'application/json' },
    data: JSON.stringify({ name: 'demo-app watch', status: 'on', autoRestart: false, cycle: '60', projects: [{ projectId: 'demopp', nodeId: node && node.id, projectName: 'demo-app' }] }),
  })
  const save = await res.json().catch(() => ({}))
  console.log('save: ' + JSON.stringify(save).slice(0, 400))
  console.log('after: ' + JSON.stringify(await call('post', '/monitor/getMonitorList', {})).slice(0, 500))
  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}
main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
