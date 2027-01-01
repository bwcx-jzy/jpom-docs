#!/bin/bash
#
# Copyright (c) 2019 Of Him Code Technology Studio
# Jpom is licensed under Mulan PSL v2.
# You can use this software according to the terms and conditions of the Mulan PSL v2.
# You may obtain a copy of Mulan PSL v2 at:
# 			http://license.coscl.org.cn/MulanPSL2
# THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
# See the Mulan PSL v2 for more details.
#

# https://github.com/AdoptOpenJDK/openjdk-docker/blob/master/8/jdk/centos/Dockerfile.hotspot.releases.full
# https://github.com/carlossg/docker-maven/blob/master/openjdk-8/Dockerfile
#
# 用法：bash install.sh [Server|Agent|AgentGo][-版本号] [jdk+mvn+node+default+service+beta+offline+authorize] [token|离线安装包路径]
#   Server / Agent 为 Java 实现（需要 JDK）；AgentGo 为 Go 插件端（免 JDK，仅 Linux，按 uname -m 自动选 amd64/arm64）
#   jdk 模块按目标 Jpom 版本自动选 JDK：2.12.x 起 JDK 25，2.11.x 及以前 JDK 8

function absPath() {
	dir="$1"
	case "$(uname)" in
	Linux)
		abs_path=$(readlink -f "$dir")
		;;
	*)
		abs_path=$(
			cd "$dir" || exit
			pwd
		)
		;;
	esac
	#
	echo "$abs_path"
}

JPOM_TYPE="$1"
ARGS="$*"
module="$2"
offline=$(echo "$module" | grep "offline")
authorize=$(echo "$module" | grep "authorize")
binAbsPath=$(absPath "$(dirname "$0")")

authorizeUrl=""
downloadHost=""

if [ "$authorize" == "" ]; then
	authorizeUrl=""
	downloadHost="d2.jpom.download"
else
	token="$3"
	if [ "$token" == "" ]; then
    errorExit "请指定授权token参数：./install.sh $JPOM_TYPE ${module} xxxx"
  fi
	authorizeUrl="?token=${token}"
	downloadHost="download.jpom.top"
	echo "使用授权下载中心：${downloadHost} 授权码：${token}"
fi

function errorExit() {
	msg="$1"
	echo "$msg" 2>&2
	if [ "$offline" == "" ]; then
		# 删除安装命令
		rm -f "${binAbsPath}/install.sh"
	fi
	rmfile=("jdk.tar.gz" "maven.tar.gz" "node.tar.gz")
	for element in "${rmfile[@]}"; do
		rm -f "$element"
	done
	exit 1
}

function findProfile() {
	user="$(id -un 2>/dev/null || true)"
	profileName=""
	if [ "$user" != 'root' ]; then
		array=("$HOME/.bash_profile" "$HOME/.bashrc" "$HOME/.bash_login")
		for element in "${array[@]}"; do
			if [ -f "$element" ]; then
				profileName=$element
				break
			fi
		done
		if [ -z "$profileName" ]; then
			cat >&2 <<-EOF
				ERROR: 没有找到可用的环境变量文件
			EOF
			exit 1
		fi
	else
		profileName="/etc/profile"
	fi
	echo "$profileName"
}

command_exists() {
	command -v "$@" >/dev/null 2>&1
}

function checkCommand() {
	command=$(which "$1")
	if [[ ! -x "$command" ]]; then
		if command_exists "$1"; then
			echo "$1"
		else
			echo "not found"
		fi
	else
		echo "$command"
	fi
}

function mustMkdir() {
	dir="$1"
	name="$2"
	mkdir -p "$dir"
	if [ ! -d "$dir" ]; then
		cat >&2 <<-EOF
			ERROR: 目录创建失败: $dir
		EOF
		while (true); do
			cat >&2 <<-EOF
				INFO: 请手动输入安装 $name 目录
			EOF
			read -r userOption
			useAbsPath=$(absPath "$userOption")
			mkdir -p "$useAbsPath"
			if [ -d "$useAbsPath" ]; then
				dir=$useAbsPath
				break
			fi
			cat >&2 <<-EOF
				 ERROR: 输入的目录创建失败: $useAbsPath
				 ERROR: 请重新手动输入安装 $name 目录
			EOF
		done
	fi
	echo "$dir"
}

