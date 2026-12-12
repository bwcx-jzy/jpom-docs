#!/usr/bin/env node
/**
 * plan-shots.mjs — 把待重截的英文截图整理成「按文档分组」的执行台账
 *
 * 输入：shot-manifest/en/_inventory.json（inventory-images.py 产出）
 * 输出：shot-manifest/en/_ledger.json（机器可读）+ _ledger.md（人工审阅）
 *
 * 每条记录给出：中文文档、中文图、appendix 建议英文图路径、可推断的界面路由。
 * 推断规则基于图片所在目录（Jpom 文档的目录名与功能一一对应），推断不出的标 needs-human。
 */
import fs from 'node:fs'
import path from 'node:path'

const inventory = JSON.parse(fs.readFileSync('shot-manifest/en/_inventory.json', 'utf8'))

const ROUTE_BY_DIR = {
  'build-docs': '/build/list-info',
  build: '/build/list-info',
  'node-project': '/node/list',
  'file-center': '/file-manager/file-storage',
  'ssh-ops': '/ssh',
  'docker-ops': '/docker/list',
  pipeline: '/pipeline/list',
  workspace: '/system/workspace',
  cluster: '/system/workspace',
  monitor: '/monitor/list',
  tools: '/tools/cron',
  'ftp-ops': '/ftp',
  config: '/system/config',
  databases: '/system/backup',
  backup: '/system/backup',
  upgrade: '/system/upgrade',
  migrate: '/system/backup',
  'go-agent': '/node/list',
  user: '/user/list',
  guide: '/overview',
  install: '/install',
  dsl: '/node/list',
  error: '/system/log',
  openapi: '/system/config',
  'simple-solution-01': '/node/list',
}

// assets 下的子目录直接对应系统管理里的资产页
const ROUTE_BY_ASSET_SUB = {
  whitelist: '/system/assets/whitelist',
  machine: '/system/assets/machine-list',
  ssh: '/ssh',
  ftp: '/ftp',
  repository: '/repository/list',
  'script-library': '/system/assets/script-library',
}
// 多义：docker 既可能指业务 docker 列表，也可能指系统资产 docker
const ROUTE_BY_ASSET_SUB_LOOSE = { docker: '/docker/list', use: '/node/list' }

const rows = inventory
  .filter((e) => e.kind === 'ui' && e.image)
  .map((e) => {
    const rest = e.image.replace('/images-en/', '')
    const sub = rest.split('/')[0]
    let route = ROUTE_BY_DIR[sub] || null
    let confidence = route ? 'dir' : 'none'
    if (sub === 'assets') {
      const sub2 = rest.split('/')[1]
      if (ROUTE_BY_ASSET_SUB[sub2]) { route = ROUTE_BY_ASSET_SUB[sub2]; confidence = 'asset-sub' }
      else if (ROUTE_BY_ASSET_SUB_LOOSE[sub2]) { route = ROUTE_BY_ASSET_SUB_LOOSE[sub2]; confidence = 'asset-sub-loose' }
    }
    return {
      confidence,
      doc: e.doc,
      zhImage: e.zhImage,
      image: e.image,
      dir: sub,
      route,
      width: e.width,
      status: route ? (confidence === 'asset-sub-loose' ? 'route-guess' : 'route-inferred') : 'needs-human',
    }
  })

const byDoc = new Map()
for (const r of rows) {
  if (!byDoc.has(r.doc)) byDoc.set(r.doc, [])
  byDoc.get(r.doc).push(r)
}

fs.writeFileSync('shot-manifest/en/_ledger.json', JSON.stringify([...byDoc.entries()].map(([doc, items]) => ({ doc, items })), null, 1))

const inferred = rows.filter((r) => r.confidence === 'dir' || r.confidence === 'asset-sub').length
const guess = rows.filter((r) => r.confidence === 'asset-sub-loose').length
const human = rows.length - inferred - guess
const L = []
L.push('# 英文截图执行台账（按文档分组）')
L.push('')
L.push('> 由 script/plan-shots.mjs 生成。route 为按图片目录推断的建议路由，仍需人工确认；status=needs-human 的必须人工指定。')
L.push('')
L.push('## 总览')
L.push('')
L.push('| 指标 | 数值 |')
L.push('| --- | --- |')
L.push('| 待重截图 | ' + rows.length + ' |')
L.push('| 涉及文档 | ' + byDoc.size + ' |')
L.push('| 路由可确定（目录/资产子目录） | ' + inferred + ' |')
L.push('| 路由待确认（多义目录） | ' + guess + ' |')
L.push('| 需人工指定 | ' + human + ' |')
L.push('')
L.push('## 按目录')
L.push('')
const dirCount = new Map()
for (const r of rows) dirCount.set(r.dir, (dirCount.get(r.dir) || 0) + 1)
L.push('| 目录 | 张数 | 建议路由 |')
L.push('| --- | --- | --- |')
for (const [d, n] of [...dirCount.entries()].sort((a, b) => b[1] - a[1])) {
  L.push('| ' + d + ' | ' + n + ' | ' + (d === 'assets' ? '见下方资产子目录映射' : (ROUTE_BY_DIR[d] || '需人工')) + ' |')
}
L.push('')
L.push('## 按文档')
L.push('')
L.push('| 文档 | 张数 | 建议路由 | 英文图路径前缀 |')
L.push('| --- | --- | --- | --- |')
for (const [doc, items] of [...byDoc.entries()].sort((a, b) => b[1].length - a[1].length)) {
  const routes = [...new Set(items.map((i) => i.route || '需人工'))].join(' / ')
  const prefix = items[0].image.split('/').slice(0, 3).join('/')
  L.push('| ' + doc.replace(/^docs\//, '') + ' | ' + items.length + ' | ' + routes + ' | ' + prefix + ' |')
}
fs.writeFileSync('shot-manifest/en/_ledger.md', L.join('\n') + '\n')
console.log('台账：' + rows.length + ' 张 / ' + byDoc.size + ' 篇；可推断 ' + inferred + '，需人工 ' + human)
