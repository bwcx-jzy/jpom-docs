#!/usr/bin/env node
/**
 * gen-manifest-shards.mjs — 把台账按章节拆成可执行的 manifest 分片
 *
 * 输出 shot-manifest/en/doc-<序号>.json，每个分片对应一个中文章节（如 010.在线构建）。
 * 条目里的 route 已按目录推断，steps 留 TODO —— 人工补完后 capture.mjs 即可直接跑。
 * 序号与章节的对应关系写在每个分片的 doc 字段里，也在 _shards.md 里汇总。
 */
import fs from 'node:fs'
import path from 'node:path'

const ledger = JSON.parse(fs.readFileSync('shot-manifest/en/_ledger.json', 'utf8'))
const shards = new Map()

for (const group of ledger) {
  const parts = group.doc.replace(/^docs\//, '').split('/')
  const chapter = parts.length > 1 ? parts.slice(0, -1).join('/') : '(root)'
  if (!shards.has(chapter)) shards.set(chapter, [])
  for (const it of group.items) {
    shards.get(chapter).push({
      image: it.image,
      zhImage: it.zhImage,
      kind: 'ui',
      route: it.route,
      dataset: 'en-demo-basic',
      preconditions: [],
      steps: ['TODO: 打开 ' + (it.route || '待定路由') + '，指定要展示的面板/弹窗/状态'],
      viewport: { width: 1600, height: 1000 },
      clip: null,
      assert: ['lang=en-US'],
      waitMs: 3000,
      sourceDoc: it.doc,
    })
  }
}

const index = []
let i = 0
for (const [chapter, items] of [...shards.entries()].sort((a, b) => a[0].localeCompare(b[0], 'zh'))) {
  i++
  const id = String(i).padStart(2, '0')
  const file = 'shot-manifest/en/doc-' + id + '.json'
  fs.writeFileSync(file, JSON.stringify({ chapter, doc: chapter, images: items }, null, 1))
  index.push({ id: 'doc-' + id, chapter, count: items.length })
  console.log('doc-' + id + '  ' + String(items.length).padStart(3) + ' 张  ' + chapter)
}

const L = ['# manifest 分片索引', '', '| 分片 | 章节 | 张数 |', '| --- | --- | --- |']
for (const x of index) L.push('| ' + x.id + '.json | ' + x.chapter + ' | ' + x.count + ' |')
L.push('', '合计 ' + index.reduce((s, x) => s + x.count, 0) + ' 张，' + index.length + ' 个分片。')
fs.writeFileSync('shot-manifest/en/_shards.md', L.join('\n') + '\n')
console.log('分片 ' + index.length + ' 个')
