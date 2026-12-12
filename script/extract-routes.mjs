#!/usr/bin/env node
/**
 * extract-routes.mjs — 从 web-vue 路由表提取英文站截图候选路由
 *
 * 路由名以源码为准（不靠猜），输出 shot-manifest/en/_routes.json，供 probe-routes.mjs 与 manifest 使用。
 * 用法：node script/extract-routes.mjs [router.ts 路径]
 */
import fs from 'node:fs'
import path from 'node:path'

const defaultRouter = path.resolve(process.cwd(), '../jpom-parent/web-vue/src/router/index.ts')
const src = fs.readFileSync(process.argv[2] || defaultRouter, 'utf8')

const routes = []
const re = /path:\s*'([^']+)'[\s\S]{0,200}?name:\s*'([^']+)'[\s\S]{0,260}?component:\s*\(\)\s*=>\s*import\('([^']+)'\)/g
let m
while ((m = re.exec(src))) routes.push({ path: m[1], name: m[2], component: m[3] })

// 需要业务数据的页面（截图为空态会误导读者）
const NEEDS_DATA = ['/node/list', '/node/search', '/node/script-all', '/docker/list', '/docker/swarm',
  '/script/script-list', '/script/script-log', '/ssh', '/ssh-project', '/ftp', '/dispatch/list',
  '/dispatch/log', '/repository/list', '/build/list-info', '/build/history', '/dispatch/white-list',
  '/monitor/list', '/monitor/log', '/monitor/operate-log', '/file-manager/file-storage',
  '/file-manager/release-task', '/file-manager/static-file-storage', '/certificate/list',
  '/system/assets/machine-list', '/system/assets/ssh-list', '/system/assets/ftp-list',
  '/system/assets/docker-list', '/system/assets/repository-list', '/system/assets/script-library',
  '/user/permission-group', '/user/list', '/operation/log', '/user/login-log', '/pipeline/list',
  '/system/workspace', '/system/global-env', '/system/mail', '/system/oauth-config', '/system/cache']

// 需要路径参数 / 无法独立访问
const NEEDS_PARAM = ['/ssh-project/console', '/dispatch/log-read', '/full-terminal', '/ssh-tabs', '/:id', '/*']

const out = routes.map((r) => ({
  ...r,
  needsData: NEEDS_DATA.includes(r.path),
  needsParam: NEEDS_PARAM.some((p) => r.path.includes(p)),
}))

const outFile = path.resolve('shot-manifest/en/_routes.json')
fs.mkdirSync(path.dirname(outFile), { recursive: true })
fs.writeFileSync(outFile, JSON.stringify(out, null, 1))
console.log('路由 ' + out.length + ' 条 -> ' + outFile)
console.log('  需数据 ' + out.filter((r) => r.needsData).length + ' 条；需参数 ' + out.filter((r) => r.needsParam).length + ' 条')
