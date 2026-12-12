#!/usr/bin/env node
/**
 * capture.mjs — 按 shot-manifest 批量截英文图（英文站截图执行器）
 *
 * 依赖：playwright-core（自行 npm i 或由 PLAYWRIGHT_MODULES 指定）+ 本机 Chrome。
 * 前提：script/shots/start-shots-server.sh 已经起好 JPOM_LANG=en-US 的实例，且已初始化管理员、灌好演示数据。
 *
 * 用法：
 *   node script/shots/capture.mjs --base http://127.0.0.1:2122 --out docs/.vuepress/public/images-en \
 *        --manifest shot-manifest/en --session .shots/run/en-session.json \
 *        --user jpom --pwd jpom12345
 *
 * 退出码：0 全部成功；1 有失败（缺图 / lang 断言失败 / 截图异常）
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

const base = arg('base', process.env.JPOM_E2E_BASE_URL || 'http://127.0.0.1:2122')
const outDir = arg('out', 'docs/.vuepress/public/images-en')
const manifestDir = arg('manifest', 'shot-manifest/en')
const sessionFile = arg('session', '.shots/run/en-session.json')
const user = arg('user', process.env.JPOM_E2E_USER || 'jpom')
const pwd = arg('pwd', process.env.JPOM_E2E_PWD || 'jpom12345')
const only = arg('only', '')
const onlyFile = arg('file', '')
const chrome = arg('chrome', '/usr/bin/google-chrome')

function loadManifest() {
  if (!fs.existsSync(manifestDir)) return []
  const entries = []
  for (const f of fs.readdirSync(manifestDir)) {
    if (!f.endsWith('.json')) continue
    if (onlyFile ? f !== onlyFile : f.startsWith('_')) continue
    const data = JSON.parse(fs.readFileSync(path.join(manifestDir, f), 'utf8'))
    const items = data.images || data
    for (const it of items) entries.push({ ...it, _file: f })
  }
  return entries
}

/**
 * steps DSL（manifest 的 steps 数组逐条执行）
 *   wait:1500            等待毫秒
 *   click:<selector>     点击元素（第一个匹配）
 *   clickText:<text>     按可见文本点击
 *   fill:<sel>=<value>   填表单
 *   waitText:<text>      等某文本出现
 *   press:<Key>          按键
 *   hover:<selector>     悬停
 *   scroll:<px>          滚动
 */
async function applySteps(page, steps) {
  for (const raw of steps || []) {
    const s = String(raw).trim()
    if (!s) continue
    if (s.startsWith('wait:')) await page.waitForTimeout(Number(s.slice(5)) || 1000)
    else if (s.startsWith('waitText:')) await page.waitForSelector('text=' + s.slice(9), { timeout: 12000 })
    // antd 弹层常被 .ant-card-body 拦截指针事件，这里统一用 force 派发点击，避免无谓超时
    else if (s.startsWith('clickText:')) await page.getByText(s.slice(10), { exact: false }).first().click({ timeout: 12000, force: true })
    else if (s.startsWith('click:')) await page.locator(s.slice(6)).first().click({ timeout: 12000, force: true })
    // clickNth:<selector>#<index>  按索引取第 N 个（antd 表格操作列常用）
    else if (s.startsWith('clickNth:')) {
      const body = s.slice(9)
      const at = body.lastIndexOf('#')
      const sel = body.slice(0, at)
      const idx = Number(body.slice(at + 1))
      await page.locator(sel).nth(idx).click({ timeout: 12000, force: true })
    }
    else if (s.startsWith('fill:')) {
      const body = s.slice(5)
      const i = body.indexOf('=')
      await page.locator(body.slice(0, i)).first().fill(body.slice(i + 1))
    } else if (s.startsWith('stepTo:')) {
      // 在 antd 步骤条向导里反复点 Next，直到当前步骤标题匹配（比数点击次数稳）
      const target = s.slice(7).trim().toLowerCase()
      const active = () => page.evaluate(() => {
        const el = document.querySelector('.ant-steps-item-active .ant-steps-item-title')
        return el ? el.innerText.trim() : ''
      })
      let cur = await active()
      for (let i = 0; i < 6 && cur.toLowerCase() !== target; i++) {
        await page.getByText('Next step', { exact: false }).first().click({ force: true, timeout: 8000 }).catch(() => {})
        await page.waitForTimeout(1300)
        cur = await active()
      }
      if (cur.toLowerCase() !== target) throw new Error('未能到达步骤「' + s.slice(7) + '」，当前「' + cur + '」')
    } else if (s.startsWith('press:')) await page.keyboard.press(s.slice(6))
    else if (s.startsWith('hover:')) await page.locator(s.slice(6)).first().hover({ timeout: 8000 })
    else if (s.startsWith('scroll:')) await page.mouse.wheel(0, Number(s.slice(7)) || 500)
    else if (s.startsWith('TODO')) throw new Error('unfinished step')
    else throw new Error('未知步骤: ' + s)
    // 900ms：antd 步骤条/弹层有动画，点击过快会导致一次点击前进两步
    await page.waitForTimeout(900)
  }
}

