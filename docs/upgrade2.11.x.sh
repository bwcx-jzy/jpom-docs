#!/bin/bash
#
# Copyright (c) 2019 Of Him Code Technology Studio
# Jpom is licensed under Mulan PSL v2.
# You can use this software according to the terms and conditions of the Mulan PSL v2.
# You may obtain a copy of Mulan PSL v2 at:
# 			http://license.coscl.org.cn/MulanPSL2
# THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
# EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
# MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
# See the Mulan PSL v2 for more details.
#

#-----------------------------------------------------------
# Jpom 2.11.x -> 2.12.x 大版本升级脚本（Linux）
#
# 用法（先 cd 到服务端 / 插件端安装目录）：
#   在线：
#     curl -fsSL https://jpom.top/docs/upgrade2.11.x.sh | bash -s server
#     curl -fsSL https://jpom.top/docs/upgrade2.11.x.sh | bash -s agent
#   离线：
#     1. 下载本脚本（https://jpom.top/docs/upgrade2.11.x.sh）放到安装目录
#     2. 下载新版本发布包（server-2.12.x-release.tar.gz）并重命名为 server.tar.gz 放到安装目录
#        （插件端同理：agent-2.12.x-release.tar.gz -> agent.tar.gz）
#     3. 执行：bash ./upgrade2.11.x.sh server
#
# 步骤：
#   1. 校验目录结构、当前版本为 2.11.x、已安装 JDK 25；
#   2. 下载新版本发布包（或使用离线包）；
#   3. 停止服务，备份 conf/、data/ 到 upgrade_backup/<时间>/；
#   4. 用新包替换 lib/ 与 bin/（启动脚本与 jar 必须一起替换），保留 conf/ 与 data/；
#   5. 迁移 conf/application.yml 里的旧配置键（max-http-header-size 改名、删除废弃键）；
#   6. 启动服务并等待健康检查通过。
#
# Windows 不支持本脚本，按文档「2.11.x 升级到 2.12.x」的手动步骤操作。
#-----------------------------------------------------------

if [ -z "${BASH_VERSION:-}" ]; then
	exec bash "$0" "$@"
fi

case "$(uname)" in
Linux)
	bin_abs_path=$(readlink -f "$(dirname "$0")")
	;;
*)
	bin_abs_path=$(
		cd "$(dirname "$0")" || exit
		pwd
	)
	;;
esac

type="$1"
downloaded=0
tmp_dir=""

function die() {
	echo "[ERROR] $1" 2>&2
	exit 1
}

function usage() {
	echo "Usage: $0 {agent|server}"
	echo "请先 cd 到 Jpom 安装目录（含 bin/ conf/ lib/ data/）再执行本脚本。"
}

case "$type" in
server | agent) ;;
*)
	usage
	exit 2
	;;
esac

function cleanup() {
	if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
		rm -rf "$tmp_dir"
	fi
}
trap cleanup EXIT

#-----------------------------------------------------------
# 1. 目录结构与当前版本校验
#-----------------------------------------------------------
for element in bin conf lib data; do
	if [ ! -d "$bin_abs_path/$element" ]; then
		die "$bin_abs_path/$element 不存在，请在 Jpom $type 安装目录下执行"
	fi
done

if [ "$type" = "server" ]; then
	start_script="$bin_abs_path/bin/Server.sh"
else
	start_script="$bin_abs_path/bin/Agent.sh"
fi
[ -f "$start_script" ] || die "找不到 $start_script，安装目录或类型不正确"
conf_file="$bin_abs_path/conf/application.yml"
[ -f "$conf_file" ] || die "找不到配置文件 $conf_file"

jar_name=""
if [ -f "$bin_abs_path/lib/run.bin" ]; then
	jar_name=$(tr -d '[:space:]' <"$bin_abs_path/lib/run.bin")
