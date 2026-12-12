#!/usr/bin/env node
/**
 * probe-routes.mjs — 批量探测前端路由的「可截性」与英文界面残留中文
 *
 * 对每条路由记录：是否可用（非 404 / 非登录跳转）、html lang、正文中的中文条目数与样例、
 * 是否为空态、正文首段摘要。输出 shot-manifest/en/_route-probe.json，并打印摘要。
 *
 * 用法：node script/shots/probe-routes.mjs [--base http://127.0.0.1:2122] [--limit 0]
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
const limit = Number(arg('limit', '0'))
const sessionFile = arg('session', '.shots/run/en-session.json')
const user = arg('user', 'jpom')
const pwd = arg('pwd', 'jpom12345')

const routes = JSON.parse(fs.readFileSync('shot-manifest/en/_routes.json', 'utf8'))
const CJK = /[\u4e00-\u9fff]+/g

async function login(page) {
  await page.goto(base + '/#/login', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(2500)
  await page.locator('input[formcontrolname="loginName"], input[autocomplete="true"]:not([type=password])').first().fill(user)
  await page.locator('input[type=password]').first().fill(pwd)
  await page.locator('.btn-login').first().click()
  await page.waitForTimeout(4000)
}

async function main() {
  const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox', '--disable-dev-shm-usage'] })
  const hasSession = fs.existsSync(sessionFile)
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 }, locale: 'en-US', ...(hasSession ? { storageState: sessionFile } : {}) })
  const page = await ctx.newPage()
  if (!hasSession) { await login(page); fs.mkdirSync(path.dirname(sessionFile), { recursive: true }); await ctx.storageState({ path: sessionFile }) }

  const result = []
  const list = limit > 0 ? routes.slice(0, limit) : routes
  for (const r of list) {
    const item = { path: r.path, name: r.name, needsData: r.needsData, needsParam: r.needsParam }
    try {
      await page.goto(base + '/#' + r.path, { waitUntil: 'domcontentloaded' })
      await page.waitForLoadState('networkidle').catch(() => {})
      await page.waitForTimeout(2000)
      const got = await page.evaluate(() => {
        const text = (document.body.innerText || '').replace(/\s+/g, ' ')
        return { url: location.href, lang: document.documentElement.lang, text }
      })
      item.url = got.url
      item.lang = got.lang
      item.notFound = /#\/404/.test(got.url) || /does not exist/i.test(got.text.slice(0, 400))
      item.loginRedirect = /#\/login/.test(got.url)
      const cjk = got.text.match(CJK) || []
      item.cjkCount = cjk.length
      item.cjkSamples = [...new Set(cjk)].slice(0, 8)
      item.emptyState = /No data|No build|no content|No record/i.test(got.text)
      item.excerpt = got.text.slice(0, 160)
      item.ok = !item.notFound && !item.loginRedirect
    } catch (e) {
      item.ok = false
      item.error = String(e.message || e)
    }
    result.push(item)
    console.log((item.ok ? 'OK  ' : 'BAD ') + r.path.padEnd(34) + ' lang=' + (item.lang || '?') + ' cjk=' + (item.cjkCount || 0) + (item.notFound ? ' 404' : '') + (item.loginRedirect ? ' LOGIN' : ''))
  }

  await ctx.storageState({ path: sessionFile }).catch(() => {})
  await browser.close()

  const out = path.resolve('shot-manifest/en/_route-probe.json')
  fs.writeFileSync(out, JSON.stringify(result, null, 1))
  const ok = result.filter((r) => r.ok)
  const clean = ok.filter((r) => r.cjkCount === 0)
  console.log('')
  console.log('路由 ' + result.length + ' 条：可用 ' + ok.length + '，其中无中文残留 ' + clean.length)
  console.log('无数据即可截（needsData=false 且 ok 且无中文）：' + ok.filter((r) => !r.needsData && r.cjkCount === 0).length + ' 条')
  const dirty = ok.filter((r) => r.cjkCount > 0)
  if (dirty.length) { console.log('英文界面仍有中文的页面：'); for (const d of dirty) console.log('  ' + d.path + ' -> ' + d.cjkSamples.join(' / ')) }
  console.log('结果 -> ' + out)
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
