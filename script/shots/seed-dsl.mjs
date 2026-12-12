#!/usr/bin/env node
/**
 * seed-dsl.mjs — 建一个 Dsl 项目并启动（解锁 console / file / log 类截图）
 *
 * Dsl 项目的三个必要条件（文档 100.DSL说明/15 已写明）：
 *   1. 项目目录在授权目录内，且目录里至少有一个文件（空目录启动会被拒）
 *   2. dslContent 是 YAML，必须有 run.status（否则报「没有配置 run.status」）
 *   3. run.start/stop 用项目目录里的脚本执行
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
const root = arg('dir', path.resolve('.shots/projects'))
const projName = 'demo-app'

const PROJECT_SH = [
  '#!/bin/bash',
  'cd "$(dirname "$0")"',
  'case "$1" in',
  '  start)',
  '    if [ -f pid.txt ] && kill -0 $(cat pid.txt) 2>/dev/null; then echo already running; exit 0; fi',
  '    nohup bash -c \'while true; do echo "demo-app heartbeat $(date +%H:%M:%S)"; sleep 3; done\' > run.log 2>&1 &',
  '    echo $! > pid.txt',
  '    echo started ;;',
  // 官方协议：status 必须输出 running:<pid>，只写 running 会被判为未运行
  '  status)',
  '    if [ -f pid.txt ] && kill -0 $(cat pid.txt) 2>/dev/null; then echo "running:$(cat pid.txt)"; else echo stopped; fi ;;',
  '  stop)',
  '    [ -f pid.txt ] && kill $(cat pid.txt) 2>/dev/null; rm -f pid.txt; echo stopped ;;',
  '  *) echo "usage: $0 start|status|stop" ;;',
  'esac',
  '',
].join('\n')

// run.start/status/stop 是对象（BaseProcess），不是字符串：字段是 script / scriptId / scriptArgs
const DSL = [
  'run:',
  '  execPath: ./',
  '  start:',
  '    scriptId: project.sh',
  '    scriptArgs: start',
  '  status:',
  '    scriptId: project.sh',
  '    scriptArgs: status',
  '  stop:',
  '    scriptId: project.sh',
  '    scriptArgs: stop',
  '',
].join('\n')

async function main() {
  const dir = path.join(root, projName)
  fs.mkdirSync(dir, { recursive: true })
  fs.writeFileSync(path.join(dir, 'project.sh'), PROJECT_SH)
  fs.writeFileSync(path.join(dir, 'README.md'), '# demo-app\n')
  console.log('project dir: ' + dir)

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
  const node = ((nl.data && (nl.data.result || nl.data.list)) || [])[0]
  if (!node) { console.log('没有节点'); await browser.close(); return 1 }

  await call('post', '/node/system/whitelistDirectory_submit', { nodeId: node.id, machineId: node.machineId, project: root })

  const save = await call('post', '/node/manage/saveProject', {
    nodeId: node.id,
    id: 'demopp',
    name: projName,
    group: 'Demo',
    runMode: 'Dsl',
    whitelistDirectory: root + '/',
    lib: projName,
    dslContent: DSL,
    autoStart: 'false',
  })
  console.log('save dsl project: ' + JSON.stringify(save).slice(0, 300))

  // 参数名是 opt（ConsoleCommandOp 枚举：start/stop/status/restart），不是 action
  const start = await call('post', '/node/manage/operate', { nodeId: node.id, id: 'demopp', opt: 'start' })
  console.log('start: ' + JSON.stringify(start).slice(0, 300))
  await page.waitForTimeout(6000)
  const info = await call('post', '/node/manage/get_project_info', { nodeId: node.id, id: 'demopp' })
  console.log('info: ' + JSON.stringify(info).slice(0, 400))

  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
