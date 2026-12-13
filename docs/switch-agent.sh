#!/usr/bin/env bash
#
# Copyright (c) 2019 Of Him Code Technology Studio
# Jpom is licensed under Mulan PSL v2.
# You can use this software according to the terms and conditions of the Mulan PSL v2.
# You may obtain a copy of Mulan PSL v2 at:
# 			http://license.coscl.org.cn/MulanPSL2
# THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
# See the Mulan PSL v2 for more details.
#
# Jpom 插件端引擎一键切换（Java <-> Go）
#
# 适用布局（与官方安装包一致）：
#   <base>/bin/Agent.sh            Java 引擎启停脚本
#   <base>/bin/AgentGo.sh          Go 引擎启停脚本
#   <base>/bin/agent               Go 引擎二进制
#   <base>/bin/install-service.sh  （可选）systemd 单元安装器，包内提供时优先使用
#   <base>/conf/application.yml
#   <base>/data/                   插件端数据目录，本脚本只读不写
#
# 安全约定：
#   * 不提供「curl ... | bash」用法：请先下载本脚本与安装包，校验后再执行。
#     插件端安装包一律按同目录 .sha1 校验，脚本会自动比对并打印期望值与实际值，
#     也可以自己执行：sha1sum -c agent-go-<ver>-release-<os>-<arch>.tar.gz.sha1
#   * 日志中的密钥一律脱敏（只留前 2 位与长度），不打印任何密钥明文。
#   * 所有路径都加引号；不把外部输入拼进 shell 命令串执行。
#   * data/ 只读：只统计 sha256、文件数与总大小，绝不写入或删除其中任何文件。
#
# 退出码：
#   0 成功（含「已是目标引擎，无需切换」）
#   1 切换失败（已尝试回滚；日志里有回滚结论）
#   2 参数错误
#   3 预检不通过（目录不存在/不可写、磁盘不足、INSTALL.json 不可读、需要 root 等）
#   4 运行环境不支持（容器、只读挂载、Windows 等）
#
set -u -o pipefail

if [ -z "${BASH_VERSION:-}" ] || [ "${BASH_VERSINFO[0]:-0}" -lt 4 ]; then
	echo "需要 bash 4 及以上版本（当前：${BASH_VERSION:-unknown}）" >&2
	exit 2
fi

SCRIPT_VERSION="1.0.0"
DOWNLOAD_HOST="d2.jpom.download"
VERSIONS_TAG_URL="https://jpom.top/docs"
HEALTH_TIMEOUT=60
HEALTH_TIMEOUT_ROLLBACK=20
STOP_TIMEOUT=20
STOP_GRACE=5
STOP_TIMED_OUT=0

# --- 运行时状态（同时供 --json 结果输出）---
BASE=""
DATA_DIR=""
TARGET_ENGINE="go"
FROM_ENGINE=""
CHANNEL="release"
PKG_PATH=""
PKG_SHA1_ARG=""
PKG_VERSION=""
UNIT="jpom-agent.service"
UNIT_FILE_ARG=""
INSTANCE_ARG=""
UNIT_VERIFY_REASON=""
RUN_USER="${SUDO_USER:-$(id -un 2>/dev/null || echo "")}"
RUN_GROUP=""
DRY_RUN=0
ASSUME_YES=0
JSON_MODE=0
LOG_FILE_ARG=""
LOG_FILE=""
TS="$(date +%Y%m%d%H%M%S)"
TMPD=""
YAML_AWK=""
BACKUP_DIR=""
DATA_FP_BEFORE=""
DATA_FP_AFTER=""
DATA_FP_MATCH=""
HEALTH_MODE=""
HEALTH_ENGINE=""
HEALTH_VERSION=""
HEALTH_PORT=""
RESULT=""
ROLLBACK_DONE=0
USED_UNIT_PATH=""
USED_UNIT_OTHER=""
UNIT_OWNER_REASON=""
USED_SYSTEMD=0
ALLOW_DATA_INIT=0
# 引擎自维护的 data/*.json：INSTALL.json（安装 ID）、agent_authorize.json（密码留空时生成的
# 授权账号）、remote_version.json（远端版本信息缓存，Java/Go 都会在启动时重写，且体积不同）。
# 这三个文件每次换引擎都会变，只能豁免；其余 data/*.json 一律严格比对。
DATA_EXEMPT_FILES="INSTALL.json agent_authorize.json remote_version.json"
DATA_DETAIL_BEFORE=""
DATA_DETAIL_AFTER=""
AUTH_SOURCE=""
AUTH_VALUE=""
AES_KEY_VALUE=""
APPENDED_COUNT=0
MARKER_FILE=""
MARKER_PREEXIST=0
STEPS=8
STEP=0

# ------------------------------------------------------------------ 基础工具

have() { command -v "$1" >/dev/null 2>&1; }

abs_path() {
	local dir="$1"
	local out=""
	if out=$(cd "$dir" 2>/dev/null && pwd -P); then
		printf '%s' "$out"
		return 0
	fi
	return 1
}

# mask_secret 输出脱敏后的密钥（前 2 位 + 长度），日志只能用这个形式
mask_secret() {
	local value="$1"
	if [ -z "$value" ]; then
		printf '<empty>'
		return 0
	fi
	printf '%s***(%d)' "${value:0:2}" "${#value}"
}

json_escape() {
	local s="$1"
	s="${s//\\/\\\\}"
	s="${s//\"/\\\"}"
	s="$(printf '%s' "$s" | tr -d '\r\n')"
	printf '%s' "$s"
}

say() {
	local line="[switch-agent] $*"
	if [ "$JSON_MODE" = "1" ]; then
		printf '%s\n' "$line" >&2
	else
		printf '%s\n' "$line"
	fi
	if [ -n "$LOG_FILE" ]; then
		printf '%s\n' "$line" >>"$LOG_FILE" 2>/dev/null || true
	fi
	return 0
}

warn() {
	local line="[switch-agent][WARN] $*"
	printf '%s\n' "$line" >&2
	if [ -n "$LOG_FILE" ]; then
		printf '%s\n' "$line" >>"$LOG_FILE" 2>/dev/null || true
	fi
	return 0
}

step() {
	STEP=$((STEP + 1))
	say ""
	say "==== [$STEP/$STEPS] $* ===="
}

emit_json() {
	local code="$1" msg="$2"
	printf '{"result":"%s","exitCode":%s,"scriptVersion":"%s","from":"%s","to":"%s","base":"%s","dataDir":"%s","version":"%s","channel":"%s","unit":"%s","systemd":%s,"dryRun":%s,"backup":"%s","log":"%s","health":{"mode":"%s","engine":"%s","version":"%s","port":"%s"},"data":{"before":"%s","after":"%s","match":"%s","exempt":"%s","allowInit":%s},"unitOwned":%s,"stopTimedOut":%s,"rolledBack":%s,"message":"%s"}\n' \
		"$(json_escape "$RESULT")" "$code" "$(json_escape "$SCRIPT_VERSION")" \
		"$(json_escape "$FROM_ENGINE")" "$(json_escape "$TARGET_ENGINE")" \
		"$(json_escape "$BASE")" "$(json_escape "$DATA_DIR")" \
		"$(json_escape "$PKG_VERSION")" "$(json_escape "$CHANNEL")" \
		"$(json_escape "$UNIT")" "$USED_SYSTEMD" "$DRY_RUN" \
		"$(json_escape "$BACKUP_DIR")" "$(json_escape "$LOG_FILE")" \
		"$(json_escape "$HEALTH_MODE")" "$(json_escape "$HEALTH_ENGINE")" \
		"$(json_escape "$HEALTH_VERSION")" "$(json_escape "$HEALTH_PORT")" \
		"$(json_escape "$DATA_FP_BEFORE")" "$(json_escape "$DATA_FP_AFTER")" "$(json_escape "$DATA_FP_MATCH")" \
		"$(json_escape "$DATA_EXEMPT_FILES")" "$ALLOW_DATA_INIT" \
		"$USED_SYSTEMD" "$STOP_TIMED_OUT" "$ROLLBACK_DONE" "$(json_escape "$msg")"
}

# finish <code> <result> <message>
finish() {
	local code="$1" result="$2" msg="$3"
	RESULT="$result"
	if [ "$JSON_MODE" = "1" ]; then
		emit_json "$code" "$msg"
	else
		say ""
		say "结论：$msg"
	fi
	if [ -n "$LOG_FILE" ]; then
		printf '%s 结果=%s 退出码=%s 说明=%s\n' "$(date -Is)" "$result" "$code" "$msg" >>"$LOG_FILE" 2>/dev/null || true
	fi
	exit "$code"
}

cleanup() {
	if [ -n "$TMPD" ] && [ -d "$TMPD" ]; then
		rm -rf "$TMPD"
	fi
}
trap cleanup EXIT

