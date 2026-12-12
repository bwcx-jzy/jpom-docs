#!/usr/bin/env bash
# start-shots-server.sh — 起一个「英文界面」Jpom 实例，专供英文文档截图（本地，不发布）
#
# 为什么需要这些参数：
# 1. JPOM_LANG=en-US            注入 <jpomDefaultLocale>，前端整个界面与后端消息全英文（无需逐页切换）
# 2. static-locations=file:...  以 fat jar 方式运行时 classpath:/dist/ 会 404，必须显式指向解压后的前端产物
# 3. disabled-captcha=true     登录图形验证码在无头浏览器里不可用，截图环境必须关闭
# 4. 数据目录必须在可写目录   Jpom 会把 db/、data/ 写在 jar 同级，只读目录下启动会失败
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"               # docs 仓库根（script/shots/ 的上两级）
RUN_DIR="${RUN_DIR:-$ROOT/.shots/run}"                      # 运行目录（已 gitignore）
JAR="${JAR:-$ROOT/../jpom-parent/modules/server/target/server-2.11.16.1-release/lib/server-2.11.16.1.jar}"
WEB_DIST="${WEB_DIST:-$ROOT/../jpom-parent/modules/server/target/classes/dist/}"
PORT="${PORT:-2122}"

mkdir -p "$RUN_DIR/lib"
[ -f "$RUN_DIR/lib/$(basename "$JAR")" ] || cp "$JAR" "$RUN_DIR/lib/"

cd "$RUN_DIR"
echo "starting Jpom on :$PORT (locale=en-US, web dist=$WEB_DIST)"
# --add-opens：JDK 16+ 下启动项目要反射访问 ProcessImpl.pid，缺这个参数会报
# "module java.base does not opens java.lang to unnamed module"
exec env JPOM_LANG=en-US java --add-opens java.base/java.lang=ALL-UNNAMED -Dfile.encoding=UTF-8 \
  -jar "lib/$(basename "$JAR")" \
  --server.port="$PORT" \
  --spring.web.resources.static-locations="file:$WEB_DIST" \
  --jpom.web.disabled-captcha=true