# 安装 jdk：按目标 Jpom 版本选择大版本（2.12.x 起要求 JDK 25，2.11.x 及以前用 JDK 8）
function installJdkFn() {
	jdk_major="${jdk_major:-8}"
	javaCommand=$(checkCommand java)
	needInstallJdk=0
	if [[ "$javaCommand" == "not found" ]]; then
		echo "不存在 java 环境,开始尝试安装 JDK ${jdk_major}"
		needInstallJdk=1
	else
		existing_java_version=$("$javaCommand" -version 2>&1 | awk -F'"' '/version/ {print $2; exit}')
		if [[ -z "$existing_java_version" ]]; then
			existing_java_version=$("$javaCommand" -version 2>&1 | awk '/version/ {print $3; exit}')
		fi
		existing_java_major=$(echo "$existing_java_version" | awk -F. '{ if ($1 == "1") print $2; else print $1 }')
		if [[ "$existing_java_major" =~ ^[0-9]+$ ]]; then
			if [ "$existing_java_major" -lt "$jdk_major" ]; then
				echo "已安装 java ${existing_java_version}，低于目标 Jpom 版本要求的 JDK ${jdk_major}，开始安装 JDK ${jdk_major}"
				needInstallJdk=1
			else
				echo "已经存在java环境${javaCommand}（${existing_java_version}），满足 JDK ${jdk_major} 要求"
			fi
		else
			echo "WARN: 无法识别已安装 java 的版本（${existing_java_version:-unknown}），跳过 JDK ${jdk_major} 安装；如启动失败请手动安装 JDK ${jdk_major}" >&2
		fi
	fi
	if [ "$needInstallJdk" == "1" ]; then
		ARCH_O=$(uname -m)
		# 判断系统架构
		case "${ARCH_O}" in
		aarch64 | arm64)
			ARCH='aarch64'
			;;
		armhf | armv7l)
			ARCH='arm'
			;;
		ppc64el | ppc64le)
			ARCH='ppc64le'
			;;
		s390x)
			ARCH='s390x'
			;;
		amd64 | x86_64)
			ARCH='x64'
			;;
		*)
			errorExit "Unsupported arch: ${ARCH_O}"
			;;
		esac
		useDir=$(mustMkdir /usr/java java)
		userProfileName=$(findProfile)

		# 清理上次安装中断残留的 jpom 配置块，保证脚本可以重复执行（issue #101）
		if grep -q "# >>> jpom java >>>" "$userProfileName" 2>/dev/null; then
			sed -i.bak '/# >>> jpom java >>>/,/# <<< jpom java <<</d' "$userProfileName" && rm -f "${userProfileName}.bak"
		fi
		if grep -q "JAVA_HOME" "$userProfileName" 2>/dev/null; then
			echo "WARN: 环境变量文件 $userProfileName 中已存在 JAVA_HOME，将追加本脚本的配置（后定义生效）" >&2
		fi
		if grep -q "CLASSPATH" "$userProfileName" 2>/dev/null; then
			# CLASSPATH 常由其它软件设置，Java 8+ 通常不需要，不再作为安装失败条件（issue #101）
			echo "WARN: 环境变量文件 $userProfileName 中已存在 CLASSPATH，保留原配置" >&2
		fi

		# JDK 地址优先取 CI 每日刷新的 download_link 清单（Gitee 权威 / GitHub 镜像），再回退下载中心 jdk-url；
		# 清单里的镜像可能清理旧文件或被反爬拦截，下载失败时继续换下一个来源，最后回退 Adoptium API 直链
		jdk_sources=()
		for manifest_url in \
			"https://gitee.com/dromara/Jpom/raw/download_link/jdk/${jdk_major}/${ARCH}" \
			"https://raw.githubusercontent.com/dromara/Jpom/download_link/jdk/${jdk_major}/${ARCH}" \
			"https://${downloadHost}/jdk-url/${jdk_major}/${ARCH}${authorizeUrl}"; do
			manifest_result=$(curl -LfsS --connect-timeout 15 -m 30 "$manifest_url" 2>/dev/null | head -1 | tr -d '\r' || true)
			case "$manifest_result" in
			https://*) jdk_sources+=("$manifest_result") ;;
			esac
		done
		jdk_sources+=("https://api.adoptium.net/v3/binary/latest/${jdk_major}/ga/linux/${ARCH}/jdk/hotspot/normal/eclipse")

		jdk_downloaded=0
		download_url=""
		for download_url in "${jdk_sources[@]}"; do
			echo "尝试下载 JDK ${jdk_major}：${download_url}"
			if curl -LfSo jdk.tar.gz --connect-timeout 15 --max-time 1800 "${download_url}" && [[ -s jdk.tar.gz ]] && tar -tzf jdk.tar.gz >/dev/null 2>&1; then
				jdk_downloaded=1
				break
			fi
			rm -f jdk.tar.gz
		done
		if [ "$jdk_downloaded" != "1" ]; then
			errorExit "下载 JDK ${jdk_major} 失败（架构 ${ARCH_O}）：已尝试 download_link 清单、下载中心 jdk-url 与 Adoptium API 直链，请检查网络，或手动安装 JDK ${jdk_major} 后去掉 jdk 模块重试"
		fi
		#
		jdk_name=$(tar -tzf jdk.tar.gz | head -1 | cut -d/ -f1)
		if [[ -z "$jdk_name" ]]; then
			errorExit "JDK压缩包内容异常，请检查下载地址 : $download_url"
		fi
		if ! tar -zxf jdk.tar.gz -C "$useDir"; then
			errorExit "JDK解压失败，请检查安装目录权限 : $useDir"
		fi
		if [[ ! -x "$useDir/${jdk_name}/bin/java" ]]; then
			errorExit "JDK解压后未找到 java 可执行文件，请检查安装目录 : $useDir/${jdk_name}"
		fi
		echo "安装jdk,路径 $useDir/${jdk_name}"
		cat >>"$userProfileName" <<EOF