usage() {
	cat <<'EOF'
Jpom 插件端引擎一键切换（Java <-> Go）

用法：
  bash switch-agent.sh --base DIR [选项]

必填：
  --base DIR         插件端根目录（含 bin/、conf/、data/ 的那一级）

选项：
  --to java|go       目标引擎，默认 go
  --package FILE     本地安装包（离线用），文件名形如 agent-go-<ver>-release-<os>-<arch>.tar.gz
                     未指定时按 --channel/--version 从下载中心在线获取
  --sha1 HEX         安装包的 sha1（与同目录 .sha1 文件二者其一）
  --version VER      目标版本号（仅在线下载用；缺省取 versions.<channel>.tag）
  --channel NAME     release | beta，默认 release
  --unit NAME        systemd 单元名，默认 jpom-agent.service
                     只有 ExecStart 的任一参数指向本 --base 的单元才会被接管
                     包内 install-service.sh 只认 jpom-agent.service / jpom-agent-<N>.service，
                     其它名字（如演练用的 jpom-agent-drill-1.service）自动改走兜底改写
  --instance N       显式实例号；默认由 --unit 推导（jpom-agent.service→1，jpom-agent-<N>.service→N）
                     与 --unit 不一致会直接报错，避免安装器写到默认单元上
  --unit-file PATH   显式指定单元文件路径（默认查 /etc/systemd/system 等标准位置）
  --user USER        服务运行用户，默认 $SUDO_USER（无则当前用户）
  --group GROUP      服务运行组，默认该用户主组
  --data-dir DIR     数据目录，默认 <base>/data（只读，绝不修改）
  --dry-run          只做预检并打印计划，不写文件、不动服务
  --yes              非交互确认（离线包无 .sha1 时必须显式给出，表示自担风险）
  --json             结果以单个 JSON 输出到 stdout（过程日志走 stderr 与 --log 文件）
  --log FILE         日志文件，默认 <base>/logs/switch-<时间戳>.log
  --allow-data-init  允许新引擎在 data/ 里新建文件（已有文件被改/删仍然回滚）
  --stop-timeout N   停止引擎最多等 N 秒（默认 20）；超时先 SIGTERM、等 5 秒仍不退就 SIGKILL，
                     打印「停止超时，已强制结束」并继续后续步骤（--json 的 stopTimedOut=1）

切换前请先把授权密码固定下来（否则 /info 无法鉴权）：
  * 在 conf/application.yml 写 jpom.authorize.agent-pwd: <固定密码>，
    鉴权串 = sha1(agent-name + "@" + agent-pwd)，脚本按同一算法算请求头；
  * 或直接写 jpom.authorize.authorize: <上面那串 sha1>（Java/Go 两端都认）；
  * 两者都空时新引擎首次启动会自行生成 data/agent_authorize.json（已豁免指纹），
    但 /info 拿不到 200，健康检查只能降级为「进程引擎 + 端口监听」。

多实例与复制出来的演练目录（重要）：
  * bin/Agent.sh 用固定 PID_TAG（默认 JPOM_AGENT_APPLICATION）按 ps 全局匹配进程，
    复制出来的目录如果沿用同一个 PID_TAG，它的 stop 会把你现役的 Java 插件端一起杀掉；
    多实例/演练副本请改副本里的 PID_TAG，或用独立用户/独立机器；
  * 单元名不是 jpom-agent.service / jpom-agent-<N>.service 时，安装器写不了，脚本只做兜底改写。

data/ 指纹规则：
  只比对 data/*.json，豁免 data/INSTALL.json、data/agent_authorize.json、
  data/remote_version.json（引擎启动/运行会自行创建或更新这三个文件）；
  其余文件的数量、大小、sha256 任一变化即回滚。
  单元接管规则：只接管 ExecStart/WorkingDirectory 落在本 --base 下的单元，
  同名但指向别的目录的单元一律按「非托管」处理，不会 stop/start 它。

退出码：
  0 成功 / 已是目标引擎（无需切换）
  1 切换失败（已尝试回滚）
  2 参数错误
  3 预检不通过（目录不可写、磁盘不足、INSTALL.json 不可读、需要 root 等）
  4 运行环境不支持（容器、只读挂载、Windows）

示例：
  # 1) 先看计划（不落地）
  bash switch-agent.sh --base /opt/jpom-agent --to go --dry-run

  # 2) 离线包切换：先自己校验 sha1，再执行
  sha1sum -c agent-go-<ver>-release-<os>-<arch>.tar.gz.sha1
  bash switch-agent.sh --base /opt/jpom-agent --to go \
       --package ./agent-go-<ver>-release-<os>-<arch>.tar.gz

  # 3) 回切 Java
  bash switch-agent.sh --base /opt/jpom-agent --to java

完整性校验（不要 curl | bash）：
  * 请先把本脚本下载到本地，确认来源是 https://jpom.top/docs/switch-agent.sh，再执行；
  * 插件端安装包按同目录 .sha1 校验，脚本会自动比对并打印期望值与实际值，
    也可自行执行：sha1sum -c <包名>.tar.gz.sha1
EOF
}

die() { # code message...
	local code="$1"
	shift
	finish "$code" "failed" "$*"
}

# ------------------------------------------------------------------ 参数解析

parse_args() {
	while [ "$#" -gt 0 ]; do
		case "$1" in
		--base)
			[ "$#" -ge 2 ] || die 2 "--base 需要一个目录参数"
			BASE="$2"
			shift 2
			;;
		--to)
			[ "$#" -ge 2 ] || die 2 "--to 需要一个取值（java|go）"
			TARGET_ENGINE="$2"
			shift 2
			;;
		--package)
			[ "$#" -ge 2 ] || die 2 "--package 需要一个文件路径"
			PKG_PATH="$2"
			shift 2
			;;
		--sha1)
			[ "$#" -ge 2 ] || die 2 "--sha1 需要一个 sha1 值"
			PKG_SHA1_ARG="$2"
			shift 2
			;;
		--version)
			[ "$#" -ge 2 ] || die 2 "--version 需要一个版本号"
			PKG_VERSION="$2"
			shift 2
			;;
		--channel)
			[ "$#" -ge 2 ] || die 2 "--channel 需要一个取值（release|beta）"
			CHANNEL="$2"
			shift 2
			;;
		--unit)
			[ "$#" -ge 2 ] || die 2 "--unit 需要一个单元名"
			UNIT="$2"
			shift 2
			;;
		--unit-file)
			[ "$#" -ge 2 ] || die 2 "--unit-file 需要一个路径"
			UNIT_FILE_ARG="$2"
			shift 2
			;;
		--instance)
			[ "$#" -ge 2 ] || die 2 "--instance 需要一个实例号（1、2、3…）"
			INSTANCE_ARG="$2"
			shift 2
			;;
		--user)
			[ "$#" -ge 2 ] || die 2 "--user 需要一个用户名"
			RUN_USER="$2"
			shift 2
			;;
		--group)
			[ "$#" -ge 2 ] || die 2 "--group 需要一个组名"
			RUN_GROUP="$2"
			shift 2
			;;
		--data-dir)
			[ "$#" -ge 2 ] || die 2 "--data-dir 需要一个目录"
			DATA_DIR="$2"
			shift 2
			;;
		--dry-run)
			DRY_RUN=1
			shift
			;;
		--yes|--assume-yes)
			ASSUME_YES=1
			shift
			;;
		--allow-data-init)
			ALLOW_DATA_INIT=1
			shift
			;;
		--stop-timeout)
			[ "$#" -ge 2 ] || die 2 "--stop-timeout 需要秒数"
			STOP_TIMEOUT="$2"
			shift 2
			;;
		--json)
			JSON_MODE=1
			shift
			;;
		--log)
			[ "$#" -ge 2 ] || die 2 "--log 需要一个文件路径"
			LOG_FILE_ARG="$2"
			shift 2
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			die 2 "未知参数：$1（用 --help 查看用法）"
			;;
		esac
	done

	case "$TARGET_ENGINE" in
	java|go) ;;
	*) die 2 "--to 只能是 java 或 go，当前：$TARGET_ENGINE" ;;
	esac
	case "$CHANNEL" in
	release|beta) ;;
	*) die 2 "--channel 只能是 release 或 beta，当前：$CHANNEL" ;;
	esac
	[ -n "$UNIT" ] || die 2 "--unit 不能为空"
	case "$UNIT" in
	*[[:cntrl:]/]*|*/*) die 2 "--unit 不能包含换行、控制字符或斜杠" ;;
	*.service) ;;
	*) die 2 "--unit 必须形如 jpom-agent.service" ;;
	esac
	if [ -z "$BASE" ]; then
		die 2 "缺少 --base（插件端根目录），用 --help 查看用法"
	fi
	if [ -n "$UNIT_FILE_ARG" ]; then
		case "$UNIT_FILE_ARG" in
		*[[:cntrl:]]*) die 2 "--unit-file 不能包含换行或控制字符" ;;
		esac
	fi
	case "$STOP_TIMEOUT" in
	''|*[!0-9]*) die 2 "--stop-timeout 必须是正整数秒，当前：$STOP_TIMEOUT" ;;
	esac
	if [ "$STOP_TIMEOUT" -lt 1 ]; then
		die 2 "--stop-timeout 必须是正整数秒，当前：$STOP_TIMEOUT"
	fi
	if [ -n "$INSTANCE_ARG" ]; then
		case "$INSTANCE_ARG" in
		''|*[!0-9]*) die 2 "--instance 必须是正整数（1、2、3…），当前：$INSTANCE_ARG" ;;
		0*) die 2 "--instance 必须是正整数（1、2、3…），当前：$INSTANCE_ARG" ;;
		esac
		if [ "$INSTANCE_ARG" -lt 1 ]; then
			die 2 "--instance 必须是正整数（1、2、3…），当前：$INSTANCE_ARG"
		fi
		local_user_instance=$(unit_instance_of_name "$UNIT")
		if [ -n "$local_user_instance" ] && [ "$local_user_instance" != "$INSTANCE_ARG" ]; then
			die 2 "--instance $INSTANCE_ARG 与 --unit $UNIT 推导出的实例号 $local_user_instance 不一致"
		fi
		if [ -z "$local_user_instance" ] && [ "$(installer_unit_for_instance "$INSTANCE_ARG")" != "$UNIT" ]; then
			die 2 "--instance $INSTANCE_ARG 对应单元 $(installer_unit_for_instance "$INSTANCE_ARG")，与 --unit $UNIT 不一致"
		fi
	fi
	case "$RUN_USER" in
	*[[:cntrl:]]*) die 2 "--user 不能包含换行或控制字符" ;;
	esac
	case "$RUN_GROUP" in
	*[[:cntrl:]]*) die 2 "--group 不能包含换行或控制字符" ;;
	esac
	return 0
}

# ------------------------------------------------------------------ YAML 读写
# 只处理 Jpom 配置里出现的「缩进映射 + 标量」子集，awk 实现，不引入 python 依赖。

yaml_helpers_init() {
	YAML_AWK="$TMPD/yaml.awk"
	cat >"$YAML_AWK" <<'AWK'
BEGIN { n = 0 }
{
	line = $0
	sub(/\r$/, "", line)
	n++
	raw[n] = line
}
END {
	split("", path)
	split("", indent)
	stackN = 0
	for (i = 1; i <= n; i++) {
		l = raw[i]
		t = l
		sub(/^[ \t]+/, "", t)
		indent[i] = -1
		path[i] = ""
		if (t == "") continue
		if (substr(t, 1, 1) == "#") continue
		if (substr(t, 1, 2) == "- ") continue
		if (t !~ /^[^:]+:/) continue
		match(l, /^ */)
		ind = RLENGTH
		rest = substr(l, ind + 1)
		k = rest
		sub(/:.*/, "", k)
		sub(/[ \t]+$/, "", k)
		while (stackN > 0 && sind[stackN] >= ind) stackN--
		p = (stackN > 0) ? spath[stackN] : ""
		kp = (p == "") ? k : p "." k
		path[i] = kp
		indent[i] = ind
		stackN++
		sind[stackN] = ind
		spath[stackN] = kp
	}
	if (mode == "exists") {
		found = 0
		for (i = 1; i <= n; i++) {
			if (path[i] == path_arg) { found = 1; break }
		}
		print found
		exit 0
	}
	if (mode == "get") {
		val = ""
		for (i = 1; i <= n; i++) {
			if (path[i] != path_arg) continue
			v = raw[i]
			sub(/^[ ]*[^:]*:[ \t]*/, "", v)
			sub(/[ \t]+#.*$/, "", v)
			q = substr(v, 1, 1)
			if (q == "\"" || q == "'") {
				v = substr(v, 2)
				if (substr(v, length(v), 1) == q) v = substr(v, 1, length(v) - 1)
			}
			val = v
			break
		}
		print val
		exit 0
	}
	if (mode == "end") {
		for (i = 1; i <= n; i++) {
			if (path[i] != path_arg) continue
			pind = indent[i]
			last = i
			childind = pind + 2
			gotchild = 0
			for (j = i + 1; j <= n; j++) {
				if (indent[j] == -1) continue
				if (indent[j] <= pind) break
				if (!gotchild) { childind = indent[j]; gotchild = 1 }
				last = j
			}
			print (last + 1) " " childind
			exit 0
		}
		print "0 2"
		exit 0
	}
	print ""
}
AWK
}

yaml_exists() { # file path -> 1/0
	awk -f "$YAML_AWK" -v mode=exists -v path_arg="$2" "$1" 2>/dev/null || echo 0
}

yaml_get() { # file path -> value
	awk -f "$YAML_AWK" -v mode=get -v path_arg="$2" "$1" 2>/dev/null || true
}

yaml_block_end() { # file path -> "<插入行号> <子缩进>"
	awk -f "$YAML_AWK" -v mode=end -v path_arg="$2" "$1" 2>/dev/null || echo "0 2"
}

yaml_insert() { # file lineno text
	local file="$1" at="$2" text="$3" tmp
	tmp="${file}.swtmp.$$"
	if ! awk -v at="$at" -v text="$text" '{ if (NR == at) print text; print } END { if (at > NR) print text }' "$file" >"$tmp"; then
		rm -f "$tmp"
		return 1
	fi
	if ! cat "$tmp" >"$file"; then
		rm -f "$tmp"
		return 1
	fi
	rm -f "$tmp"
	return 0
}

# yaml_ensure_key <file> <dotted.path> [value]
# 仅在键缺失时追加：追加到该键父块的末尾（父块缺失时先补齐父块）。
# 为什么不直接堆到文件末尾：重复的顶层 jpom: 会让 YAML 解析器报重复键
# （Go 端 gopkg.in/yaml.v3 直接报错，Spring 侧同样不可靠），插件端会起不来。
yaml_ensure_key() {
	local file="$1" path="$2" value="${3:-}"
	if [ "$(yaml_exists "$file" "$path")" = "1" ]; then
		return 0
	fi
	local parent="" key="${path##*.}" ends at ind total spaces
	case "$path" in
	*.*) parent="${path%.*}" ;;
	esac
	if [ -n "$parent" ]; then
		yaml_ensure_key "$file" "$parent" "" || return 1
	fi
	if [ -n "$parent" ]; then
		ends=$(yaml_block_end "$file" "$parent")
		at="${ends%% *}"
		ind="${ends##* }"
	else
		total=$(wc -l <"$file" | tr -d ' ')
		at=$((total + 1))
		ind=0
	fi
	case "$at" in
	''|*[!0-9]*|0*) return 1 ;;
	esac
	spaces=$(printf '%*s' "$ind" '')
	if [ -n "$value" ]; then
		yaml_insert "$file" "$at" "${spaces}${key}: ${value}"
	else
		yaml_insert "$file" "$at" "${spaces}${key}:"
	fi
}

# ------------------------------------------------------------------ 探测

marker_engine() {
	if [ -r "$MARKER_FILE" ]; then
		awk -F= '$1 == "engine" {print $2; exit}' "$MARKER_FILE" 2>/dev/null || true
	fi
}

proc_engine() { # -> go|java|unknown
	local pidfile="$BASE/bin/agent.pid" pid="" args=""
	[ -r "$pidfile" ] || return 1
	pid=$(tr -dc '0-9' <"$pidfile" 2>/dev/null)
	[ -n "$pid" ] || return 1
	kill -0 "$pid" 2>/dev/null || return 1
	args=$(ps -o args= -p "$pid" 2>/dev/null || true)
	[ -n "$args" ] || return 0
	case "$args" in
	*JPOM_AGENT_APPLICATION*|*-jar*) printf 'java' ;;
	*bin/agent*) printf 'go' ;;
	*) printf 'unknown' ;;
	esac
	return 0
}

engine_of_base() { # -> java|go|none
	local has_java=0 has_go=0 up="" value=""
	[ -f "$BASE/bin/Agent.sh" ] && has_java=1
	[ -f "$BASE/bin/agent" ] && has_go=1
	if [ "$has_java" = "1" ] && [ "$has_go" = "1" ]; then
		# 两者都在：systemd 单元的 ExecStart 最权威，其次运行中进程，再次切换标记
		up=$(unit_lookup 2>/dev/null || true)
		if [ -n "$up" ] && [ -r "$up" ] && unit_ownership "$up" >/dev/null 2>&1; then
			if grep -q 'AgentGo\.sh' "$up" 2>/dev/null; then
				printf 'go'
				return 0
			fi
			if grep -q 'Agent\.sh' "$up" 2>/dev/null; then
				printf 'java'
				return 0
			fi
		fi
		value=$(proc_engine 2>/dev/null || true)
		if [ "$value" = "go" ] || [ "$value" = "java" ]; then
			printf '%s' "$value"
			return 0
		fi
		value=$(marker_engine)
		if [ "$value" = "go" ] || [ "$value" = "java" ]; then
			printf '%s' "$value"
			return 0
		fi
		# 都没有证据时按 Java 处理（Java 是原始引擎），并提示
		warn "bin/Agent.sh 与 bin/agent 同时存在且无单元/进程/标记可取，按 java 处理"
		printf 'java'
		return 0
	fi
	if [ "$has_go" = "1" ]; then
		printf 'go'
		return 0
	fi
	if [ "$has_java" = "1" ]; then
		printf 'java'
		return 0
	fi
	printf 'none'
}

