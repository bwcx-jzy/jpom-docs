// 为文档站公开发布的脚本生成同级 .sha1，供用户下载后校验。
//
// 为什么需要：switch-agent.sh 以 root 运行、直接改 systemd 单元与插件端文件，
// 用户需要一种“我拿到的就是官方版本”的确定手段；.sha1 由构建时现场计算，
// 随 dist 一起发布，因此永远不会与脚本本体失配（手工维护的 sha1 迟早会过期）。
//
// 用法：node script/gen-switch-sha1.mjs dist
import { createHash } from 'node:crypto'
import { readFileSync, readdirSync, writeFileSync, existsSync } from 'node:fs'
import { join } from 'node:path'

const distDir = process.argv[2] || 'dist'
const publicDocs = join(distDir, 'docs')
if (!existsSync(publicDocs)) {
  console.log('[gen-switch-sha1] 跳过：未找到', publicDocs)
  process.exit(0)
}

// 只处理确实发布出去的 .sh（目前是 switch-agent.sh / install.sh / upgrade2.9.x.sh），
// 新增脚本自动覆盖，不需要再改这里。
const scripts = readdirSync(publicDocs).filter((name) => name.endsWith('.sh'))
if (scripts.length === 0) {
  console.log('[gen-switch-sha1] 跳过：docs 目录下没有 .sh')
  process.exit(0)
}

for (const name of scripts) {
  const file = join(publicDocs, name)
  const digest = createHash('sha1').update(readFileSync(file)).digest('hex')
  // 与 `sha1sum` 输出格式保持一致：<hex>  <文件名>，可直接 `sha1sum -c` 校验
  writeFileSync(`${file}.sha1`, `${digest}  ${name}\n`)
  console.log(`[gen-switch-sha1] ${name}.sha1 = ${digest}`)
}