# >>> jpom java >>>
export JAVA_HOME=$useDir/${jdk_name}
export CLASSPATH=.:\$JAVA_HOME/lib/dt.jar:\$JAVA_HOME/lib/tools.jar
export PATH=\$JAVA_HOME/bin:\$PATH
# <<< jpom java <<<
EOF
		echo "use profile $userProfileName"
		# shellcheck source=.profile
		source "$userProfileName"
		# 删除jdk压缩包
		rm -f jdk.tar.gz
		if [[ "$(checkCommand java)" == "not found" ]]; then
			errorExit "JDK 安装完成但当前终端仍找不到 java，请手动执行 source $userProfileName 后重试"
		fi
		current_java_version=$("$(checkCommand java)" -version 2>&1 | awk -F'"' '/version/ {print $2; exit}')
		current_java_major=$(echo "$current_java_version" | awk -F. '{ if ($1 == "1") print $2; else print $1 }')
		if [[ "$current_java_major" =~ ^[0-9]+$ ]] && [ "$current_java_major" -lt "$jdk_major" ]; then
			errorExit "JDK ${jdk_major} 安装完成，但当前 java 仍是 ${current_java_version}（$(checkCommand java)）：请检查 PATH 优先级（新 JDK 需要排在旧 java 前面）或 source $userProfileName 后重试"
		fi
	fi

}