unit_lookup() { # -> 单元文件路径（失败返回 1）
	if [ -n "$UNIT_FILE_ARG" ]; then
		if [ -f "$UNIT_FILE_ARG" ]; then
			printf '%s' "$UNIT_FILE_ARG"
			return 0
		fi
		return 1
	fi
	local p
	for p in "/etc/systemd/system/$UNIT" "/usr/lib/systemd/system/$UNIT" "/lib/systemd/system/$UNIT"; do
		if [ -f "$p" ]; then
			printf '%s' "$p"
			return 0
		fi
	done
	return 1
}

# normalize_path：能解析就解析真实路径（符号链接/相对路径），解析不了只去掉尾部斜杠
normalize_path() {
	local p="$1" out=""
	[ -n "$p" ] || return 1
	if out=$(readlink -f "$p" 2>/dev/null) && [ -n "$out" ]; then
		printf '%s' "$out"
		return 0
	fi
	printf '%s' "${p%/}"
	return 0
}

# split_argv：把一行命令行按「双引号包裹算整体」切成 token，每行一个
split_argv() {
	awk '{
		s = $0
		q = 0
		tok = ""
		n = length(s)
		for (i = 1; i <= n; i++) {
			c = substr(s, i, 1)
			if (c == "\"") { q = 1 - q; continue }
			if (c == " " && q == 0) {
				if (tok != "") { print tok; tok = "" }
				continue
			}
			tok = tok c
		}
		if (tok != "") print tok
	}'
}

# unit_execstart_tokens <unit_path>：输出 ExecStart 的全部 argv token（每行一个）
# 必须看整条 argv：官方 install-service.sh 生成的单元是 bash 包装，
# ExecStart=/bin/bash <base>/bin/Agent.sh start -s，systemctl show 里 path= 只是 /bin/bash，
# 只看 path= 会把本目录自己的单元误判成「外来单元」，于是不肯 stop/重写，切换后重启又回退 java。
unit_execstart_tokens() {
	local up="$1" show="" argv="" raw=""
	if have systemctl; then
		show=$(systemctl show -p ExecStart -p WorkingDirectory "$UNIT" 2>/dev/null || true)
	fi
	if [ -n "$show" ]; then
		printf '%s\n' "$show" | tr ';' '\n' | sed -n 's/.*argv\[\][[:space:]]*=[[:space:]]*//p' |
			while IFS= read -r argv; do
				printf '%s\n' "$argv" | split_argv
			done
		printf '%s\n' "$show" | tr ';' '\n' | sed -n 's/.*[[:space:]]path=\([^ ;}]*\).*/\1/p'
		return 0
	fi
	[ -r "$up" ] || return 0
	raw=$(grep -E '^ExecStart=' "$up" 2>/dev/null | head -1 | sed 's/^ExecStart=//')
	while [ "${raw#[-@+!]}" != "$raw" ]; do raw="${raw#[-@+!]}"; done
	printf '%s\n' "$raw" | split_argv
	return 0
}

unit_workdir() { # <unit_path> -> WorkingDirectory（可能为空）
	local up="$1" show="" wd=""
	if have systemctl; then
		show=$(systemctl show -p WorkingDirectory "$UNIT" 2>/dev/null || true)
	fi
	if [ -n "$show" ]; then
		wd=$(printf '%s\n' "$show" | sed -n 's/^WorkingDirectory=//p' | head -1)
	fi
	if [ -z "$wd" ] && [ -r "$up" ]; then
		wd=$(grep -E '^WorkingDirectory=' "$up" 2>/dev/null | head -1 | sed 's/^WorkingDirectory=//')
		while [ "${wd#[-@+!]}" != "$wd" ]; do wd="${wd#[-@+!]}"; done
		wd=$(printf '%s' "$wd" | tr -d '"')
	fi
	printf '%s' "$wd"
}

# unit_instance_of_name：把单元名映射成 install-service.sh 认的实例号
#   jpom-agent.service -> 1；jpom-agent-<N>.service -> N；其它名字 -> 空（安装器写不了）
unit_instance_of_name() {
	local n=""
	case "$1" in
	jpom-agent.service) printf '1' ;;
	jpom-agent-*.service)
		# 只认纯数字且不以 0 开头的实例号；jpom-agent-drill-1.service 这类自定义名返回空
		n="${1#jpom-agent-}"
		n="${n%.service}"
		case "$n" in
		''|*[!0-9]*|0*) printf '' ;;
		*) printf '%s' "$n" ;;
		esac
		;;
	*) printf '' ;;
	esac
}

# installer_unit_for_instance：install-service.sh --instance N 会写哪个单元
installer_unit_for_instance() {
	if [ "${1:-1}" = "1" ]; then
		printf 'jpom-agent.service'
	else
		printf 'jpom-agent-%s.service' "$1"
	fi
}

# unit_execstart_display：给日志用的一行 ExecStart（不带 argv[]/path= 之类的结构噪音）
unit_execstart_display() {
	local up="$1" show="" line=""
	if have systemctl; then
		show=$(systemctl show -p ExecStart "$UNIT" 2>/dev/null || true)
	fi
	if [ -n "$show" ]; then
		line=$(printf '%s\n' "$show" | tr ';' '\n' | sed -n 's/.*argv\[\][[:space:]]*=[[:space:]]*//p' | head -1)
	fi
	if [ -z "$line" ] && [ -r "$up" ]; then
		line=$(grep -E '^ExecStart=' "$up" 2>/dev/null | head -1 | sed 's/^ExecStart=//')
	fi
	printf '%s' "$line" | sed 's/[[:space:]]*$//'
}