fi
if [ -z "$jar_name" ] || [ ! -f "$bin_abs_path/lib/$jar_name" ]; then
	jar_name=$(ls -t "$bin_abs_path"/lib/*.jar 2>/dev/null | head -n 1 | xargs -r -n 1 basename)
fi
[ -n "$jar_name" ] || die "lib 目录下没有找到 jar"
case "$jar_name" in
"$type"-2.11.*) echo "[INFO] 当前版本：$jar_name" ;;
*) die "当前版本 $jar_name 不是 2.11.x，本脚本只用于 2.11.x 升级到 2.12.x" ;;
esac

#-----------------------------------------------------------
# 2. JDK 25 校验（2.12.x 运行环境要求 JDK 25）
#-----------------------------------------------------------
java_bin="${JAVA:-}"
if [ -z "$java_bin" ] && [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ]; then
	java_bin="$JAVA_HOME/bin/java"
fi
if [ -z "$java_bin" ]; then
	java_bin=$(command -v java 2>/dev/null || true)
fi
if [ -z "$java_bin" ] || [ ! -x "$java_bin" ]; then
	die "未找到 java：请先安装 JDK 25，并把 JAVA_HOME / PATH 指向它"
fi
java_version=$("$java_bin" -version 2>&1 | awk -F'"' '/version/ {print $2; exit}')
if [ -z "$java_version" ]; then
	java_version=$("$java_bin" -version 2>&1 | awk '/version/ {print $3; exit}')
fi
java_major=$(echo "$java_version" | awk -F. '{ if ($1 == "1") print $2; else print $1 }')
case "$java_major" in
'' | *[!0-9]*)
	die "无法识别 JDK 版本：$java_version"
	;;
*)
	if [ "$java_major" -lt 25 ]; then
		die "当前 Java（$java_bin）版本 $java_version 低于 25：请先安装 JDK 25，并让 JAVA_HOME / PATH / JAVA 指向它后再执行本脚本"
	fi
	;;
esac
echo "[INFO] JDK：$java_bin（$java_version）"
export JAVA="$java_bin"

#-----------------------------------------------------------
# 3. 获取新版本发布包（离线包优先）
#-----------------------------------------------------------
pkg_file="$bin_abs_path/$type.tar.gz"
if [ -f "$pkg_file" ]; then
	echo "[INFO] 使用离线安装包：$pkg_file"
else
	versions=$(curl -LfsS https://jpom.top/docs/versions.release.tag 2>/dev/null | tr -d '[:space:]')
	if [ -z "$versions" ]; then
		die "获取版本号失败（https://jpom.top/docs/versions.release.tag）：请检查网络，或改用离线升级（把新版本发布包重命名为 $type.tar.gz 放到安装目录）"
	fi
	download_url="https://d2.jpom.download/release/$versions/$type-$versions-release.tar.gz"
	echo "[INFO] 下载安装包：$download_url"
	if command -v wget >/dev/null 2>&1; then
		wget -O "$pkg_file" "$download_url" || die "下载安装包失败：$download_url"
	elif command -v curl >/dev/null 2>&1; then
		curl -LfsS -o "$pkg_file" "$download_url" || die "下载安装包失败：$download_url"
	else
		die "未找到 wget 或 curl，请改用离线升级"
	fi
	downloaded=1
fi

tmp_dir=$(mktemp -d 2>/dev/null) || die "创建临时目录失败"
tar -zxf "$pkg_file" -C "$tmp_dir" || die "解压安装包失败（文件可能损坏）：$pkg_file"
if [ "$type" = "server" ]; then
	[ -f "$tmp_dir/bin/Server.sh" ] || die "新安装包缺少 bin/Server.sh"
else
	[ -f "$tmp_dir/bin/Agent.sh" ] || die "新安装包缺少 bin/Agent.sh"
fi
ls "$tmp_dir"/lib/"$type"-*.jar >/dev/null 2>&1 || die "新安装包缺少 lib/$type-*.jar"
new_jar=$(ls "$tmp_dir"/lib/"$type"-*.jar | head -n 1 | xargs -n 1 basename)
echo "[INFO] 新版本：$new_jar"

#-----------------------------------------------------------
# 4. 停止服务
#-----------------------------------------------------------
echo "[INFO] 停止 $type 服务..."
bash "$start_script" stop

#-----------------------------------------------------------
# 5. 备份（备份校验失败即中止）
#-----------------------------------------------------------
timestamp=$(date +%Y%m%d%H%M%S)
backup_dir="$bin_abs_path/upgrade_backup/$timestamp"
mkdir -p "$backup_dir" || die "创建备份目录失败：$backup_dir"
echo "[INFO] 备份 conf/、data/ 到 $backup_dir"
cp -a "$bin_abs_path/conf" "$backup_dir/conf" || die "备份 conf 失败，已中止（可执行 bash $start_script start 恢复旧服务）"
if [ -d "$bin_abs_path/data" ]; then
	tar -czf "$backup_dir/data.tar.gz" -C "$bin_abs_path" data || die "备份 data 失败，已中止（可执行 bash $start_script start 恢复旧服务）"
	if [ ! -s "$backup_dir/data.tar.gz" ] || ! tar -tzf "$backup_dir/data.tar.gz" >/dev/null 2>&1; then
		die "备份 data 校验失败，已中止（可执行 bash $start_script start 恢复旧服务）"
	fi
fi
if [ ! -f "$backup_dir/conf/application.yml" ]; then
	die "备份 conf 校验失败，已中止（可执行 bash $start_script start 恢复旧服务）"
fi

#-----------------------------------------------------------
# 6. 替换 lib/ 与 bin/（conf/ 与 data/ 保留）
#-----------------------------------------------------------
echo "[INFO] 替换 lib/ 与 bin/"
mv "$bin_abs_path/lib" "$backup_dir/lib" || die "备份旧 lib 失败，已中止（备份在 $backup_dir）"
mv "$bin_abs_path/bin" "$backup_dir/bin" || die "备份旧 bin 失败，已中止（备份在 $backup_dir，旧 lib 在 $backup_dir/lib）"
cp -a "$tmp_dir/lib" "$bin_abs_path/lib" || die "复制新 lib 失败，旧文件在 $backup_dir，请按文档回滚"
cp -a "$tmp_dir/bin" "$bin_abs_path/bin" || die "复制新 bin 失败，旧文件在 $backup_dir，请按文档回滚"
chmod +x "$bin_abs_path"/bin/*.sh 2>/dev/null
if [ -f "$tmp_dir/LICENSE" ]; then
	cp -f "$tmp_dir/LICENSE" "$bin_abs_path/LICENSE" 2>/dev/null
fi

#-----------------------------------------------------------
# 7. 迁移 conf/application.yml 的旧配置键
#-----------------------------------------------------------
migrate_conf() {
	local f=$1
	local tmp="${f}.upgrade.tmp"
	awk '
	BEGIN { sec = ""; skip = 0; skip_indent = 0 }
	{
		line = $0
		if (line ~ /^[^ \t#][^:]*:/) { sec = line; sub(/:.*/, "", sec) }
		if (skip) {
			match(line, /^[ \t]*/)
			if (RLENGTH > skip_indent) next
			skip = 0
		}
		if (sec == "spring" && line ~ /^  profiles:[ \t]*(#.*)?$/) { skip = 1; skip_indent = 2; next }
		if (sec == "spring" && line ~ /^[ \t]+throw-exception-if-no-handler-found:[ \t]*/) { next }
		if (sec == "server" && line ~ /^  max-http-header-size:[ \t]*/) {
			sub(/max-http-header-size/, "max-http-request-header-size", line)
			print line
			next
		}
		print line
	}
	' "$f" >"$tmp" && mv "$tmp" "$f"
}
if migrate_conf "$conf_file"; then
	echo "[INFO] 已检查并迁移 conf/application.yml 旧配置键"
