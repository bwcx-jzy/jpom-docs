#!/usr/bin/env node
/**
 * seed-en-data.mjs — 把演示数据英文化（英文站截图前置）
 *
 * 已由 probe-routes.mjs 证实：英文界面里几乎所有中文残留都来自「演示数据名」
 * （默认工作空间 = 默认、默认集群 = 默认集群）。本脚本把它们改成英文，
 * 使界面与截图达到「零中文」。
 *
 * 用法：node script/shots/seed-en-data.mjs [--base http://127.0.0.1:2122]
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
const sessionFile = arg('session', '.shots/run/en-session.json')
const WS_NAME = arg('ws', 'Default Workspace')
const CLUSTER_NAME = arg('cluster', 'Default Cluster')

async function login(page) {
  await page.goto(base + '/#/login', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(2500)
  await page.locator('input[formcontrolname="loginName"], input[autocomplete="true"]:not([type=password])').first().fill('jpom')
  await page.locator('input[type=password]').first().fill('jpom12345')
  await page.locator('.btn-login').first().click()
  await page.waitForTimeout(4500)
}

async function main() {
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(fs.existsSync(sessionFile) ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  if (!fs.existsSync(sessionFile)) await login(page)
  await page.goto(base + '/#/overview', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(3500)

  const token = await page.evaluate(() => {
    const out = {}
    for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i); out[k] = localStorage.getItem(k) }
    return out
  })
  const tokenKey = token['Jpom-Token'] ? 'Jpom-Token' : Object.keys(token).find((k) => /token/i.test(k) && !/long-term/i.test(k))
  let tokenVal = tokenKey ? (token[tokenKey] || '') : ''
  console.log('raw ' + tokenKey + ' = ' + tokenVal.slice(0, 120))
  try { const o = JSON.parse(tokenVal); tokenVal = o.token || o.value || o.accessToken || tokenVal } catch (e) {}
  tokenVal = String(tokenVal).replace(/^"|"$/g, '')
  console.log('localStorage keys: ' + Object.keys(token).join(', '))
  if (!tokenVal) { console.log('未取到 token，退出'); await browser.close(); return 1 }

  const call = async (method, url, data) => {
    const res = await page.request[method](base + url, {
      headers: { Authorization: tokenVal, 'Content-Type': 'application/x-www-form-urlencoded' },
      form: data,
    })
    return await res.json().catch(() => ({ code: -1 }))
  }

  console.log('raw cluster/list-all: ' + JSON.stringify(await call('get', '/cluster/list-all')).slice(0, 400))
  console.log('raw workspace/list: ' + JSON.stringify(await call('post', '/system/workspace/list', {})).slice(0, 400))

  const clusters = await call('get', '/cluster/list-all')
  const clusterList = (clusters && clusters.data) || []
  console.log('clusters: ' + JSON.stringify(clusterList.map((c) => ({ id: c.id, name: c.name }))))
  for (const c of clusterList) {
    if (c.name === '默认集群' || /[\u4e00-\u9fff]/.test(c.name || '')) {
      const r = await call('post', '/cluster/edit', { id: c.id, name: CLUSTER_NAME, linkGroup: c.linkGroup || 'default' })
      console.log('rename cluster ' + c.name + ' -> ' + CLUSTER_NAME + ' : ' + JSON.stringify(r).slice(0, 120))
    }
  }

  const ws = await call('post', '/system/workspace/list', {})
  const wsList = (ws && ws.data && (ws.data.result || ws.data.list || ws.data.records || ws.data)) || []
  console.log('workspaces: ' + JSON.stringify((Array.isArray(wsList) ? wsList : []).map((w) => ({ id: w.id, name: w.name, clusterInfoId: w.clusterInfoId }))))
  const WS_DESC = arg('desc', 'System default workspace, cannot be deleted')
  for (const w of (Array.isArray(wsList) ? wsList : [])) {
    const dirtyName = /[\u4e00-\u9fff]/.test(w.name || '')
    const dirtyDesc = /[\u4e00-\u9fff]|Ã|Â|ç|é/.test(w.description || '')
    if (dirtyName || dirtyDesc) {
      const r = await call('post', '/system/workspace/edit', { id: w.id, name: dirtyName ? WS_NAME : w.name, description: WS_DESC, group: w.group || '', clusterInfoId: w.clusterInfoId })
      console.log('update workspace ' + w.name + ' : ' + JSON.stringify(r).slice(0, 120))
    }
  }

  await ctx.storageState({ path: sessionFile })
  await browser.close()
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