# units_snapshot <outfile> <dir>...：记录目录下所有 *.service 的 sha256，并把内容留底
units_snapshot() {
	local out="$1" dir="" f="" key=""
	shift
	: >"$out" 2>/dev/null || return 0
	mkdir -p "$TMPD/unitsnap" 2>/dev/null || true
	for dir in "$@"; do
		[ -d "$dir" ] || continue
		for f in "$dir"/*.service; do
			[ -f "$f" ] || continue
			key=$(printf '%s' "$f" | tr '/' '_')
			cp -f "$f" "$TMPD/unitsnap/$key" 2>/dev/null || true
			printf '%s\t%s\n' "$(sha256sum "$f" 2>/dev/null | awk '{print $1}')" "$f" >>"$out"
		done
	done
	return 0
}

# units_snapshot_diff <before> <target>：其它单元被改/删的列表
units_snapshot_diff() {
	local before="$1" target="$2" hash="" path=""
	[ -f "$before" ] || return 0
	while IFS=$'\t' read -r hash path; do
		[ -n "$path" ] || continue
		[ "$path" = "$target" ] && continue
		if [ ! -f "$path" ]; then
			printf 'deleted:%s\n' "$path"
			continue
		fi
		if [ "$(sha256sum "$path" 2>/dev/null | awk '{print $1}')" != "$hash" ]; then
			printf 'modified:%s\n' "$path"
		fi
	done <"$before"
	return 0
}

# units_snapshot_restore <before> [skip]：把快照里除 skip 之外的单元还原回去
units_snapshot_restore() {
	local before="$1" skip="${2:-}" hash="" path="" key=""
	[ -f "$before" ] || return 0
	while IFS=$'\t' read -r hash path; do
		[ -n "$path" ] || continue
		[ "$path" = "$skip" ] && continue
		key=$(printf '%s' "$path" | tr '/' '_')
		[ -f "$TMPD/unitsnap/$key" ] || continue
		cp -f "$TMPD/unitsnap/$key" "$path" 2>/dev/null || true
	done <"$before"
	return 0
}

# verify_unit_write <engine> <unit_path>：写单元之后必须成立的三件事
#   1) 写的就是 --unit 那个单元（文件名一致），没有默默改写别的单元
#   2) ExecStart 指向 <base>/bin/AgentGo.sh（java 方向是 Agent.sh）
#   3) 归属判定仍然成立（D1/D5 规则）
verify_unit_write() {
	local engine="$1" up="$2" script="Agent.sh" expect="" exec_line="" argv=""
	[ "$engine" = "go" ] && script="AgentGo.sh"
	expect="$BASE/bin/$script"
	UNIT_VERIFY_REASON=""
	if [ "$(basename "$up")" != "$UNIT" ]; then
		UNIT_VERIFY_REASON="写回的目标单元是 $(basename "$up")，不是 --unit $UNIT"
		return 1
	fi
	if [ ! -f "$up" ]; then
		UNIT_VERIFY_REASON="目标单元文件不存在：$up"
		return 1
	fi
	exec_line=$(grep -E '^ExecStart=' "$up" 2>/dev/null | head -1 | sed 's/^ExecStart=//')
	case "$exec_line" in
	*"$expect"*) ;;
	*)
		UNIT_VERIFY_REASON="单元 ExecStart=$exec_line 未指向 $expect"
		return 1
		;;
	esac
	if have systemctl; then
		argv=$(unit_execstart_tokens "$up" 2>/dev/null | tr '\n' ' ')
		if [ -n "$argv" ]; then
			case "$argv" in
			*"$expect"*) ;;
			*)
				UNIT_VERIFY_REASON="systemctl show 的 ExecStart 里没有 $expect（实际：$argv）"
				return 1
				;;
			esac
		fi
	fi
	if ! unit_ownership "$up" >/dev/null 2>&1; then
		UNIT_VERIFY_REASON="写后归属校验失败：$UNIT_OWNER_REASON"
		return 1
	fi
	return 0
}

# unit_ownership <unit_path>：这个单元是不是本次 --base 的
#   0 = 属于；1 = 不属于；2 = 无法判定（归属说明写入 UNIT_OWNER_REASON）
# 只按单元名认领会误伤同机其它插件端：单元名可以重名，同名单元可能正托管着别的目录。
# 判定规则：ExecStart 的**所有**参数里，任一参数的真实路径落在 $BASE 下即属于本目录
# （覆盖 bash 包装、env 前缀、相对路径），WorkingDirectory 作为辅助判据。
# 解析不出任何线索时按「不属于」保守处理，并把判断依据写进 UNIT_OWNER_REASON。
unit_ownership() {
	local up="$1" base_real="" wd="" tokens="" t norm="" matched="" seen=""
	UNIT_OWNER_REASON=""
	base_real=$(normalize_path "$BASE" 2>/dev/null || printf '%s' "$BASE")
	wd=$(unit_workdir "$up" 2>/dev/null || true)
	tokens=$(unit_execstart_tokens "$up" 2>/dev/null | awk '!seen[$0]++')
	if [ -z "$tokens" ] && [ -z "$wd" ]; then
		UNIT_OWNER_REASON="单元里解析不到 ExecStart/WorkingDirectory，无法判定归属（按外来单元处理）"
		return 2
	fi
	while IFS= read -r t; do
		[ -n "$t" ] || continue
		seen="${seen} ${t}"
		# 只把「像路径」的参数当候选：start、-s、VAR=x 这类没有 / 的直接跳过
		case "$t" in */*) ;; *) continue ;; esac
		# 相对路径按 WorkingDirectory 拼成绝对路径
		if [ "${t#/}" = "$t" ]; then
			[ -n "$wd" ] || continue
			t="${wd%/}/$t"
		fi
		norm=$(normalize_path "$t" 2>/dev/null || printf '%s' "$t")
		case "$norm" in
		"$base_real"|"$base_real"/*)
			matched="$norm"
			break
			;;
		esac
	done <<<"$tokens"
	if [ -n "$matched" ]; then
		UNIT_OWNER_REASON="ExecStart 参数 $matched 位于 $base_real 下"
		return 0
	fi
	if [ -n "$wd" ]; then
		norm=$(normalize_path "$wd" 2>/dev/null || printf '%s' "$wd")
		if [ "$norm" = "$base_real" ]; then
			UNIT_OWNER_REASON="WorkingDirectory=$wd 等于 $base_real"
			return 0
		fi
	fi
	UNIT_OWNER_REASON="ExecStart 参数均不在 $base_real 下；WorkingDirectory=${wd:-<空>}"
	return 1
}

systemd_managed() { # 0 = 由「属于本 base」的 systemd 单元托管
	have systemctl || return 1
	local up="" own=0
	up=$(unit_lookup 2>/dev/null || true)
	[ -n "$up" ] || return 1
	USED_UNIT_PATH=""
	if [ -z "$UNIT_FILE_ARG" ] && [ ! -d /run/systemd/system ]; then
		# 单元文件在、但 systemd 没在跑（chroot/救援环境）：按未托管处理
		UNIT_OWNER_REASON="systemd 未运行（/run/systemd/system 不存在）"
		USED_UNIT_OTHER="$up"
		return 1
	fi
	own=0
	unit_ownership "$up" || own=$?
	if [ "$own" != "0" ]; then
		USED_UNIT_OTHER="$up"
		[ -n "$UNIT_OWNER_REASON" ] || UNIT_OWNER_REASON="无法判定归属"
		return 1
	fi
	USED_UNIT_OTHER=""
	USED_UNIT_PATH="$up"
	return 0
}

yml_port() {
	local port
	port=$(yaml_get "$BASE/conf/application.yml" "server.port" 2>/dev/null || true)
	case "$port" in
	''|*[!0-9]*) port="2123" ;;
	esac
	printf '%s' "$port"
}

# ------------------------------------------------------------------ data/ 指纹

# data/*.json 里有两个文件由引擎在启动时自行创建/更新（密码留空时生成授权账号、
# 首次安装生成 INSTALL.json），它们不参与指纹比对：否则「按文档删掉副本里的
# INSTALL.json 再切换」这类正常操作会被判成「data 被改」而强制回滚。
data_exempt_note() {
	printf '豁免：data/INSTALL.json、data/agent_authorize.json、data/remote_version.json（引擎会自行创建/更新）'
}

data_is_exempt() {
	case " $DATA_EXEMPT_FILES " in
	*" $1 "*) return 0 ;;
	esac
	return 1
}

data_fingerprint() { # -> "<文件数> <总字节> <sha256>"
	local dir="$1" count=0 total=0 acc="" f size hash name
	if [ ! -d "$dir" ]; then
		printf '0 0 -'
		return 0
	fi
	while IFS= read -r -d '' f; do
		name=$(basename "$f")
		data_is_exempt "$name" && continue
		size=$(wc -c <"$f" 2>/dev/null | tr -d ' ')
		hash=$(sha256sum "$f" 2>/dev/null | awk '{print $1}')
		[ -n "$hash" ] || hash="unreadable"
		count=$((count + 1))
		total=$((total + ${size:-0}))
		acc="${acc}${hash}  ${name}
"
	done < <(find "$dir" -maxdepth 1 -type f -name '*.json' -print0 2>/dev/null | sort -z)
	local combined="-"
	if [ -n "$acc" ]; then
		combined=$(printf '%s' "$acc" | sha256sum | awk '{print $1}')
	fi
	printf '%s %s %s' "$count" "$total" "$combined"
}

# data_detail <dir> <outfile>：逐文件 "sha256 文件名"（已剔除豁免项），用于差异定位
data_detail() {
	local dir="$1" out="$2" f name
	: >"$out" 2>/dev/null || return 0
	[ -d "$dir" ] || return 0
	while IFS= read -r -d '' f; do
		name=$(basename "$f")
		data_is_exempt "$name" && continue
		printf '%s  %s\n' "$(sha256sum "$f" 2>/dev/null | awk '{print $1}')" "$name" >>"$out"
	done < <(find "$dir" -maxdepth 1 -type f -name '*.json' -print0 2>/dev/null | sort -z)
	return 0
}

# data_diff <before> <after>：输出 added:/removed:/modified: 行
data_diff() {
	awk '
		FNR == NR { bh[$2] = $1; next }
		{ ah[$2] = $1 }
		END {
			for (n in ah) {
				if (!(n in bh)) printf "added:%s\n", n
				else if (bh[n] != ah[n]) printf "modified:%s\n", n
			}
			for (n in bh) if (!(n in ah)) printf "removed:%s\n", n
		}
	' "$1" "$2" 2>/dev/null | sort
}

# ------------------------------------------------------------------ 备份

do_backup() {
	BACKUP_DIR="$BASE/bin/backup/switch-$TS"
	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将备份 bin/、conf/、单元文件到 $BACKUP_DIR"
		return 0
	fi
	mkdir -p "$BACKUP_DIR" || die 3 "无法创建备份目录 $BACKUP_DIR"
	chmod 700 "$BACKUP_DIR" 2>/dev/null || true
	tar -czf "$BACKUP_DIR/bin.tar.gz" -C "$BASE" --exclude='bin/backup' bin 2>/dev/null ||
		die 3 "备份 bin/ 失败（$BASE/bin）"
	if [ -d "$BASE/conf" ]; then
		tar -czf "$BACKUP_DIR/conf.tar.gz" -C "$BASE" conf 2>/dev/null ||
			die 3 "备份 conf/ 失败（$BASE/conf）"
	fi
	# 只备份属于本 base 的单元：别人的单元既不能动，也不该出现在我们的备份里
	local up=""
	if [ "$USED_SYSTEMD" = "1" ] && [ -n "$USED_UNIT_PATH" ] && [ -r "$USED_UNIT_PATH" ]; then
		up="$USED_UNIT_PATH"
		cp -a "$up" "$BACKUP_DIR/$UNIT" 2>/dev/null || true
		chmod 600 "$BACKUP_DIR/$UNIT" 2>/dev/null || true
	fi
	{
		printf 'switch-agent %s\n' "$SCRIPT_VERSION"
		printf 'time=%s\n' "$(date -Is)"
		printf 'base=%s\n' "$BASE"
		printf 'data-dir=%s\n' "$DATA_DIR"
		printf 'from-engine=%s\n' "$FROM_ENGINE"
		printf 'to-engine=%s\n' "$TARGET_ENGINE"
		printf 'unit=%s\n' "$UNIT"
		printf 'unit-file=%s\n' "@@{up:-<未托管，不备份>}"
		printf 'data-exempt=%s\n' "$DATA_EXEMPT_FILES"
		printf 'data-allow-init=%s\n' "$ALLOW_DATA_INIT"
		printf 'package=%s\n' "$PKG_PATH"
		printf 'package-version=%s\n' "$PKG_VERSION"
		printf 'data-fingerprint-before=%s\n' "$DATA_FP_BEFORE"
	} >"$BACKUP_DIR/META.txt"
	say "备份完成：$BACKUP_DIR（bin.tar.gz / conf.tar.gz / META.txt）"
	return 0
}

restore_bin_conf() {
	if [ -f "$BACKUP_DIR/bin.tar.gz" ]; then
		tar -xzf "$BACKUP_DIR/bin.tar.gz" -C "$BASE" 2>/dev/null || warn "恢复 bin/ 失败，请手工从 $BACKUP_DIR/bin.tar.gz 解压"
	fi
	if [ -f "$BACKUP_DIR/conf.tar.gz" ]; then
		tar -xzf "$BACKUP_DIR/conf.tar.gz" -C "$BASE" 2>/dev/null || warn "恢复 conf/ 失败，请手工从 $BACKUP_DIR/conf.tar.gz 解压"
	fi
	# 备份 tar 不会删除本次新增的文件，按登记清单清理
	local added="$BACKUP_DIR/added-files.txt" entry
	if [ -f "$added" ]; then
		while IFS= read -r entry; do
			[ -n "$entry" ] || continue
			rm -f "$BASE/$entry" 2>/dev/null || true
		done <"$added"
	fi
	return 0
}

write_marker() { # engine
	[ -n "$MARKER_FILE" ] || return 0
	if [ "$DRY_RUN" = "1" ]; then
		return 0
	fi
	{
		printf 'engine=%s\n' "$1"
		printf 'version=%s\n' "${PKG_VERSION:-}"
		printf 'switchedAt=%s\n' "$(date -Is)"
		printf 'by=switch-agent %s\n' "$SCRIPT_VERSION"
	} >"$MARKER_FILE" 2>/dev/null || warn "写引擎标记失败：$MARKER_FILE"
}

# ------------------------------------------------------------------ 安装包

detect_platform() { # -> "<os> <arch>"
	local os arch
	case "$(uname -s 2>/dev/null || echo unknown)" in
	Linux) os="linux" ;;
	Darwin) os="darwin" ;;
	*) os="unknown" ;;
	esac
	case "$(uname -m 2>/dev/null || echo unknown)" in
	x86_64|amd64) arch="amd64" ;;
	aarch64|arm64) arch="arm64" ;;
	*) arch="unknown" ;;
	esac
	printf '%s %s' "$os" "$arch"
}

pkg_version_from_name() {
	local name
	[ -n "${1:-}" ] || return 0
	name="$(basename "$1")"
	case "$name" in
	agent-go-*-release-*.tar.gz)
		name="${name#agent-go-}"
		printf '%s' "${name%%-release-*}"
		;;
	esac
	return 0
}

sha1_of_file() { sha1sum "$1" 2>/dev/null | awk '{print $1}'; }

verify_package_sha1() { # file
	local file="$1" expect="" actual=""
	if [ -n "$PKG_SHA1_ARG" ]; then
		expect="$PKG_SHA1_ARG"
		say "校验方式：sha1sum \"${file}\" 应等于 --sha1 传入值 $expect"
	elif [ -r "${file}.sha1" ]; then
		expect=$(awk '{print $1; exit}' "${file}.sha1" 2>/dev/null)
		say "校验方式：sha1sum \"${file}\" 应等于 ${file}.sha1 里的 $expect"
		say "          也可自行执行：sha1sum -c \"$(basename "$file").sha1\""
	fi
	if [ -z "$expect" ]; then
		if [ "$ASSUME_YES" = "1" ]; then
			warn "安装包没有 .sha1 也没有 --sha1，已按 --yes 承担完整性风险：$file"
			return 0
		fi
		say "拒绝继续：找不到 $file.sha1，也没有 --sha1 参数。"
		say "  可选做法：1) 从下载中心取同名 .sha1 放在包旁边；2) 传 --sha1 <值>；"
		say "           3) 明确自担风险加 --yes 重新执行。"
		return 3
	fi
	actual=$(sha1_of_file "$file")
	if [ -z "$actual" ]; then
		say "无法计算 sha1（缺 sha1sum？）：$file"
		return 1
	fi
	if [ "$actual" != "$expect" ]; then
		say "sha1 校验失败：期望 $expect，实际 $actual"
		return 1
	fi
	say "sha1 校验通过：$actual"
	return 0
}

download_to() { # url dest
	local url="$1" dest="$2"
	if have curl; then
		curl -fsSL -o "$dest" "$url"
		return $?
	fi
	if have wget; then
		wget -q -O "$dest" "$url"
		return $?
	fi
	return 127
}

fetch_text() { # url
	local url="$1"
	if have curl; then
		curl -fsSL "$url" 2>/dev/null
		return $?
	fi
	if have wget; then
		wget -q -O - "$url" 2>/dev/null
		return $?
	fi
	return 127
}

acquire_package() {
	local os arch url base_name size ver_rc
	read -r os arch <<-EOF
		$(detect_platform)
	EOF
	if [ -n "$PKG_PATH" ]; then
		[ -f "$PKG_PATH" ] || die 3 "安装包不存在：$PKG_PATH"
		[ -r "$PKG_PATH" ] || die 3 "安装包不可读：$PKG_PATH"
		size=$(wc -c <"$PKG_PATH" | tr -d ' ')
		say "使用本地安装包：$PKG_PATH（$size 字节）"
		[ -n "$PKG_VERSION" ] || PKG_VERSION=$(pkg_version_from_name "$PKG_PATH")
		ver_rc=0
		verify_package_sha1 "$PKG_PATH" || ver_rc=$?
		if [ "$ver_rc" = "3" ]; then
			die 3 "缺少安装包校验信息（详见上面的提示）"
		fi
		if [ "$ver_rc" != "0" ]; then
			die 1 "安装包 sha1 校验失败：$PKG_PATH"
		fi
		return 0
	fi

	local tag_url="${VERSIONS_TAG_URL}/versions.${CHANNEL}.tag"
	if [ -z "$PKG_VERSION" ]; then
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 将取最新版本号：$tag_url"
			PKG_VERSION="<version>"
		else
			say "获取最新版本号：$tag_url"
			PKG_VERSION=$(fetch_text "$tag_url" | tr -d ' \r\n' | head -c 40)
			if [ -z "$PKG_VERSION" ]; then
				die 3 "取版本号失败（$tag_url），可改用 --version 指定"
			fi
		fi
	fi
	if [ "$os" = "unknown" ] || [ "$arch" = "unknown" ]; then
		die 4 "无法识别平台（$(uname -s 2>/dev/null)/$(uname -m 2>/dev/null)），请用 --package 指定本地包"
	fi
	base_name="agent-go-${PKG_VERSION}-release-${os}-${arch}.tar.gz"
	url="https://${DOWNLOAD_HOST}/${CHANNEL}/${PKG_VERSION}/${base_name}"
	say "在线取包：$url"
	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将下载该包与 ${url}.sha1，并按 .sha1 校验完整性"
		return 0
	fi
	PKG_PATH="$TMPD/$base_name"
	if ! download_to "$url" "$PKG_PATH"; then
		die 1 "下载失败：$url"
	fi
	if download_to "${url}.sha1" "${PKG_PATH}.sha1"; then
		say "已下载校验文件：${base_name}.sha1"
	else
		warn "下载 .sha1 失败：${url}.sha1"
	fi
	ver_rc=0
	verify_package_sha1 "$PKG_PATH" || ver_rc=$?
	if [ "$ver_rc" = "3" ]; then
		die 3 "缺少安装包校验信息（详见上面的提示）"
	fi
	if [ "$ver_rc" != "0" ]; then
		die 1 "安装包 sha1 校验失败：$url"
	fi
	return 0
}

extract_package() { # pkg dest -> 顶层目录
	local pkg="$1" dest="$2" top=""
	if ! tar -tzf "$pkg" >/dev/null 2>&1; then
		die 1 "安装包不是合法的 tar.gz：$pkg"
	fi
	if tar -tzf "$pkg" 2>/dev/null | grep -qE '^(/|\.\./)'; then
		die 1 "安装包包含非法路径（绝对路径或 ..）：$pkg"
	fi
	mkdir -p "$dest" 2>/dev/null || die 3 "无法创建解压目录：$dest"
	if ! tar -xzf "$pkg" -C "$dest" 2>/dev/null; then
		die 1 "解压失败：$pkg"
	fi
	top=$(find "$dest" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | head -1)
	[ -n "$top" ] || top="$dest"
	if [ ! -f "$top/bin/agent" ]; then
		die 1 "安装包里没有 bin/agent（不是 Go 插件端包）：$pkg"
	fi
	printf '%s' "$top"
}

# ------------------------------------------------------------------ 配置迁移

append_go_defaults() {
	local yml="$BASE/conf/application.yml"
	local pair key value
	local -a pairs=(
		"jpom.tunnel.max-request-body-bytes|1073741824"
		"jpom.project.log.max-search-lines|20000"
		"jpom.project.file.max-view-bytes|10485760"
		"jpom.build.max-concurrency|1"
		"jpom.build.keep-log-days|7"
		"jpom.build.keep-jobs|8"
		"jpom.build.keep-completed-seconds|600"
		"jpom.system.remote-version-url|"
	)
	# jpom.system.max-memory-bytes 由 migrate_max_memory 按旧 -Xmx 换算写入，这里不填默认 0
	APPENDED_COUNT=0
	for pair in "${pairs[@]}"; do
		key="${pair%%|*}"
		value="${pair#*|}"
		if [ "$(yaml_exists "$yml" "$key")" = "1" ]; then
			say "  已存在，保持原值：$key"
			continue
		fi
		if [ "$DRY_RUN" = "1" ]; then
			say "  [dry-run] 将追加：$key: ${value:-<空>}"
			APPENDED_COUNT=$((APPENDED_COUNT + 1))
			continue
		fi
		if yaml_ensure_key "$yml" "$key" "$value"; then
			say "  追加缺失键：$key: ${value:-<空>}"
			APPENDED_COUNT=$((APPENDED_COUNT + 1))
		else
			warn "追加配置键失败：$key"
		fi
	done
	return 0
}

append_switch_note() {
	local yml="$BASE/conf/application.yml"
	local marker="# >>> jpom switch-agent (go defaults) >>>"
	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将在配置末尾追加切换说明注释段（含 ${marker}）"
		return 0
	fi
	if grep -qF "$marker" "$yml" 2>/dev/null; then
		say "切换说明注释段已存在，跳过（幂等）"
		return 0
	fi
	{
		printf '\n%s\n' "$marker"
		printf '# 由 switch-agent.sh %s 于 %s 从 %s 切换到 %s 时追加。\n' "$SCRIPT_VERSION" "$(date -Is)" "${FROM_ENGINE:-unknown}" "$TARGET_ENGINE"
		printf '# 上面只在原配置缺失时补了默认值，既有键值一律未改动；\n'
		printf '# 回切 Java 时这些键仍在，Java 端会忽略不认识的配置项。\n'
		printf '# <<< jpom switch-agent (go defaults) <<<\n'
	} >>"$yml" || die 3 "追加切换说明失败：$yml"
	say "已追加切换说明注释段"
	return 0
}

extract_xmx() { # file...
	# 只看非注释行：安装包里的 Agent.sh 注释中就有 "-Xmx1024m" 示例，
	# 拿它当生效值会把 Go 端内存上限换算错一个量级。
	local src v
	for src in "$@"; do
		[ -r "$src" ] || continue
		v=$(grep -vE '^[[:space:]]*#' "$src" 2>/dev/null |
			grep -oE 'USR_JVM_SIZE=[^"]*-Xmx[0-9]+[kKmMgG]?' 2>/dev/null |
			head -1 | grep -oE -- '-Xmx[0-9]+[kKmMgG]?' | sed 's/^-Xmx//')
		if [ -z "$v" ]; then
			v=$(grep -vE '^[[:space:]]*#' "$src" 2>/dev/null |
				grep -oE -- '-Xmx[0-9]+[kKmMgG]?' | head -1 | sed 's/^-Xmx//')
		fi
		if [ -n "$v" ]; then
			printf '%s' "$v"
			return 0
		fi
	done
	return 1
}

xmx_to_bytes() { # 600m -> 629145600
	local raw="$1" num unit
	num="${raw%[kKmMgG]}"
	unit="${raw#"$num"}"
	case "$num" in
	''|*[!0-9]*) return 1 ;;
	esac
	case "$unit" in
	'') printf '%s' "$num" ;;
	k|K) printf '%s' "$((num * 1024))" ;;
	m|M) printf '%s' "$((num * 1024 * 1024))" ;;
	g|G) printf '%s' "$((num * 1024 * 1024 * 1024))" ;;
	*) return 1 ;;
	esac
}

migrate_max_memory() {
	local yml="$BASE/conf/application.yml"
	local key="jpom.system.max-memory-bytes"
	if [ "$(yaml_exists "$yml" "$key")" = "1" ]; then
		say "  $key 已存在（$(yaml_get "$yml" "$key")），保持原值"
		return 0
	fi
	local up="" raw="" bytes="" f
	local -a files=()
	up=$(unit_lookup 2>/dev/null || true)
	[ -n "$up" ] && files+=("$up")
	files+=("$BASE/bin/Agent.sh")
	for f in "${files[@]}"; do
		[ -n "$f" ] || continue
		raw=$(extract_xmx "$f" 2>/dev/null || true)
		[ -n "$raw" ] && break
	done
	if [ -z "$raw" ]; then
		say "  旧 unit/Agent.sh 里没有 -Xmx，跳过 $key（Go 端用默认值）"
		return 0
	fi
	bytes=$(xmx_to_bytes "$raw" 2>/dev/null || true)
	if [ -z "$bytes" ]; then
		say "  无法解析 -Xmx$raw，跳过 $key"
		return 0
	fi
	if [ "$DRY_RUN" = "1" ]; then
		say "  [dry-run] 将按 -Xmx$raw 写入 $key: $bytes"
		return 0
	fi
	if yaml_ensure_key "$yml" "$key" "$bytes"; then
		say "  按旧 -Xmx$raw 换算写入 $key: $bytes"
	else
		warn "写入 $key 失败"
	fi
	return 0
}

find_aes_key() {
	if [ -n "${JPOM_ENCRYPT_AES_KEY:-}" ]; then
		printf '%s' "$JPOM_ENCRYPT_AES_KEY"
		return 0
	fi
	local src v ef up=""
	local -a sources=()
	up=$(unit_lookup 2>/dev/null || true)
	[ -n "$up" ] && sources+=("$up")
	[ -f "$BASE/bin/Agent.sh" ] && sources+=("$BASE/bin/Agent.sh")
	for src in "${sources[@]}"; do
		[ -r "$src" ] || continue
		v=$(grep -oE 'JPOM_ENCRYPT_AES_KEY=[^ "'"'"']+' "$src" 2>/dev/null | head -1 | sed 's/^JPOM_ENCRYPT_AES_KEY=//')
		if [ -n "$v" ]; then
			printf '%s' "$v"
			return 0
		fi
	done
	if [ -n "$up" ] && [ -r "$up" ]; then
		while IFS= read -r ef; do
			[ -n "$ef" ] || continue
			[ -r "$ef" ] || continue
			v=$(grep -E '^[[:space:]]*(export[[:space:]]+)?JPOM_ENCRYPT_AES_KEY=' "$ef" 2>/dev/null | head -1 | sed 's/^[^=]*=//' | tr -d '"'"'"' ')
			if [ -n "$v" ]; then
				printf '%s' "$v"
				return 0
			fi
		done < <(grep -E '^EnvironmentFile=' "$up" 2>/dev/null | sed 's/^EnvironmentFile=-\{0,1\}//' | tr -d '"'"'"' ')
	fi
	return 1
}

# ------------------------------------------------------------------ 单元与启停

unit_path_for_write() {
	if [ -n "$UNIT_FILE_ARG" ]; then
		printf '%s' "$UNIT_FILE_ARG"
		return 0
	fi
	if [ -n "$USED_UNIT_PATH" ]; then
		printf '%s' "$USED_UNIT_PATH"
		return 0
	fi
	printf '/etc/systemd/system/%s' "$UNIT"
}

require_unit_writable() { # unit_path
	local up="$1" dir
	dir=$(dirname "$up")
	if [ -n "$UNIT_FILE_ARG" ] && [ ! -f "$up" ]; then
		die 3 "--unit-file 指定的单元文件不存在：$up"
	fi
	if [ ! -w "$up" ] || [ ! -w "$dir" ]; then
		local hint=""
		[ "$(id -u)" != "0" ] && hint="当前用户非 root；"
		die 3 "${hint}无法写入单元文件 $up（目录 $dir 不可写）。请用 sudo 重新执行：sudo bash $0 --base \"$BASE\" --to $TARGET_ENGINE"
	fi
	return 0
}

inject_unit_env() { # unit key value
	local up="$1" key="$2" value="$3" tmp
	tmp="${up}.swtmp.$$"
	if ! SW_KEY="$key" SW_VAL="$value" awk '
		{ lines[NR] = $0 }
		END {
			k = ENVIRON["SW_KEY"]
			v = ENVIRON["SW_VAL"]
			target = "Environment=\"" k "=" v "\""
			replace_at = 0
			last_env = 0
			svc = 0
			for (i = 1; i <= NR; i++) {
				if (lines[i] ~ ("^Environment=\"?" k "=")) replace_at = i
				if (lines[i] ~ /^Environment=/) last_env = i
				if (lines[i] == "[Service]") svc = i
			}
			if (replace_at > 0) {
				for (i = 1; i <= NR; i++) {
					if (i == replace_at) print target
					else print lines[i]
				}
				exit 0
			}
			if (last_env > 0) {
				for (i = 1; i <= NR; i++) {
					print lines[i]
					if (i == last_env) print target
				}
				exit 0
			}
			if (svc > 0) {
				for (i = 1; i <= NR; i++) {
					print lines[i]
					if (i == svc) print target
				}
				exit 0
			}
			for (i = 1; i <= NR; i++) print lines[i]
			print target
		}' "$up" >"$tmp"; then
		rm -f "$tmp"
		return 1
	fi
	if ! cat "$tmp" >"$up"; then
		rm -f "$tmp"
		return 1
	fi
	rm -f "$tmp"
	return 0
}

java_home_of() {
	local bin="$1" real root
	[ -n "$bin" ] || return 1
	[ -x "$bin" ] || return 1
	real=$(readlink -f "$bin" 2>/dev/null || true)
	[ -n "$real" ] || return 1
	root=$(dirname "$(dirname "$real")")
	[ -x "$root/bin/java" ] || return 1
	printf '%s' "$root"
}

# rewrite_unit_engine <unit> <go|java>：包内没有 install-service.sh 时的兜底改写
rewrite_unit_engine() {
	local up="$1" target="$2" tmp from to jh
	tmp="${up}.swtmp.$$"
	if [ "$target" = "go" ]; then
		from='Agent\.sh'
		to='AgentGo.sh'
	else
		from='AgentGo\.sh'
		to='Agent.sh'
	fi
	if ! sed -E "s#(bin/)${from}#\1${to}#g; s#Description=Jpom agent \(.*#Description=Jpom agent (${target})#" "$up" >"$tmp"; then
		rm -f "$tmp"
		return 1
	fi
	if ! cat "$tmp" >"$up"; then
		rm -f "$tmp"
		return 1
	fi
	rm -f "$tmp"
	if [ "$target" = "java" ]; then
		jh=$(java_home_of "$(command -v java 2>/dev/null || echo /usr/bin/java)" 2>/dev/null || true)
		if [ -n "$jh" ]; then
			inject_unit_env "$up" JAVA_HOME "$jh" || true
			inject_unit_env "$up" PATH "$jh/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" || true
		else
			warn "找不到 JDK 根目录，单元未注入 JAVA_HOME，回切后 Agent.sh 可能起不来"
		fi
	fi
	return 0
}

# engine_pids：找出本 base 的插件端进程
# 只认两种强特征，避免误杀（曾经用 "含 $BASE 且含 java" 的粗匹配，会把正在跑 --to java 的
# 本脚本自己也算进去，强制停止时把自己 SIGTERM 掉）：
#   Java: -Dspring.config.location=<base>/conf/application.yml
#   Go:   <base>/bin/agent -base <base>
engine_pids() {
	local pid="" pids=""
	if [ -s "$BASE/bin/agent.pid" ]; then
		pid=$(tr -dc '0-9' <"$BASE/bin/agent.pid" 2>/dev/null)
		if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
			printf '%s\n' "$pid"
		fi
	fi
	if have pgrep; then
		pgrep -f -- "-Dspring.config.location=$BASE/conf/" 2>/dev/null || true
		pgrep -f -- "^$BASE/bin/agent( |$)" 2>/dev/null || true
	else
		pids=$(ps -eo pid=,args= 2>/dev/null | grep -F -- "-Dspring.config.location=$BASE/conf/" |
			grep -v '[g]rep ' | awk '{print $1}')
		[ -n "$pids" ] && printf '%s\n' "$pids"
		pids=$(ps -eo pid=,args= 2>/dev/null | grep -E -- "(^| )$BASE/bin/agent( |$)" |
			grep -v '[g]rep ' | awk '{print $1}')
		[ -n "$pids" ] && printf '%s\n' "$pids"
	fi
	return 0
}

# force_stop_engine <label>：停止超时后的兜底——SIGTERM 等停止宽限秒数，仍不退则 SIGKILL
force_stop_engine() {
	local label="$1" pids="" p="" alive=0 i=0
	STOP_TIMED_OUT=1
	local filtered="" p=""
	for p in $(engine_pids 2>/dev/null | sort -u); do
		# 兜底：绝不把本脚本自己或调用者算进去
		[ "$p" = "$$" ] && continue
		[ "$p" = "$PPID" ] && continue
		filtered="${filtered} $p"
	done
	pids="${filtered# }"
	warn "停止超时，已强制结束：$label（pid: ${pids:-未找到}）"
	[ -n "$pids" ] || return 0
	for p in $pids; do
		kill -TERM "$p" 2>/dev/null || true
	done
	while [ "$i" -lt "$STOP_GRACE" ]; do
		alive=0
		for p in $pids; do
			kill -0 "$p" 2>/dev/null && alive=1
		done
		[ "$alive" = "0" ] && return 0
		i=$((i + 1))
		sleep 1
	done
	for p in $pids; do
		kill -KILL "$p" 2>/dev/null || true
	done
	warn "SIGTERM ${STOP_GRACE}s 后仍未退出，已 SIGKILL：${pids}"
	return 0
}

# run_bounded <label> <cmd...>：有界运行停止命令，超时返回 1（由调用方做强制结束）
run_bounded() {
	local label="$1" log="" pid="" i=0
	shift
	log="$BASE/logs/switch-stop-$TS.log"
	mkdir -p "$(dirname "$log")" 2>/dev/null || true
	: >>"$log" 2>/dev/null || log="/dev/null"
	"$@" </dev/null >>"$log" 2>&1 &
	pid=$!
	while [ "$i" -lt "$STOP_TIMEOUT" ]; do
		if ! kill -0 "$pid" 2>/dev/null; then
			wait "$pid" 2>/dev/null || true
			return 0
		fi
		i=$((i + 1))
		sleep 1
	done
	# 停止脚本本身也卡住时先收掉它，避免留下悬挂的等待循环
	kill -TERM "$pid" 2>/dev/null || true
	force_stop_engine "$label"
	return 1
}

svc_stop() { # engine
	local engine="$1" script="" rc=0
	# dry-run 必须排在 systemd 分支之前：否则 --dry-run 也会真的 systemctl stop
	if [ "$DRY_RUN" = "1" ]; then
		if [ "$USED_SYSTEMD" = "1" ]; then
			say "[dry-run] 将执行：systemctl stop $UNIT（最长等 ${STOP_TIMEOUT}s，超时强制结束）"
		else
			say "[dry-run] 将执行：bash $BASE/bin/$([ "$engine" = "go" ] && echo AgentGo.sh || echo Agent.sh) stop（最长等 ${STOP_TIMEOUT}s，超时强制结束）"
		fi
		return 0
	fi
	if [ "$USED_SYSTEMD" = "1" ]; then
		say "停止服务：systemctl stop $UNIT（最长等 ${STOP_TIMEOUT}s）"
		rc=0
		run_bounded "$UNIT" systemctl stop "$UNIT" || rc=$?
		if [ "$rc" = "0" ]; then
			return 0
		fi
		# 有 systemd 时优先让它按单元收掉残留进程
		systemctl kill -s SIGTERM "$UNIT" >/dev/null 2>&1 || true
		return 0
	fi
	if [ "$engine" = "go" ]; then
		script="$BASE/bin/AgentGo.sh"
	else
		script="$BASE/bin/Agent.sh"
	fi
	[ -f "$script" ] || return 0
	say "停止：bash \"$script\" stop（最长等 ${STOP_TIMEOUT}s）"
	run_bounded "$script" bash "$script" stop || true
	return 0
}

# svc_install_unit <engine>：把目标单元改写成 engine 对应的启动入口
# 写单元之前必须同时满足：① 目标文件名 == --unit（没走错单元）② 归属判定通过（D1/D5）
# 写完必须校验：目标单元 ExecStart 指向 <base>/bin/AgentGo.sh、且**没有别的单元被顺手改掉**。
# 官方 install-service.sh 只认 --instance（jpom-agent.service / jpom-agent-<N>.service），
# 不传 --instance 时它一律写默认单元——非默认单元名会因此改到现役默认单元上（D6）。
svc_install_unit() { # engine
	local engine="$1" up="" installer="$BASE/bin/install-service.sh" pending=0
	local inst="" installer_unit="" snap="$TMPD/units-before.txt" changed="" script="Agent.sh"
	[ "$engine" = "go" ] && script="AgentGo.sh"
	up=$(unit_path_for_write)
	UNIT_VERIFY_REASON=""

	# ① 目标单元名必须就是 --unit；② 归属判定必须通过
	if [ "$(basename "$up")" != "$UNIT" ]; then
		UNIT_VERIFY_REASON="目标单元文件名 $(basename "$up") 与 --unit $UNIT 不一致"
		warn "拒绝写单元：$UNIT_VERIFY_REASON"
		return 1
	fi
	if ! unit_ownership "$up" >/dev/null 2>&1; then
		UNIT_VERIFY_REASON="目标单元不属于本 base：$UNIT_OWNER_REASON"
		warn "拒绝写单元：$UNIT_VERIFY_REASON"
		return 1
	fi

	# 派生安装器的 --instance：jpom-agent.service -> 1，jpom-agent-<N>.service -> N
	if [ -n "$INSTANCE_ARG" ]; then
		inst="$INSTANCE_ARG"
	else
		inst=$(unit_instance_of_name "$UNIT")
	fi

	# dry-run 时安装包还没解压，"包内是否带 install-service.sh" 直接看包内容
	if [ ! -f "$installer" ] && [ "$DRY_RUN" = "1" ] && [ -n "${PKG_PATH:-}" ] && [ -f "$PKG_PATH" ]; then
		if tar -tzf "$PKG_PATH" 2>/dev/null | grep -qE '(^|/)bin/install-service\.sh$'; then
			pending=1
		fi
	fi

	# 单元名不是安装器认识的那两种时，安装器只会写默认单元，必须走兜底改写
	if [ -f "$installer" ] || [ "$pending" = "1" ]; then
		if [ -z "$inst" ]; then
			warn "单元名 $UNIT 不是 jpom-agent.service / jpom-agent-<N>.service：包内安装器只能写这两种名字，改用兜底改写（不会碰默认单元 jpom-agent.service）"
			installer=""
		else
			installer_unit=$(installer_unit_for_instance "$inst")
			if [ "$installer_unit" != "$UNIT" ]; then
				warn "install-service.sh --instance $inst 会写 $installer_unit，与 --unit $UNIT 不一致，改用兜底改写"
				installer=""
			fi
		fi
	fi

	if [ -f "$installer" ] || [ "$pending" = "1" ]; then
		local -a extra=()
		[ -n "$RUN_USER" ] && extra+=(--user "$RUN_USER")
		[ -n "$RUN_GROUP" ] && extra+=(--group "$RUN_GROUP")
		if [ -n "$UNIT_FILE_ARG" ] && grep -q -- '--unit-file' "$BASE/bin/install-service.sh" 2>/dev/null; then
			extra+=(--unit-file "$UNIT_FILE_ARG")
		fi
		say "使用包内单元安装器：bash $installer --base \"$BASE\" --engine $engine --instance $inst --force（目标单元 $UNIT）"
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 之后校验 $UNIT 的 ExecStart 指向 $BASE/bin/$script，再注入 Environment= 并 chmod 600，最后 systemctl daemon-reload && systemctl start $UNIT"
			return 0
		fi
		units_snapshot "$snap" "$(dirname "$up")" /etc/systemd/system
		if ! bash "$installer" --base "$BASE" --engine "$engine" --instance "$inst" --force ${extra[@]+"${extra[@]}"}; then
			warn "install-service.sh 执行失败，还原其它单元后回滚"
			units_snapshot_restore "$snap" "$up"
			return 1
		fi
		systemctl daemon-reload >/dev/null 2>&1 || warn "systemctl daemon-reload 失败"
		changed=$(units_snapshot_diff "$snap" "$up")
		if [ -n "$changed" ]; then
			warn "安装器改动了不该动的单元（已还原）：$changed"
			units_snapshot_restore "$snap" "$up"
			UNIT_VERIFY_REASON="安装器改写了其它单元：$changed"
			return 1
		fi
		if ! verify_unit_write "$engine" "$up"; then
			warn "单元写后校验失败：$UNIT_VERIFY_REASON"
			units_snapshot_restore "$snap" "$up"
			return 1
		fi
		say "单元写后校验通过：$UNIT 的 ExecStart 指向 $BASE/bin/$script（--instance $inst）"
		return 0
	fi

	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将按兜底方式改写单元 $up 的 ExecStart/ExecStop 指向 $engine，并校验 $UNIT 的 ExecStart 指向 $BASE/bin/$script"
		return 0
	fi
	units_snapshot "$snap" "$(dirname "$up")"
	if ! rewrite_unit_engine "$up" "$engine"; then
		return 1
	fi
	systemctl daemon-reload >/dev/null 2>&1 || warn "systemctl daemon-reload 失败"
	changed=$(units_snapshot_diff "$snap" "$up")
	if [ -n "$changed" ]; then
		warn "改写单元时动到了别的单元（已还原）：$changed"
		units_snapshot_restore "$snap" "$up"
		UNIT_VERIFY_REASON="改写了其它单元：$changed"
		return 1
	fi
	if ! verify_unit_write "$engine" "$up"; then
		warn "单元写后校验失败：$UNIT_VERIFY_REASON"
		return 1
	fi
	say "单元写后校验通过：$UNIT 的 ExecStart 指向 $BASE/bin/$script（兜底改写）"
	return 0
}

# start_detached <log> <cmd...>：后台启动，绝不等待前台输出
# Agent.sh 的 start 末尾会 tail -fn 0 常驻（跟随控制台日志），前台调用会让本脚本
# 永久阻塞——回切/回滚路径同样会卡死，因此一律后台 + 重定向。
start_detached() { # log cmd...
	local log="$1"
	shift
	: >>"$log" 2>/dev/null || true
	if have setsid; then
		setsid "$@" </dev/null >>"$log" 2>&1 &
	else
		nohup "$@" </dev/null >>"$log" 2>&1 &
	fi
	return 0
}

svc_start() { # engine
	local engine="$1" script="" log="" i=0
	if [ "$USED_SYSTEMD" = "1" ]; then
		say "启动服务：systemctl start $UNIT"
		if [ "$DRY_RUN" = "1" ]; then
			return 0
		fi
		systemctl start "$UNIT" >/dev/null 2>&1 || return 1
		return 0
	fi
	if [ "$engine" = "go" ]; then
		script="$BASE/bin/AgentGo.sh"
	else
		script="$BASE/bin/Agent.sh"
	fi
	say "启动（后台执行，前台输出进日志，不等它退出）：bash \"$script\" start"
	if [ "$DRY_RUN" = "1" ]; then
		return 0
	fi
	[ -f "$script" ] || return 1
	log="$BASE/logs/switch-start-$TS.log"
	if [ "$engine" = "go" ] && [ -n "$AES_KEY_VALUE" ]; then
		start_detached "$log" env JPOM_ENCRYPT_AES_KEY="$AES_KEY_VALUE" bash "$script" start
	else
		start_detached "$log" bash "$script" start
	fi
	# 给启动脚本一点落地时间（不把它当成功判据，就绪与否由健康检查决定）
	while [ "$i" -lt 15 ]; do
		[ -s "$BASE/bin/agent.pid" ] && break
		i=$((i + 1))
		sleep 0.2
	done
	say "启动命令已下发（前台输出：$log），就绪判定交给健康检查"
	return 0
}

# ------------------------------------------------------------------ 健康检查

# resolve_agent_auth：算出 /info 鉴权串写入 AUTH_VALUE / AUTH_SOURCE
# 注意：不能用 $(...) 调用，否则 AUTH_SOURCE 会落在子 shell 里丢掉（日志就看不到鉴权来源了）。
resolve_agent_auth() {
	local name pwd auth
	name=$(yaml_get "$BASE/conf/application.yml" "jpom.authorize.agent-name" 2>/dev/null || true)
	[ -n "$name" ] || name="jpomAgent"
	auth=$(yaml_get "$BASE/conf/application.yml" "jpom.authorize.authorize" 2>/dev/null || true)
	if [ -n "$auth" ]; then
		AUTH_SOURCE="application.yml jpom.authorize.authorize（固定鉴权串）"
		AUTH_VALUE="$auth"
		return 0
	fi
	pwd=$(yaml_get "$BASE/conf/application.yml" "jpom.authorize.agent-pwd" 2>/dev/null || true)
	local from_data=0
	if [ -z "$pwd" ] && [ -r "$DATA_DIR/agent_authorize.json" ]; then
		pwd=$(sed -n 's/.*"agentPwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$DATA_DIR/agent_authorize.json" 2>/dev/null | head -1)
		if [ -z "$pwd" ]; then
			pwd=$(sed -n 's/.*"agent-pwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$DATA_DIR/agent_authorize.json" 2>/dev/null | head -1)
		fi
		[ -n "$pwd" ] && from_data=1
	fi
	[ -n "$pwd" ] || return 1
	# Java/Go 两端都是 sha1(agentName + "@" + agentPwd)（AgentAuthorize#getAuthorize 与
	# go-agent app.initAuthorize 一致）；少一个 @ 会稳定拿到 code=900。
	if [ "$from_data" = "1" ]; then
		AUTH_SOURCE="data/agent_authorize.json（sha1(agentName@agentPwd)）"
	else
		AUTH_SOURCE="application.yml jpom.authorize.agent-name + agent-pwd（sha1(name@pwd)）"
	fi
	AUTH_VALUE=$(printf '%s' "${name}@${pwd}" | sha1sum | awk '{print $1}')
	return 0
}

http_info() { # url auth
	local url="$1" auth="${2:-}"
	if have curl; then
		if [ -n "$auth" ]; then
			curl -sS -m 5 -X POST -H "Jpom-Agent-Authorize: ${auth}" "$url" 2>/dev/null
		else
			curl -sS -m 5 -X POST "$url" 2>/dev/null
		fi
		return $?
	fi
	if have wget; then
		if [ -n "$auth" ]; then
			wget -q -O - --timeout=5 --header="Jpom-Agent-Authorize: ${auth}" --post-data='' "$url" 2>/dev/null
		else
			wget -q -O - --timeout=5 --post-data='' "$url" 2>/dev/null
		fi
		return $?
	fi
	return 127
}

manifest_body() { # json -> manifest 子串
	printf '%s' "$1" | tr -d '\r\n' | sed -n 's/.*"manifest"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p'
}

json_str_field() { # text key
	printf '%s' "$1" | sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -1
}

envelope_code() {
	printf '%s' "$1" | tr -d '\r\n' | sed -n 's/.*"code"[[:space:]]*:[[:space:]]*\(-\{0,1\}[0-9][0-9]*\).*/\1/p' | head -1
}

