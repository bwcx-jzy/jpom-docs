#!/usr/bin/env node
/**
 * gen-manifest-draft.mjs — 从路由探测结果生成截图清单草稿
 *
 * 输入：shot-manifest/en/_route-probe.json
 * 输出：shot-manifest/en/_draft-ui.json（可直接喂给 capture.mjs 做批量冒烟）
 *
 * 只收录「可打开 + 无中文残留」的页面。图片路径按路由推导为
 * /images-en/<module>/<route-slug>.png —— 正式入库前需人工把它对齐到中文图名。
 */
import fs from 'node:fs'
import path from 'node:path'

const probeFile = path.resolve('shot-manifest/en/_route-probe.json')
const outFile = path.resolve('shot-manifest/en/_draft-ui.json')

const probe = JSON.parse(fs.readFileSync(probeFile, 'utf8'))
const usable = probe.filter((r) => r.ok && r.cjkCount === 0 && !r.needsParam)

const items = usable.map((r) => {
  const seg = r.path.replace(/^\//, '').split('/')
  const mod = seg.length > 1 ? seg[0] : 'root'
  const slug = seg.join('-') || 'home'
  return {
    image: '/images-en/_baseline/' + mod + '/' + slug + '.png',
    zhImage: null,
    kind: 'ui',
    route: r.path,
    dataset: 'en-demo-basic',
    preconditions: [],
    steps: ['goto route', 'wait render'],
    viewport: { width: 1600, height: 1000 },
    clip: null,
    assert: ['lang=en-US', 'no-cjk'],
    waitMs: 2500,
  }
})

fs.writeFileSync(outFile, JSON.stringify({ doc: '(draft)', images: items }, null, 1))
console.log('可截页面 ' + items.length + ' 条 -> ' + outFile)
for (const i of items) console.log('  ' + i.route + ' -> ' + i.image)