else
	die "迁移 conf/application.yml 失败，旧配置在 $backup_dir/conf 中，请按文档手工修改后启动"
fi

#-----------------------------------------------------------
# 8. 启动服务并等待健康检查
#-----------------------------------------------------------
echo "[INFO] 启动 $type 服务..."
bash "$start_script" start -s

port=$(awk '
BEGIN { sec = "" }
/^[^ \t#][^:]*:/ { sec = $0; sub(/:.*/, "", sec); next }
sec == "server" && /^[ \t]+port:[ \t]*[0-9]+/ { gsub(/[^0-9]/, "", $0); print $0; exit }
' "$conf_file")
if [ -z "$port" ]; then
	if [ "$type" = "server" ]; then
		port=2122
	else
		port=2123
	fi
fi
health_path="/check-system"
if [ "$type" = "agent" ]; then
	health_path="/"
fi
echo "[INFO] 等待服务健康检查（http://127.0.0.1:$port$health_path）..."
healthy=0
i=0
while [ $i -lt 60 ]; do
	if command -v curl >/dev/null 2>&1; then
		code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$port$health_path" 2>/dev/null || true)
		if [ -n "$code" ] && [ "$code" != "000" ]; then
			echo "[INFO] 健康检查通过（HTTP $code）"
			healthy=1
			break
		fi
	else
		if (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null; then
			echo "[INFO] 端口 $port 已监听"
			healthy=1
			break
		fi
	fi
	sleep 1
	i=$((i + 1))
done

if [ "$downloaded" = "1" ]; then
	rm -f "$pkg_file"
fi

if [ "$healthy" != "1" ]; then
	die "启动后 60 秒内健康检查未通过，请查看日志（$bin_abs_path/logs/）并按文档回滚（备份目录：$backup_dir）"
fi

echo ""
echo "=============================================="
echo "升级完成：$type $jar_name -> $new_jar"
echo "备份目录：$backup_dir"
echo "回滚：停服务后把 $backup_dir/bin 与 $backup_dir/lib 覆盖回安装目录，"
echo "      把 $backup_dir/conf 覆盖回 conf/，把 $backup_dir/data.tar.gz 解压回 data/，再用旧 JDK 启动。"
echo "=============================================="
exit 0