port_open() {
	local port="$1"
	(exec 3<>"/dev/tcp/127.0.0.1/$port") >/dev/null 2>&1 || return 1
	exec 3<&- 3>&-
	return 0
}

# health_check <expect-engine> [expect-version]
health_check() {
	local expect="$1" expect_ver="${2:-}"
	HEALTH_PORT=$(yml_port)
	local url="http://127.0.0.1:${HEALTH_PORT}/info"
	local auth="" body="" manifest="" engine="" version="" code="" engine_ok=0
	local now deadline timeout="$HEALTH_TIMEOUT"
	say "健康检查：$url（期望引擎 $expect${expect_ver:+，版本 $expect_ver}，最长 ${timeout}s）"

	AUTH_VALUE=""
	AUTH_SOURCE=""
	resolve_agent_auth 2>/dev/null || true
	auth="$AUTH_VALUE"
	if [ -n "$auth" ]; then
		say "鉴权来源：$AUTH_SOURCE"
	fi
	if [ -z "$auth" ]; then
		HEALTH_MODE="process"
		warn "没有插件端授权信息（jpom.authorize.agent-pwd / data/agent_authorize.json），/info 无法鉴权，降级为进程级校验"
		now=$(date +%s)
		deadline=$((now + timeout))
		while :; do
			engine=$(proc_engine 2>/dev/null || true)
			if [ "$engine" = "$expect" ] && port_open "$HEALTH_PORT"; then
				HEALTH_ENGINE="$engine"
				HEALTH_VERSION=""
				say "进程级校验通过：引擎 $engine，端口 $HEALTH_PORT 已监听（无法核对 manifest 版本）"
				return 0
			fi
			now=$(date +%s)
			[ "$now" -lt "$deadline" ] || break
			sleep 1
		done
		warn "进程级校验失败：期望引擎 $expect 且端口 $HEALTH_PORT 监听"
		return 1
	fi

	HEALTH_MODE="http"
	now=$(date +%s)
	deadline=$((now + timeout))
	# 起新引擎的瞬间可能还没读完配置就回 900，给 5 秒重试窗口；超过窗口仍是 900 才判失败
	local auth_deadline=$((now + 5)) code_seen=""
	while :; do
		body=$(http_info "$url" "$auth" 2>/dev/null || true)
		manifest=$(manifest_body "$body" 2>/dev/null || true)
		if [ -n "$manifest" ]; then
			engine=$(json_str_field "$manifest" engine)
			version=$(json_str_field "$manifest" version)
			HEALTH_ENGINE="$engine"
			HEALTH_VERSION="$version"
			engine_ok=0
			if [ "$expect" = "java" ]; then
				# Java 插件端 manifest 没有 engine 字段，缺省即 Java
				if [ -z "$engine" ] || [ "$engine" = "java" ]; then
					engine_ok=1
				fi
			elif [ "$engine" = "go" ]; then
				engine_ok=1
			fi
			if [ "$engine_ok" != "1" ]; then
				warn "引擎不一致：期望 $expect，实际 ${engine:-<空>}"
				return 1
			fi
			if [ -n "$expect_ver" ] && [ "$version" != "$expect_ver" ]; then
				warn "版本不一致：期望 $expect_ver，实际 ${version:-unknown}"
				return 1
			fi
			say "健康检查通过：engine=${engine:-java} version=${version:-unknown}"
			return 0
		fi
		code=$(envelope_code "$body" 2>/dev/null || true)
		code_seen="$code"
		if [ "$code" = "900" ]; then
			# 刚拉起的引擎可能还没读完配置就回 900，给 10 秒重试窗口；
			# 超过窗口仍是 900 才判定鉴权失败（摘要算错/密码不一致）。
			now=$(date +%s)
			if [ "$now" -lt "$auth_deadline" ]; then
				sleep 1
				continue
			fi
			warn "/info 鉴权失败（code=900）：鉴权串与插件端不一致（应为 sha1(agent-name@agent-pwd)）"
			return 1
		fi
		now=$(date +%s)
		if [ "$now" -ge "$deadline" ]; then
			warn "健康检查超时（${timeout}s）：$url 无有效响应"
			return 1
		fi
		sleep 1
	done
}

