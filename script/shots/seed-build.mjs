#!/usr/bin/env node
/**
 * seed-build.mjs — 造一条真实的构建记录（解锁构建历史类截图）
 *
 * 前提：本机已有 bare git 仓库 .shots/git/demo-app.git（含 build.sh，产物 build.marker）。
 * 步骤：登录 -> 建仓库信息 -> 建构建 -> 执行一次 -> 轮询状态。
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
const repoName = arg('repo', 'demo-app')
const gitUrl = arg('git', path.resolve('.shots/git/demo-app.git'))

async function main() {
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(fs.existsSync(sessionFile) ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  await page.goto(base + '/#/build/list-info', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(3500)
  const token = await page.evaluate(() => localStorage.getItem('Jpom-Token') || '')
  if (!token) { console.log('未登录：先跑 capture.mjs'); await browser.close(); return 1 }
  const call = async (method, url, form) => {
    const res = await page.request[method](base + url, { headers: { Authorization: token, workspaceId: wsId }, form })
    return await res.json().catch(() => ({ code: -1 }))
  }

  const repo = await call('post', '/build/repository/edit', {
    name: repoName, gitUrl, repoType: '0', protocol: '0',
  })
  console.log('repository: ' + JSON.stringify(repo).slice(0, 200))

  const repoList = await call('post', '/build/repository/list', {})
  const repos = (repoList.data && (repoList.data.result || repoList.data.list)) || []
  const myRepo = repos.find((r) => r.name === repoName) || repos[0]
  console.log('repo list: ' + JSON.stringify(repos.map((r) => ({ id: r.id, name: r.name }))).slice(0, 300))
  if (!myRepo) { console.log('未拿到仓库 id，退出'); await browser.close(); return 1 }

  const build = await call('post', '/build/edit', {
    name: repoName + ' release',
    repositoryId: myRepo.id,
    script: 'sh build.sh',
    resultDirFile: 'build.marker',
    releaseMethod: '0',
    branchName: 'master',
    group: 'Demo',
    repoType: '0',
    buildMode: '0',
    buildNodeId: '',
  })
  console.log('build edit: ' + JSON.stringify(build).slice(0, 300))

  const list = await call('post', '/build/list', {})
  const rows = (list.data && (list.data.result || list.data.list)) || []
  console.log('build list: ' + JSON.stringify(rows.map((r) => ({ id: r.id, name: r.name, status: r.status }))).slice(0, 400))
  const myBuild = rows.find((r) => r.name === repoName + ' release')
  if (!myBuild) { console.log('未拿到构建 id'); await browser.close(); return 1 }

  const start = await call('post', '/build/manage/start', { id: myBuild.id })
  console.log('start build: ' + JSON.stringify(start).slice(0, 300))

  for (let i = 0; i < 20; i++) {
    await page.waitForTimeout(3000)
    const l2 = await call('post', '/build/list', {})
    const r2 = ((l2.data && (l2.data.result || l2.data.list)) || []).find((r) => r.id === myBuild.id)
    console.log('poll ' + i + ' status=' + (r2 && r2.status))
    if (r2 && (r2.status === 1 || r2.status === 2)) break
  }

  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
