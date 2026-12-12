#!/usr/bin/env node
/**
 * extract-image-context.mjs — 为「需人工判定」的英文截图抽取正文上下文
 *
 * 读 shot-manifest/en/_ledger.json 里 status=needs-human 的条目，
 * 到中文文档里取该图片前后各 300 字，输出 shot-manifest/en/_needs-human.md，
 * 让判定者不必逐张打开图片就能知道它对应哪个界面。
 */
import fs from 'node:fs'
import path from 'node:path'

const ledger = JSON.parse(fs.readFileSync('shot-manifest/en/_ledger.json', 'utf8'))
const out = []
let total = 0

out.push('# 待人工判定的英文截图（含正文上下文）')
out.push('')
out.push('> 由 script/extract-image-context.mjs 生成。每条给出：中文图、所在文档、图片在正文中的前文（判断它是什么界面）。')
out.push('')

for (const group of ledger) {
  const items = group.items.filter((i) => i.status === 'needs-human')
  if (!items.length) continue
  const docPath = path.join('docs', group.doc.replace(/^docs\//, ''))
  if (!fs.existsSync(docPath)) continue
  const text = fs.readFileSync(docPath, 'utf8')
  out.push('## ' + group.doc.replace(/^docs\//, ''))
  out.push('')
  for (const it of items) {
    const marker = '](' + it.zhImage + ')'
    const at = text.indexOf(marker)
    const before = at > 0 ? text.slice(Math.max(0, at - 300), at).replace(/\s+/g, ' ').slice(-160) : '(未找到引用位置)'
    out.push('- **' + it.zhImage.split('/').pop() + '** — ' + it.image)
    out.push('  - 前文：…' + before)
    total++
  }
  out.push('')
}

fs.writeFileSync('shot-manifest/en/_needs-human.md', out.join('\n'))
console.log('待判定 ' + total + ' 条 -> shot-manifest/en/_needs-human.md')