# ------------------------------------------------------------------ 回滚

rollback_to() { # engine reason
	local target="$1" reason="$2" up="" bak="" saved="$HEALTH_TIMEOUT"
	ROLLBACK_DONE=1
	warn "开始回滚到 $target：$reason"
	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将停止新引擎、恢复备份并重新拉起 $target"
		return 0
	fi
	svc_stop "$TARGET_ENGINE" >/dev/null 2>&1 || true
	if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR" ]; then
		restore_bin_conf
		up=$(unit_path_for_write)
		bak="$BACKUP_DIR/$UNIT"
		if [ -f "$bak" ] && [ -w "$up" ]; then
			cp -a "$bak" "$up" 2>/dev/null || warn "恢复单元文件失败：$bak -> $up"
			chmod 600 "$up" 2>/dev/null || true
			systemctl daemon-reload >/dev/null 2>&1 || true
		fi
	fi
	if [ "$MARKER_PREEXIST" = "1" ]; then
		write_marker "$target"
	else
		rm -f "$MARKER_FILE" 2>/dev/null || true
	fi
	svc_start "$target" >/dev/null 2>&1 || warn "回滚后启动 $target 失败，请人工执行启动"
	HEALTH_TIMEOUT="$HEALTH_TIMEOUT_ROLLBACK"
	if health_check "$target" 2>/dev/null; then
		warn "回滚完成：$target 已通过健康检查"
	else
		warn "回滚已执行，但 $target 健康检查未通过，请查看 $BASE/logs/stdout.log"
	fi
	HEALTH_TIMEOUT="$saved"
	return 0
}