# 安装 mvn
function installMvnFn() {
	mvnCommand=$(checkCommand mvn)
	if [[ "$mvnCommand" == "not found" ]]; then
		echo "不存在 mvn 环境,开始尝试安装"
		useDir=$(mustMkdir /usr/maven/ maven)
		userProfileName=$(findProfile)
		if grep -q "$useDir/apache-maven-3.9.6/" /etc/profile; then
			errorExit "系统环境变量中已经存在 mvn 路径，请检查配置是否正确.或者终端是否重新加载环境变量：source $userProfileName"
		fi
		if grep -q "MAVEN_HOME" /etc/profile; then
			errorExit "系统环境变量中已经存在 MAVEN_HOME，请检查配置是否正确.或者终端是否重新加载环境变量：source $userProfileName"
		fi
		curl -LfSo maven.tar.gz https://mirrors.aliyun.com/apache/maven/maven-3/3.9.6/binaries/apache-maven-3.9.6-bin.tar.gz
		#
		tar -zxf maven.tar.gz -C "$useDir"
		#
		echo "安装maven,路径 $useDir/apache-maven-3.9.6/"
		cat >>"$userProfileName" <<EOF

export MAVEN_HOME=$useDir/apache-maven-3.9.6/
export PATH=\$PATH:\$MAVEN_HOME/bin
EOF
		echo "use profile $userProfileName"
		# shellcheck source=.profile
		source "$userProfileName"
		# 删除maven压缩包
		rm -f maven.tar.gz
	else
		echo "已经存在maven环境${mvnCommand}"
	fi

}

function installNodeFn() {
	nodeCommand=$(checkCommand node)
	if [[ "$nodeCommand" == "not found" ]]; then
		echo "不存在 node 环境,开始尝试安装"
		ARCH_O=$(uname -m)
		case "${ARCH_O}" in
		aarch64 | arm64)
			BINARY_ARCH='arm64'
			;;
		amd64 | x86_64)
			BINARY_ARCH='x64'
			;;
		*)
			errorExit "Unsupported arch: ${ARCH_O}"
			;;
		esac

		NODE_VERSION="16.13.1"
		useDir=$(mustMkdir /usr/node/ node)
		userProfileName=$(findProfile)
		if grep -q "NODE_HOME" "$userProfileName"; then
			errorExit "系统环境变量中已经存在 NODE_HOME，请检查配置是否正确.或者终端是否重新加载环境变量：source $userProfileName"
		fi

		curl -LfSo node.tar.gz https://npmmirror.com/mirrors/node/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${BINARY_ARCH}.tar.gz
		#
		node_name=$(tar -tf node.tar.gz | grep 'node' | head -1)

		#	检查环境变量
		if grep -q "$useDir/${node_name}" "$userProfileName"; then
			errorExit "系统环境变量中已经存在 node 路径，请检查配置是否正确.或者终端是否重新加载环境变量：source $userProfileName"
		fi

		tar -zxf node.tar.gz -C "$useDir"
		echo "安装node,路径 $useDir/${node_name}"

		cat >>"$userProfileName" <<EOF

export NODE_HOME=$useDir/${node_name}
export PATH=\$NODE_HOME/bin:\$PATH
EOF
		echo "use profile $userProfileName"
		# shellcheck source=.profile
		source "$userProfileName"

		npm config set registry https://registry.npmmirror.com/
		# 删除 node 压缩包
		rm -f node.tar.gz

	else

		echo "已经存在node环境${nodeCommand}"
	fi
}

function checkModule() {
	# 判断是否包含jdk
	if [[ $(echo "$module" | grep "jdk") != "" ]]; then
		echo "开始检查 jdk"
		installJdkFn
		echo "=> jdk 安装完成!"
    echo "=> 最后您需要重启终端才能正常使用 java 环境"
    echo
	fi

	# 判断是否包含mvn
	if [[ $(echo "$module" | grep "mvn") != "" ]]; then
		echo "开始检查 mvn"
		installMvnFn
		echo "=> maven 安装完成!"
    echo "=> 最后您需要重启终端才能正常使用 mvn 环境"
    echo
	fi

	# 判断是否包含 node
	if [[ $(echo "$module" | grep "node") != "" ]]; then
		echo "开始检查 node"
		installNodeFn
		echo "=> node 安装完成!"
    echo "=> 最后您需要重启终端才能正常使用 node 环境"
    echo
	fi

	if [[ $(echo "$module" | grep "only-module") != "" ]]; then
		echo "检查依赖结束"
		exit 0
	fi
}