async function login(page) {
  await page.goto(base + '/#/login', { waitUntil: 'domcontentloaded' })
  await page.waitForTimeout(2500)
  await page.locator('input[formcontrolname="loginName"], input[autocomplete="true"]:not([type=password])').first().fill(user)
  await page.locator('input[type=password]').first().fill(pwd)
  await page.locator('.btn-login').first().click()
  await page.waitForTimeout(4000)
}

async function main() {
  const allowTodo = process.argv.includes('--allow-todo')
  const all0 = loadManifest().filter((s) => s.kind === 'ui' && (!only || (s.route || '').includes(only)))
  const blocked = all0.filter((s) => s.blocked)
  if (blocked.length) {
    console.log('跳过 ' + blocked.length + ' 条缺少前置数据的图：')
    for (const s of blocked) console.log('  - ' + s.image + ' ：' + s.blocked)
  }
  const all = all0.filter((s) => !s.blocked)
  const todoEntries = all.filter((s) => (s.steps || []).some((x) => String(x).includes('TODO')))
  if (todoEntries.length && !allowTodo) {
    console.log('跳过 ' + todoEntries.length + ' 条未编写步骤的条目（steps 含 TODO）：这些图会与同路由的其他图完全相同。')
    console.log('确认只做冒烟可加 --allow-todo。')
  }
  const shots = allowTodo ? all : all.filter((s) => !(s.steps || []).some((x) => String(x).includes('TODO')))
  if (!shots.length) { console.log('没有可执行的 ui 截图条目（manifest 目录：' + manifestDir + '）'); return 0 }

  const browser = await chromium.launch({ executablePath: chrome, args: ['--no-sandbox', '--disable-dev-shm-usage', '--disable-gpu'] })
  const hasSession = fs.existsSync(sessionFile)
  const ctx = await browser.newContext({
    viewport: { width: 1600, height: 1000 },
    locale: 'en-US',
    ...(hasSession ? { storageState: sessionFile } : {}),
  })
  const page = await ctx.newPage()
  const fails = []
  let ok = 0

  if (!hasSession) { await login(page); fs.mkdirSync(path.dirname(sessionFile), { recursive: true }); await ctx.storageState({ path: sessionFile }) }

  for (const shot of shots) {
    const rel = String(shot.image || '').replace(/^\//, '')
    const target = path.join(outDir, rel.replace(/^images-en\//, ''))
    try {
      // 先回 about:blank 再进路由：同一 page 连续 goto 相同 hash 路由不会重载，
      // 上一条留下的弹窗/抽屉会残留，导致后面几条截出同一张图。
      await page.goto('about:blank').catch(() => {})
      await page.goto(base + '/#' + shot.route, { waitUntil: 'domcontentloaded' })
      await page.waitForLoadState('networkidle').catch(() => {})
      await page.waitForTimeout(Number(shot.waitMs || 3500))
      if (shot.steps && shot.steps.length) await applySteps(page, shot.steps)
      const lang = await page.evaluate(() => document.documentElement.lang)
      if (!/^en/i.test(lang)) throw new Error('页面语言不是英文：' + lang)
      const state = await page.evaluate(() => ({ url: location.href, body: document.body.innerText.slice(0, 400) }))
      if (/#\/404/.test(state.url) || /does not exist/i.test(state.body)) throw new Error('路由不存在（404）：' + shot.route)
      if (/#\/login/.test(state.url)) throw new Error('未登录：被重定向到登录页')
      if (shot.viewport) await page.setViewportSize(shot.viewport)
      fs.mkdirSync(path.dirname(target), { recursive: true })
      await page.screenshot({ path: target, clip: shot.clip || undefined })
      ok++
      console.log('OK   ' + shot.route + ' -> ' + rel)
    } catch (e) {
      fails.push({ shot: rel, route: shot.route, error: String(e.message || e) })
      console.log('FAIL ' + shot.route + ' — ' + String(e.message || e))
    }
  }

  await ctx.storageState({ path: sessionFile }).catch(() => {})
  await browser.close()
  console.log('')
  console.log('截图成功 ' + ok + ' 张，失败 ' + fails.length + ' 张')
  if (fails.length) { console.log(JSON.stringify(fails, null, 1)); return 1 }
  return 0
}

main().then((c) => process.exit(c)).catch((e) => { console.error(e); process.exit(1) })