# ------------------------------------------------------------------ 预检

precheck() {
	local env_reason="" os arch avail_kb=0 need_kb=0 pkg_kb=0 up=""

	[ -d "$BASE" ] || die 3 "插件端目录不存在：$BASE"
	BASE=$(abs_path "$BASE") || die 3 "无法解析插件端目录：$BASE"
	[ -n "$DATA_DIR" ] || DATA_DIR="$BASE/data"
	MARKER_FILE="$BASE/bin/engine.state"

	if [ ! -d "$BASE/bin" ] || [ ! -d "$BASE/conf" ]; then
		die 3 "看起来不是插件端目录（缺少 bin/ 或 conf/）：$BASE"
	fi

	# 运行环境：Windows / 容器 / 只读挂载
	read -r os arch <<-EOF
		$(detect_platform)
	EOF
	case "$(uname -s 2>/dev/null || echo unknown)" in
	MINGW*|MSYS*|CYGWIN*|Windows_NT) env_reason="Windows 环境不支持本脚本（请在 Linux 上执行）" ;;
	esac
	if [ -z "$env_reason" ] && [ -f "/.dockerenv" ]; then
		env_reason="检测到容器环境（/.dockerenv）：容器内插件端通常由编排系统托管，不支持就地切换引擎"
	fi
	if [ -z "$env_reason" ] && [ -r "/proc/1/cgroup" ] && grep -qE '(docker|kubepods|lxc|containerd)' /proc/1/cgroup 2>/dev/null; then
		env_reason="检测到容器环境（/proc/1/cgroup）：不支持就地切换引擎"
	fi
	if [ -z "$env_reason" ] && have findmnt; then
		# findmnt --target 会打印整条挂载链，取最后一行才是该目录真正生效的挂载
		local opts=""
		opts=$(findmnt -no OPTIONS --target "$BASE" 2>/dev/null | tail -1)
		case ",${opts:-none}," in
		*,ro,*) env_reason="插件端目录位于只读挂载（findmnt 显示 ro）：$BASE" ;;
		esac
	fi

	# 当前引擎
	FROM_ENGINE=$(engine_of_base)
	if [ "$FROM_ENGINE" = "none" ]; then
		die 3 "无法判定当前引擎（既没有 bin/Agent.sh 也没有 bin/agent）：$BASE"
	fi
	say "当前引擎：$FROM_ENGINE"
	# 多实例/副本风险：Agent.sh 用固定 PID_TAG 全局匹配进程，副本的 stop 会命中现役插件端
	if [ -r "$BASE/bin/Agent.sh" ]; then
		local tag="JPOM_AGENT_APPLICATION" running=0
		if grep -q "PID_TAG=\"$tag\"" "$BASE/bin/Agent.sh" 2>/dev/null; then
			running=$(ps -eo args= 2>/dev/null | grep -c -- "$tag" || true)
			if [ "${running:-0}" -gt 1 ]; then
				warn "检测到 $running 个带 $tag 标记的 Java 插件端进程：Agent.sh stop 按这个标记批量命中，副本/多实例会误杀现役插件端"
				warn "  多实例或复制出来的演练目录，请把副本里 bin/Agent.sh 的 PID_TAG 改成独立值，或用独立用户/独立机器"
			fi
		fi
	fi
	if [ "$FROM_ENGINE" = "$TARGET_ENGINE" ]; then
		finish 0 "noop" "已是 $TARGET_ENGINE 引擎，无需切换"
	fi
	if [ "$TARGET_ENGINE" = "java" ] && [ ! -f "$BASE/bin/Agent.sh" ]; then
		die 3 "缺少 $BASE/bin/Agent.sh，无法回切 Java"
	fi

	# 可写性
	if [ "$DRY_RUN" = "0" ]; then
		local probe="$BASE/.switch-agent-probe.$$"
		if ! (umask 077 && : >"$probe") 2>/dev/null; then
			die 3 "插件端目录不可写：$BASE（换用户或调整权限后再试）"
		fi
		rm -f "$probe" 2>/dev/null || true
	else
		[ -w "$BASE" ] || warn "插件端目录当前不可写：$BASE（真实执行会被拒绝）"
	fi

	# 磁盘余量 >= 安装包大小 x 2
	if [ -n "$PKG_PATH" ] && [ -f "$PKG_PATH" ]; then
		pkg_kb=$((($(wc -c <"$PKG_PATH" | tr -d ' ') + 1023) / 1024))
	else
		pkg_kb=65536
	fi
	need_kb=$((pkg_kb * 2))
	avail_kb=$(df -Pk "$BASE" 2>/dev/null | awk 'NR==2 {print $4}')
	case "${avail_kb:-}" in
	''|*[!0-9]*) warn "无法读取磁盘余量，跳过余量检查" ;;
	*)
		if [ "$avail_kb" -lt "$need_kb" ]; then
			die 3 "磁盘余量不足：$BASE 可用 $((avail_kb / 1024)) MiB，需要 $((need_kb / 1024)) MiB（安装包大小 x2）"
		fi
		say "磁盘余量：可用 $((avail_kb / 1024)) MiB >= 需要 $((need_kb / 1024)) MiB"
		;;
	esac

	# data/INSTALL.json 可读
	if [ -f "$DATA_DIR/INSTALL.json" ]; then
		[ -r "$DATA_DIR/INSTALL.json" ] || die 3 "data/INSTALL.json 不可读：$DATA_DIR/INSTALL.json"
	elif [ -d "$DATA_DIR" ]; then
		warn "没有 $DATA_DIR/INSTALL.json（老 Java 节点可能未生成），新引擎启动时会自行生成"
	fi

	# systemd 托管：单元必须属于本 base，且可写性也在预检判定（避免装完文件才发现没权限）
	USED_UNIT_OTHER=""
	if systemd_managed; then
		USED_SYSTEMD=1
		say "systemd 托管：单元 $UNIT（$USED_UNIT_PATH）"
		say "  归属判定：$UNIT_OWNER_REASON"
		local up=""
		up=$(unit_path_for_write)
		if [ "$DRY_RUN" = "1" ]; then
			[ -w "$up" ] || warn "[dry-run] 单元文件当前不可写：$up（真实执行会要求 sudo）"
		else
			require_unit_writable "$up"
		fi
	else
		USED_SYSTEMD=0
		if [ -n "$USED_UNIT_OTHER" ]; then
			warn "发现同名单元 $UNIT（$USED_UNIT_OTHER）但不属于本次 --base：$UNIT_OWNER_REASON"
			warn "  按「非托管」处理：不会 systemctl stop/start 它，也不会重写它（避免停掉同机其它插件端）"
			warn "  如果确认这个单元就是本目录的，请把它的 ExecStart 指向 \"$BASE/bin/AgentGo.sh\" 或 \"$BASE/bin/Agent.sh\"；只想临时验证可加 --unit-file 指向正确单元"
		fi
		say "未探测到属于 $BASE 的 systemd 单元 $UNIT，按脚本方式管理（bin/AgentGo.sh / bin/Agent.sh）"
	fi

	if [ -n "$env_reason" ]; then
		if [ "$DRY_RUN" = "1" ]; then
			warn "[dry-run] $env_reason（真实执行会以退出码 4 终止）"
		else
			die 4 "$env_reason"
		fi
	fi
	return 0
}