command_exists() {
	command -v "$@" >/dev/null 2>&1
}

# 判断是否填写了安装类型
if [[ -z "${JPOM_TYPE}" ]]; then
	JPOM_TYPE="Server"
fi

# 截取指定版本：只有末尾「-数字版本」才算版本号，避免把 agent-go 这类带连字符的类型拆坏
versions=""
raw_type=$(echo "${JPOM_TYPE}" | tr '[:upper:]' '[:lower:]')
if [[ "$raw_type" =~ ^(.+)-([0-9][0-9a-zA-Z._-]*)$ ]]; then
	base_type="${BASH_REMATCH[1]}"
	versions="${BASH_REMATCH[2]}"
else
	base_type="$raw_type"
fi
# 判断类型是否合法：Go 插件端用 AgentGo（也接受 agent-go / goagent / go-agent）
case "$base_type" in
server)
	JPOM_TYPE="Server"
	url_type="server"
	;;
agent)
	JPOM_TYPE="Agent"
	url_type="agent"
	;;
agentgo | agent-go | goagent | go-agent)
	JPOM_TYPE="AgentGo"
	url_type="agentgo"
	;;
*)
	errorExit "不支持的 $raw_type 类型,请检查是否填写正确的参数（可选 Server / Agent / AgentGo）"
	;;
esac

fileName="${JPOM_TYPE}.tar.gz"

#判断非 root 用户不能使用默认方式安装
if [[ $(echo "$module" | grep "default") != "" ]]; then
	user="$(id -un 2>/dev/null || true)"
	if [ "$user" != 'root' ]; then
		errorExit "非 root 用户不能使用 default 形式安装,请使用普通安装方式"
	fi
fi

use_tag="release"
if [[ $(echo "$module" | grep "beta") != "" ]]; then
	use_tag="beta"
fi

