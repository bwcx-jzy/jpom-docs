#!/usr/bin/env bash
# backup-en-work.sh — 把英文站在办工作打包到 .shots/backup（该目录已被 .gitignore 忽略）
#
# 为什么需要它：英文站产物大多是 untracked 文件，一次 git stash --include-untracked
# 或 checkout 就会让它们从工作区消失。而 .gitignore 忽略的目录不会被 stash 收走，
# 所以把快照放在 .shots/backup 下可以在事故后一条命令恢复。
#
# 用法：
#   bash script/shots/backup-en-work.sh            # 打包
#   bash script/shots/backup-en-work.sh restore    # 从最新快照恢复到工作区
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
BACKUP_DIR=".shots/backup"
mkdir -p "$BACKUP_DIR"

TARGETS=(
  docs/en
  i18n
  shot-manifest
  docs/.vuepress/common/nav.en.ts
  docs/.vuepress/config.ts
  docs/.vuepress/config/seo.ts
  docs/.vuepress/public/images-en
  script/check-docs-en.py
  script/check-terms.mjs
  script/inject-hreflang.mjs
  script/inventory-images.py
  script/extract-routes.mjs
  script/extract-image-context.mjs
  script/gen-menus-en.py
  script/gen-manifest-draft.mjs
  script/gen-manifest-shards.mjs
  script/gen-translation-backlog.py
  script/plan-shots.mjs
  script/shots
)

if [ "${1:-}" = "restore" ]; then
  latest=$(ls -t "$BACKUP_DIR"/en-work-*.tar.gz 2>/dev/null | head -1)
  [ -n "$latest" ] || { echo "no snapshot in $BACKUP_DIR"; exit 1; }
  echo "restoring from $latest"
  tar -xzf "$latest" -C .
  echo "done. verify with: find docs/en -name '*.md' | wc -l"
  exit 0
fi

exists=()
for t in "${TARGETS[@]}"; do [ -e "$t" ] && exists+=("$t"); done
SNAP="$BACKUP_DIR/en-work-$(date +%Y%m%d-%H%M).tar.gz"
tar -czf "$SNAP" "${exists[@]}"
echo "snapshot: $SNAP ($(du -h "$SNAP" | cut -f1), $(tar -tzf "$SNAP" | wc -l) entries)"
echo "keep the last 5:"
ls -t "$BACKUP_DIR"/en-work-*.tar.gz | tail -n +6 | xargs -r rm -f
ls -lh "$BACKUP_DIR" | tail -3