# ------------------------------------------------------------------ 主流程

main() {
	parse_args "$@"
	TMPD=$(mktemp -d "${TMPDIR:-/tmp}/switch-agent.XXXXXX") || die 3 "无法创建临时目录"
	yaml_helpers_init

	if [ -d "$BASE" ]; then
		BASE=$(abs_path "$BASE" 2>/dev/null || printf '%s' "$BASE")
	fi
	[ -n "$DATA_DIR" ] || DATA_DIR="$BASE/data"
	MARKER_FILE="$BASE/bin/engine.state"
	[ -f "$MARKER_FILE" ] && MARKER_PREEXIST=1
	if [ -n "$LOG_FILE_ARG" ]; then
		LOG_FILE="$LOG_FILE_ARG"
		mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || true
		: >>"$LOG_FILE" 2>/dev/null || LOG_FILE=""
	elif [ "$DRY_RUN" = "0" ] && [ -d "$BASE" ]; then
		LOG_FILE="$BASE/logs/switch-$TS.log"
		mkdir -p "$BASE/logs" 2>/dev/null || true
		: >>"$LOG_FILE" 2>/dev/null || LOG_FILE=""
	fi

	step "预检"
	precheck
	say "switch-agent $SCRIPT_VERSION | $FROM_ENGINE -> $TARGET_ENGINE | base=$BASE | dry-run=$DRY_RUN"
	[ -n "$LOG_FILE" ] && say "日志：$LOG_FILE"
	HEALTH_PORT=$(yml_port)
	say "插件端端口：$HEALTH_PORT（来自 conf/application.yml）"
	# 健康检查要用 jpom.authorize 鉴权：切换前先把授权密码固定下来
	if [ -z "$(yaml_get "$BASE/conf/application.yml" "jpom.authorize.authorize" 2>/dev/null || true)" ] &&
		[ -z "$(yaml_get "$BASE/conf/application.yml" "jpom.authorize.agent-pwd" 2>/dev/null || true)" ] &&
		[ ! -f "$DATA_DIR/agent_authorize.json" ]; then
		warn "还没有可用的授权信息：建议切换前先在 conf/application.yml 固定授权密码——"
		warn "  jpom.authorize.agent-pwd: <固定密码>（鉴权串 = sha1(agent-name@agent-pwd)），或直接写 jpom.authorize.authorize: <鉴权串>"
		warn "  否则新引擎首次启动会自行生成 data/agent_authorize.json（已列入指纹豁免），且 /info 无法鉴权，健康检查只能降级为进程级校验"
	fi

	local extract_dir=""
	if [ "$TARGET_ENGINE" = "go" ]; then
		step "获取安装包"
		acquire_package
		if [ -z "$PKG_VERSION" ]; then
			PKG_VERSION=$(pkg_version_from_name "${PKG_PATH:-}")
		fi
		say "目标版本：${PKG_VERSION:-unknown}"
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 将解压安装包并安装 bin/agent、bin/AgentGo.sh"
		else
			extract_dir=$(extract_package "$PKG_PATH" "$TMPD/pkg")
			say "安装包解压完成：$extract_dir"
		fi
	else
		step "回切 Java（不需要安装包）"
		say "使用已有 $BASE/bin/Agent.sh 回切"
	fi

	step "备份（bin/、conf/、systemd unit）"
	DATA_FP_BEFORE=$(data_fingerprint "$DATA_DIR")
	say "data 指纹（停旧引擎前）：$DATA_FP_BEFORE"
	do_backup

	step "停旧引擎"
	svc_stop "$FROM_ENGINE"
	if [ "$DRY_RUN" = "0" ]; then
		DATA_FP_BEFORE=$(data_fingerprint "$DATA_DIR")
		DATA_DETAIL_BEFORE="$TMPD/data-before.txt"
		data_detail "$DATA_DIR" "$DATA_DETAIL_BEFORE"
		if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR" ]; then
			cp -f "$DATA_DETAIL_BEFORE" "$BACKUP_DIR/data-before.txt" 2>/dev/null || true
		fi
		say "data 指纹（切换前基准）：$DATA_FP_BEFORE"
		say "$(data_exempt_note)"
	fi

	if [ "$TARGET_ENGINE" = "go" ]; then
		step "配置迁移（只增不改，data/ 只读）"
		local yml="$BASE/conf/application.yml" bak="$BASE/conf/application.yml.java-$TS.bak"
		[ -f "$yml" ] || die 3 "缺少配置文件：$yml"
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 将把 $yml 备份为 $bak 后迁移"
			append_go_defaults
		else
			cp -a "$yml" "$bak" || die 3 "备份 $yml 失败"
			printf 'conf/application.yml.java-%s.bak\n' "$TS" >>"$BACKUP_DIR/added-files.txt"
			say "原配置已备份：$bak"
			append_go_defaults
			say "本次追加 $APPENDED_COUNT 个缺失键"
		fi
		migrate_max_memory
		append_switch_note

		step "安装 Go 引擎文件"
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 将写入 bin/agent、bin/AgentGo.sh（保留 bin/Agent.sh 供回切）"
		else
			local added="$BACKUP_DIR/added-files.txt"
			[ -f "$BASE/bin/agent" ] || printf 'bin/agent\n' >>"$added"
			[ -f "$BASE/bin/AgentGo.sh" ] || printf 'bin/AgentGo.sh\n' >>"$added"
			[ -f "$BASE/bin/install-service.sh" ] || printf 'bin/install-service.sh\n' >>"$added"
			local f src
			for f in agent AgentGo.sh install-service.sh; do
				src="$extract_dir/bin/$f"
				[ -f "$src" ] || continue
				cp -f "$src" "$BASE/bin/$f" || die 3 "写入 bin/$f 失败"
				chmod 755 "$BASE/bin/$f" 2>/dev/null || true
			done
			[ -f "$BASE/bin/agent" ] || die 1 "安装包里缺少 bin/agent"
			say "已安装 bin/agent（$(basename "$PKG_PATH")）"
		fi
	else
		step "移除 Go 引擎文件（已备份）"
		if [ "$DRY_RUN" = "1" ]; then
			say "[dry-run] 将把 bin/agent 移入 $BACKUP_DIR"
		else
			if [ -f "$BASE/bin/agent" ]; then
				mv -f "$BASE/bin/agent" "$BACKUP_DIR/bin-agent.$TS" || die 3 "移走 bin/agent 失败"
				say "bin/agent 已移入 $BACKUP_DIR/bin-agent.$TS"
			fi
		fi
	fi

	step "服务托管"
	AES_KEY_VALUE=""
	if [ "$TARGET_ENGINE" = "go" ]; then
		local aes=""
		if aes=$(find_aes_key 2>/dev/null); then
			AES_KEY_VALUE="$aes"
			say "找到 JPOM_ENCRYPT_AES_KEY（$(mask_secret "$aes")），写入单元 Environment= 并把单元权限收紧到 0600"
		fi
	fi
	if [ "$USED_SYSTEMD" = "1" ]; then
		local up=""
		up=$(unit_path_for_write)
		if ! svc_install_unit "$TARGET_ENGINE"; then
			rollback_to "$FROM_ENGINE" "重写 systemd 单元失败"
			finish 1 "rolled-back" "重写 systemd 单元失败，已回滚到 $FROM_ENGINE"
		fi
		if [ -n "$AES_KEY_VALUE" ] && [ "$DRY_RUN" = "0" ]; then
			if inject_unit_env "$up" JPOM_ENCRYPT_AES_KEY "$AES_KEY_VALUE"; then
				chmod 600 "$up" 2>/dev/null || warn "无法把单元权限收为 0600：$up"
				say "已写入单元 Environment：JPOM_ENCRYPT_AES_KEY=$(mask_secret "$AES_KEY_VALUE")，单元权限 0600"
			else
				warn "写入单元 Environment 失败，加密密钥未迁移"
			fi
		fi
		if [ "$DRY_RUN" = "0" ]; then
			systemctl daemon-reload >/dev/null 2>&1 || warn "systemctl daemon-reload 失败"
		fi
	fi
	if ! svc_start "$TARGET_ENGINE"; then
		rollback_to "$FROM_ENGINE" "启动 $TARGET_ENGINE 引擎失败"
		finish 1 "rolled-back" "启动 $TARGET_ENGINE 引擎失败，已回滚到 $FROM_ENGINE"
	fi

	step "健康检查"
	if [ "$DRY_RUN" = "1" ]; then
		say "[dry-run] 将轮询 http://127.0.0.1:$HEALTH_PORT/info（最长 60s），要求 manifest.engine=$TARGET_ENGINE"
		say "[dry-run] data 指纹规则：$(data_exempt_note)；其余 data/*.json 严格比对（--allow-data-init=${ALLOW_DATA_INIT}）"
		DATA_FP_AFTER=$(data_fingerprint "$DATA_DIR")
		if [ "$DATA_FP_AFTER" = "$DATA_FP_BEFORE" ]; then
			DATA_FP_MATCH="true"
		else
			DATA_FP_MATCH="false"
		fi
		finish 0 "dry-run" "计划已完成（dry-run 未写入任何文件、未启动任何服务）"
	fi
	if ! health_check "$TARGET_ENGINE" "${PKG_VERSION:-}"; then
		rollback_to "$FROM_ENGINE" "健康检查未通过"
		finish 1 "rolled-back" "健康检查未通过（engine/version 不符或 /info 不可达），已回滚到 $FROM_ENGINE"
	fi
	write_marker "$TARGET_ENGINE"

	step "data 指纹核对"
	DATA_FP_AFTER=$(data_fingerprint "$DATA_DIR")
	DATA_DETAIL_AFTER="$TMPD/data-after.txt"
	data_detail "$DATA_DIR" "$DATA_DETAIL_AFTER"
	say "data 指纹（切换后）：$DATA_FP_AFTER"
	say "$(data_exempt_note)"
	DATA_FP_MATCH="true"
	if [ "$DATA_FP_AFTER" != "$DATA_FP_BEFORE" ]; then
		local diff_lines="" line added_only=1
		diff_lines=$(data_diff "$DATA_DETAIL_BEFORE" "$DATA_DETAIL_AFTER")
		warn "data/*.json 在切换前后不一致（$DATA_FP_BEFORE -> $DATA_FP_AFTER）"
		while IFS= read -r line; do
			[ -n "$line" ] || continue
			warn "  差异：$line"
			case "$line" in
			added:*) ;;
			*) added_only=0 ;;
			esac
		done <<<"$diff_lines"
		if [ "$ALLOW_DATA_INIT" = "1" ] && [ "$added_only" = "1" ] && [ -n "$diff_lines" ]; then
			# --allow-data-init：只允许「新引擎初始化出来的新文件」，已有文件被改/删仍然回滚
			DATA_FP_MATCH="true"
			warn "--allow-data-init 已开：只有新增文件，按允许处理（已有文件内容变化仍会回滚）"
		else
			DATA_FP_MATCH="false"
			rollback_to "$FROM_ENGINE" "data 目录指纹变化"
			finish 1 "rolled-back" "data/*.json 指纹变化（$diff_lines），按约定回滚到 $FROM_ENGINE（详见日志）"
		fi
	fi
	if [ "$DATA_FP_MATCH" = "true" ]; then
		say "data/*.json 指纹一致（豁免项之外的文件数、总大小、内容均未变）"
	fi

	step "完成"
	say "备份目录：$BACKUP_DIR"
	say "如需回切：bash \"$0\" --base \"$BASE\" --to $FROM_ENGINE"
	finish 0 "ok" "已切换为 $TARGET_ENGINE 引擎${PKG_VERSION:+（版本 $PKG_VERSION）}"
}

main "$@"