if [ "$offline" == "" ]; then
	if [[ -z "${versions}" ]]; then
		# 获取最新的版本号（依赖安装前先取，用于决定 JDK 大版本）
		versions=$(curl -LfsS https://jpom.top/docs/versions.$use_tag.tag)
	fi

	if [[ -z "${versions}" ]]; then
		errorExit "没有可以的版本号"
	fi
fi

# 按目标 Jpom 版本解析 JDK 大版本：2.12.x 起要求 JDK 25，2.11.x 及以前用 JDK 8
jdk_major=8
if [[ "$versions" =~ ^([0-9]+)\.([0-9]+) ]]; then
	ver_major=$((10#${BASH_REMATCH[1]}))
	ver_minor=$((10#${BASH_REMATCH[2]}))
	if [ "$ver_major" -gt 2 ] || { [ "$ver_major" -eq 2 ] && [ "$ver_minor" -ge 12 ]; }; then
		jdk_major=25
	fi
fi

#开始准备安装相关依赖、判断是否未离线安装

if [ "$offline" == "" ]; then
	checkModule
else
	fileName="$3"
	if [ "$fileName" == "" ]; then
		errorExit "请指定离线安装包参数：./install.sh $JPOM_TYPE offline <本地安装包.tar.gz>"
	fi
	if [[ ! -f "$fileName" ]]; then
		errorExit "安装包文件不存在"
	fi
fi

## check java path：Go 插件端是静态二进制，不需要 JDK
if [ "$JPOM_TYPE" == "AgentGo" ]; then
	echo "Go 插件端（AgentGo）免 JDK，跳过 Java 环境检查"
else
	javaCommand=$(checkCommand java)
	if [[ "$javaCommand" == "not found" ]]; then
		echo "不能正常安装"
		errorExit "Cannot find a Java JDK (>=${jdk_major}). Please set either set JAVA or put java in your PATH.（如需免 JDK 可使用 AgentGo 安装 Go 插件端）"
	fi
	echo "use java : $javaCommand"
fi

if [ "$JPOM_TYPE" == "AgentGo" ]; then
	jpom_dir=/usr/local/jpom-agent-go
else
	jpom_dir=/usr/local/jpom-${url_type}
fi
# 提示用户安装目录
echo ">>>>>默认安装目录 ${jpom_dir}<<<<<"

function askInstallPath() {
	echo "是否使用此目录作为安装目录? "
	echo "需要使用绝对路径 (注意: agent 和 server 不能装到同一个目录!)"
	while (true); do
		echo "输入 y 确定使用默认路径, 否则请输入安装目录："
		read -r userInstallPath
		if [ "$userInstallPath" == "" ]; then
			continue
		else
			if [ "$userInstallPath" == "y" ]; then
				jpom_dir=$jpom_dir
				if [ -e "$jpom_dir" ]; then
					echo "$jpom_dir 目录已经被占用请输入其他路径"
					continue
				fi
				break
			else
				# 检测安装目录是否为空
				while (true); do
					if [[ -e "$userInstallPath" ]]; then
						echo "目录已存在, 你确定继续吗? 输入 y 继续(注意：agent 和 server 不能装到同一个目录!), 否则, 请指定一个新的安装路径："
						read -r userOption
						if [[ "$userOption" == "" ]]; then
							continue
						fi
						if [[ "$userOption" == "y" ]]; then
							jpom_dir=$userInstallPath
							break
						else
							#	继续等待输入
							userInstallPath=$userOption
						fi
					else
						# 目录不存在，直接安装
						jpom_dir=$userInstallPath
						break
					fi
				done
				break
			fi
		fi
	done
}

if [[ $(echo "$module" | grep "default") == "" ]]; then
	askInstallPath
fi

jpom_dir=$(absPath "$jpom_dir")
jpom_dir=$(mustMkdir "$jpom_dir" "jpom $JPOM_TYPE")
echo "开始安装：${JPOM_TYPE} ${versions}, 安装目录 ${jpom_dir}"
# 创建指定目录
mkdir -p "${jpom_dir}" && cd "${jpom_dir}" || exit

# 服务端、Java 插件端、Go 插件端的管理入口都不允许在非空固定目录被一键安装覆盖：
# 解压会重写 conf/application.yml 与 bin/，已有安装/引擎切换请走升级或 switch-agent.sh
sh_array=("./bin/Agent.sh" "./Agent.sh" "./bin/Server.sh" "./Server.sh" "./bin/AgentGo.sh" "./AgentGo.sh")
for element in "${sh_array[@]}"; do
	if [ -f "$element" ] || [ -f "./${JPOM_TYPE}.sh" ]; then
		errorExit "${jpom_dir} 目录下已经存在管理 $element 命令,请不要重复安装（Java/Go 插件端互切请用 switch-agent.sh，不要用一键安装覆盖已有目录）"
	fi
done

if [ "$JPOM_TYPE" == "AgentGo" ] && [ "$offline" == "" ]; then
	# Go 插件端安装包按平台分发：agent-go-<version>-release-linux-<arch>.tar.gz
	os_name=$(uname -s | tr '[:upper:]' '[:lower:]')
	if [ "$os_name" != "linux" ]; then
		errorExit "Go 插件端一键安装目前仅支持 Linux（当前系统：$os_name）；macOS/Windows 请按文档手动下载 agent-go-<version>-release-<os>-<arch>.tar.gz 安装"
	fi
	arch_name=$(uname -m)
	case "$arch_name" in
	x86_64 | amd64)
		go_arch="amd64"
		;;
	aarch64 | arm64)
		go_arch="arm64"
		;;
	*)
		errorExit "不支持的 CPU 架构：$arch_name（Go 插件端一键安装支持 x86_64 / aarch64）"
		;;
	esac
	fileName="agent-go-${versions}-release-linux-${go_arch}.tar.gz"
fi
# 判断是否存在文件
if [[ ! -f "${fileName}" ]]; then
	echo "================开始下载 $fileName================"
	if [ "$JPOM_TYPE" == "AgentGo" ]; then
		curl -LfSo "${fileName}" "https://${downloadHost}/$use_tag/${versions}/agent-go-${versions}-release-linux-${go_arch}.tar.gz${authorizeUrl}"
	else
		curl -LfSo "${fileName}" "https://${downloadHost}/$use_tag/${versions}/${url_type}-${versions}-release.tar.gz${authorizeUrl}"
	fi
fi
# 解压
if [ "$JPOM_TYPE" == "AgentGo" ]; then
	# 官方 Go 安装包内有一层 agent-go-<version>-release-<os>-<arch>/ 目录，铺平到安装根目录
	if tar -tzf "${fileName}" | sed -n '1p' | grep -q '/'; then
		tar -zxf "${fileName}" -C "${jpom_dir}" --strip-components=1 || errorExit "解压安装包失败：${fileName}"
	else
		tar -zxf "${fileName}" -C "${jpom_dir}" || errorExit "解压安装包失败：${fileName}"
	fi
	if [[ ! -f "./bin/AgentGo.sh" ]] || [[ ! -f "./bin/agent" ]]; then
		errorExit "Go 插件端安装包内容不完整（缺少 bin/AgentGo.sh 或 bin/agent）：${fileName}"
	fi
else
	tar -zxf "${fileName}" -C "${jpom_dir}"
fi
# 删除安装包
rm -f "${fileName}"

shName=""
sh_array=("./bin/${JPOM_TYPE}.sh" "./${JPOM_TYPE}.sh")
for element in "${sh_array[@]}"; do
	if [ -f "$element" ]; then
		shName=$element
		break
	fi
done
if [ -z "$shName" ]; then
	errorExit "没有找到对应的管理命令"
fi

# 判断是否需要安装服务
service_started=0
if [[ $(echo "$module" | grep "service") != "" ]]; then
	echo "================开始安装服务================"
	if [ "$JPOM_TYPE" == "AgentGo" ]; then
		if [ "$(id -u)" != "0" ]; then
			errorExit "安装 systemd 服务需要 root 权限，请使用 root 或 sudo 执行"
		fi
		if [ ! -f "./bin/install-service.sh" ]; then
			errorExit "Go 插件端安装包缺少 bin/install-service.sh（该版本过旧），请升级到 2.11.16 及以上后重试"
		fi
		# 运行用户取当前用户（root），与解压出的目录属主一致，保证 data/、logs/ 可写
		if ! bash "./bin/install-service.sh" --base "$jpom_dir" --engine go --user "$(id -un)" --group "$(id -gn)"; then
			errorExit "Go 插件端服务安装失败（install-service.sh），可排查后手动执行：bash $jpom_dir/bin/install-service.sh --base $jpom_dir --engine go"
		fi
		if ! command_exists systemctl; then
			errorExit "未找到 systemctl（当前环境不是 systemd 管理），请去掉 service 模块，改用 bin/AgentGo.sh start 启动"
		fi
		if ! systemctl start jpom-agent; then
			errorExit "systemd 服务启动失败：systemctl status jpom-agent / journalctl -u jpom-agent"
		fi
		service_started=1
		echo "systemd 服务 jpom-agent 已启动并设置开机自启"
	else
		if [ ! -f "./bin/Service.sh" ]; then
			cat >&2 <<-EOF
				ERROR: Service.sh not found .
			EOF
		fi
		# 安装并设置开机自启
		bash "./bin/Service.sh" install enable
	fi
fi
if [ "$offline" == "" ]; then
	# 删除安装命令
	rm -f "${binAbsPath}/install.sh"
fi
if [ "$service_started" == "1" ]; then
	echo "Go 插件端已由 systemd 单元 jpom-agent 托管启动，无需再次执行 AgentGo.sh start"
else
	echo "================开始启动================"
	# 启动
	if [ "$JPOM_TYPE" == "AgentGo" ]; then
		# AgentGo.sh 不接收 install.sh 的整串参数（$ARGS 为 "AgentGo default" 这类单个参数），只传 start
		bash "$shName" start
	else
		bash "$shName" start "$ARGS"
	fi
fi
