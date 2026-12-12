# 英文截图执行台账（按文档分组）

> 由 script/plan-shots.mjs 生成。route 为按图片目录推断的建议路由，仍需人工确认；status=needs-human 的必须人工指定。

## 总览

| 指标 | 数值 |
| --- | --- |
| 待重截图 | 419 |
| 涉及文档 | 123 |
| 路由可确定（目录/资产子目录） | 324 |
| 路由待确认（多义目录） | 94 |
| 需人工指定 | 1 |

## 按目录

| 目录 | 张数 | 建议路由 |
| --- | --- | --- |
| assets | 154 | 见下方资产子目录映射 |
| user | 33 | /user/list |
| guide | 30 | /overview |
| simple-solution-01 | 20 | /node/list |
| build-docs | 19 | /build/list-info |
| file-center | 18 | /file-manager/file-storage |
| node-project | 14 | /node/list |
| ssh-ops | 12 | /ssh |
| databases | 12 | /system/backup |
| pipeline | 11 | /pipeline/list |
| docker-ops | 10 | /docker/list |
| workspace | 10 | /system/workspace |
| cluster | 8 | /system/workspace |
| go-agent | 8 | /node/list |
| error | 7 | /system/log |
| upgrade | 7 | /system/upgrade |
| openapi | 7 | /system/config |
| build | 7 | /build/list-info |
| monitor | 5 | /monitor/list |
| tools | 5 | /tools/cron |
| ftp-ops | 4 | /ftp |
| config | 4 | /system/config |
| migrate | 4 | /system/backup |
| dsl | 4 | /node/list |
| backup | 4 | /system/backup |
| time-line.png | 1 | 需人工 |
| install | 1 | /install |

## 按文档

| 文档 | 张数 | 建议路由 | 英文图路径前缀 |
| --- | --- | --- | --- |
| 文档/035.资产管理/30.Docker资产/05.Docker控制台.md | 29 | /docker/list | /images-en/assets |
| 文档/035.资产管理/20.SSH资产.md | 27 | /ssh / /system/log / /system/assets/whitelist | /images-en/assets |
| 文档/035.资产管理/10.机器资产.md | 21 | /system/assets/machine-list / /node/list / /system/assets/whitelist | /images-en/assets |
| 实践案例/009.解决方案/0090.simple-solution-01.md | 20 | /node/list | /images-en/simple-solution-01 |
| 文档/035.资产管理/30.Docker资产/00.新增Docker.md | 18 | /docker/list / /ssh | /images-en/assets |
| 文档/035.资产管理/30.Docker资产/14.Swarm控制台.md | 16 | /docker/list | /images-en/assets |
| 文档/035.资产管理/30.Docker资产/10.Swarm管理.md | 12 | /docker/list | /images-en/assets |
| 文档/015.快速上手/035.流水线.md | 11 | /pipeline/list | /images-en/pipeline |
| 文档/030.工作空间&集群/000.集群管理.md | 9 | /system/backup / /system/workspace | /images-en/databases |
| 文档/015.快速上手/010.十分钟上手.md | 9 | /overview | /images-en/guide |
| 文档/013.迁移数据/030.数据还原&导入.md | 9 | /system/backup | /images-en/databases |
| 文档/012.备份&升级/08.升级版本.md | 8 | /system/upgrade / /system/backup | /images-en/upgrade |
| 实践案例/010.在线构建/9997.V2.9.X/0211.通过私人令牌导入仓库.md | 7 | /build/list-info | /images-en/build |
| 文档/045.配置管理/10.授权管理.md | 6 | /system/assets/whitelist | /images-en/assets |
| 文档/060.在线构建/070.构建历史与产物.md | 5 | /build/list-info | /images-en/build-docs |
| 文档/096.Docker运维/050.Swarm服务与任务.md | 5 | /docker/list | /images-en/docker-ops |
| 文档/015.快速上手/030.在线构建.md | 5 | /overview | /images-en/guide |
| 文档/020.用户&权限/05.登录说明.md | 5 | /user/list | /images-en/user |
| 文档/020.用户&权限/99.MFA两步验证.md | 5 | /user/list | /images-en/user |
| 文档/050.文件中心/020.文件浏览与上传下载.md | 5 | /file-manager/file-storage | /images-en/file-center |
| 文档/035.资产管理/40.FTP资产/00.新增FTP.md | 5 | /overview / /ftp | /images-en/guide |
| 文档/060.在线构建/030.构建方式与基础信息.md | 4 | /build/list-info | /images-en/build-docs |
| 文档/030.工作空间&集群/010.工作空间.md | 4 | /overview | /images-en/guide |
| 文档/014.Go插件端/010.安装与部署.md | 4 | /node/list | /images-en/go-agent |
| 文档/020.用户&权限/98.用户日志.md | 4 | /user/list | /images-en/user |
| 文档/050.文件中心/060.发布任务.md | 4 | /file-manager/file-storage | /images-en/file-center |
| 文档/035.资产管理/12.机器详情与监控.md | 4 | /system/assets/machine-list | /images-en/assets |
| 文档/012.备份&升级/020.数据库管理/020.数据库管理.md | 4 | /system/backup | /images-en/databases |
| 文档/200.常见问题/199.更多问题.md | 4 | /system/log | /images-en/error |
| 文档/040.节点&项目/020.节点项目.md | 4 | /node/list | /images-en/node-project |
| 文档/095.SSH运维/060.SSH项目.md | 3 | /ssh | /images-en/ssh-ops |
| 文档/060.在线构建/050.发布方式与发布字段.md | 3 | /build/list-info | /images-en/build-docs |
| 文档/030.工作空间&集群/020.工作空间列表与菜单配置.md | 3 | /system/workspace | /images-en/workspace |
| 文档/015.快速上手/040.监控与告警.md | 3 | /overview | /images-en/guide |
| 文档/020.用户&权限/10.管理用户.md | 3 | /user/list | /images-en/user |
| 文档/020.用户&权限/30.权限组与操作权限.md | 3 | /user/list | /images-en/user |
| 文档/020.用户&权限/20.用户列表与账号管理.md | 3 | /user/list | /images-en/user |
| 文档/020.用户&权限/90.Oauth2登录/00.Oauth2说明.md | 3 | /user/list | /images-en/user |
| 文档/050.文件中心/050.静态文件目录.md | 3 | /file-manager/file-storage | /images-en/file-center |
| 文档/035.资产管理/22.SSH导入导出与批量分配.md | 3 | /ssh | /images-en/assets |
| 文档/035.资产管理/50.共享仓库.md | 3 | /repository/list | /images-en/assets |
| 文档/035.资产管理/30.Docker资产/20.分配Docker.md | 3 | /docker/list | /images-en/assets |
| 文档/040.节点&项目/010.逻辑节点.md | 3 | /node/list | /images-en/node-project |
| 文档/095.SSH运维/070.SSH隧道.md | 2 | /ssh | /images-en/ssh-ops |
| 文档/095.SSH运维/040.会话回看.md | 2 | /ssh | /images-en/ssh-ops |
| 文档/095.SSH运维/020.命令管理与执行.md | 2 | /ssh | /images-en/ssh-ops |
| 文档/060.在线构建/020.构建列表与批量操作.md | 2 | /build/list-info | /images-en/build-docs |
| 文档/060.在线构建/060.其他配置与开关语义.md | 2 | /build/list-info | /images-en/build-docs |
| 文档/096.Docker运维/020.容器操作与日志终端.md | 2 | /docker/list | /images-en/docker-ops |
| 文档/085.监控/040.操作监控.md | 2 | /monitor/list | /images-en/monitor |
| 文档/097.FTP运维/030.FTP后缀与目录限制.md | 2 | /ftp | /images-en/ftp-ops |
| 文档/030.工作空间&集群/050.空间授权只读视图.md | 2 | /system/workspace | /images-en/workspace |
| 文档/030.工作空间&集群/060.集群条目与分组绑定.md | 2 | /system/workspace | /images-en/workspace |
| 文档/030.工作空间&集群/030.工作空间环境变量.md | 2 | /system/workspace | /images-en/workspace |
| 文档/015.快速上手/020.菜单地图.md | 2 | /overview | /images-en/guide |
| 文档/080.工具与排障/040.概括总览与资产总览.md | 2 | /tools/cron | /images-en/tools |
| 文档/020.用户&权限/70.用户通知.md | 2 | /user/list | /images-en/user |
| 文档/020.用户&权限/40.操作日志与登录日志.md | 2 | /user/list | /images-en/user |
| 文档/050.文件中心/040.删除与批量操作.md | 2 | /file-manager/file-storage | /images-en/file-center |
| 文档/050.文件中心/030.文件信息编辑与别名码.md | 2 | /file-manager/file-storage | /images-en/file-center |
| 文档/050.文件中心/010.文件中心总览.md | 2 | /file-manager/file-storage | /images-en/file-center |
| 文档/035.资产管理/60.脚本库.md | 2 | /system/assets/script-library | /images-en/assets |
| 文档/035.资产管理/24.SSH监控与操作日志.md | 2 | /ssh | /images-en/assets |
| 文档/035.资产管理/14.机器缓存监控与孤独数据.md | 2 | /system/assets/machine-list | /images-en/assets |
| 文档/035.资产管理/16.机器系统配置与系统日志.md | 2 | /system/assets/machine-list | /images-en/assets |
| 文档/035.资产管理/40.FTP资产/10.授权与文件管理.md | 2 | /overview / /ftp | /images-en/guide |
| 文档/100.DSL说明/00.介绍.md | 2 | /overview | /images-en/guide |
| 文档/012.备份&升级/020.数据库管理/030.数据库备份与还原.md | 2 | /system/backup | /images-en/backup |
| 文档/040.节点&项目/025.项目控制台与日志.md | 2 | /node/list | /images-en/node-project |
| 文档/040.节点&项目/040.节点分发.md | 2 | /node/list | /images-en/node-project |
| 文档/095.SSH运维/030.命令执行记录.md | 1 | /ssh | /images-en/ssh-ops |
| 文档/095.SSH运维/010.SSH运维业务侧总览与SSH列表.md | 1 | /ssh | /images-en/ssh-ops |
| 文档/095.SSH运维/050.SSH文件管理.md | 1 | /ssh | /images-en/ssh-ops |
| 文档/00.自述序言/02.了解Jpom.md | 1 | 需人工 | /images-en/time-line.png |
| 文档/060.在线构建/010.在线构建总览.md | 1 | /build/list-info | /images-en/build-docs |
| 文档/060.在线构建/080.构建失败排查.md | 1 | /build/list-info | /images-en/build-docs |
| 文档/096.Docker运维/010.Docker运维业务侧总览与Docker列表.md | 1 | /docker/list | /images-en/docker-ops |
| 文档/096.Docker运维/030.镜像与拉取日志.md | 1 | /docker/list | /images-en/docker-ops |
| 文档/096.Docker运维/040.创建与重建容器字段.md | 1 | /docker/list | /images-en/docker-ops |
| 文档/085.监控/020.项目监控与报警规则.md | 1 | /monitor/list | /images-en/monitor |
| 文档/085.监控/030.监控日志与通知排查.md | 1 | /monitor/list | /images-en/monitor |
| 文档/085.监控/010.监控能力总览.md | 1 | /monitor/list | /images-en/monitor |
| 文档/097.FTP运维/010.FTP运维业务侧与FTP列表.md | 1 | /ftp | /images-en/ftp-ops |
| 文档/097.FTP运维/020.FTP文件管理.md | 1 | /ftp | /images-en/ftp-ops |
| 文档/030.工作空间&集群/040.我的工作空间.md | 1 | /system/workspace | /images-en/workspace |
| 文档/014.Go插件端/090.常见问题.md | 1 | /node/list | /images-en/go-agent |
| 文档/014.Go插件端/020.配置说明.md | 1 | /node/list | /images-en/go-agent |
| 文档/014.Go插件端/030.Java与Go平滑切换.md | 1 | /node/list | /images-en/go-agent |
| 文档/014.Go插件端/040.在线升级.md | 1 | /node/list | /images-en/go-agent |
| 文档/080.工具与排障/010.Cron表达式工具.md | 1 | /tools/cron | /images-en/tools |
| 文档/080.工具与排障/020.网络工具.md | 1 | /tools/cron | /images-en/tools |
| 文档/080.工具与排障/030.关于系统.md | 1 | /tools/cron | /images-en/tools |
| 文档/045.配置管理/01.服务端系统配置.md | 1 | /system/config | /images-en/config |
| 文档/045.配置管理/02.系统配置目录.md | 1 | /system/config | /images-en/config |
| 文档/045.配置管理/03.邮箱配置.md | 1 | /system/config | /images-en/config |
| 文档/045.配置管理/04.认证配置.md | 1 | /system/config | /images-en/config |
| 文档/013.迁移数据/020.完整&部分迁移.md | 1 | /system/backup | /images-en/migrate |
| 文档/013.迁移数据/040.容器迁移.md | 1 | /system/backup | /images-en/databases |
| 文档/020.用户&权限/00.权限说明.md | 1 | /user/list | /images-en/user |
| 文档/020.用户&权限/50.个人中心与系统公告.md | 1 | /user/list | /images-en/user |
| 文档/020.用户&权限/60.Oauth2认证配置与渠道对照.md | 1 | /user/list | /images-en/user |
| 文档/035.资产管理/18.机器自由脚本.md | 1 | /system/assets/machine-list | /images-en/assets |
| 文档/035.资产管理/00.资产说明.md | 1 | /system/assets/machine-list | /images-en/assets |
| 文档/100.DSL说明/10.常见问题.md | 1 | /node/list | /images-en/dsl |
| 文档/100.DSL说明/15.DSL项目结构与示例字段对照.md | 1 | /node/list | /images-en/dsl |
| 文档/100.DSL说明/10.配置示例/03.DOCKER_DSL.md | 1 | /build/list-info | /images-en/build-docs |
| 文档/100.DSL说明/10.配置示例/02.DSL-python.md | 1 | /node/list | /images-en/dsl |
| 文档/100.DSL说明/10.配置示例/01.DSL-java.md | 1 | /node/list | /images-en/dsl |
| 文档/012.备份&升级/010.备份数据.md | 1 | /system/backup | /images-en/backup |
| 文档/070.触发器与开放接口/040.开放接口-脚本与命令.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/050.开放接口-项目与SSH项目.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/010.触发器与开放接口总览.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/030.开放接口-构建与流水线.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/070.开放接口错误码与排查.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/060.开放接口-变量备份与文件下载.md | 1 | /system/config | /images-en/openapi |
| 文档/070.触发器与开放接口/020.触发器地址与Token管理.md | 1 | /system/config | /images-en/openapi |
| 文档/200.常见问题/104.系统报错.md | 1 | /system/log | /images-en/error |
| 文档/01.安装使用/20.安装服务.md | 1 | /system/log | /images-en/error |
| 文档/01.安装使用/30.开始使用/001.如何访问.md | 1 | /install | /images-en/install |
| 文档/040.节点&项目/035.项目文件管理.md | 1 | /node/list | /images-en/node-project |
| 文档/040.节点&项目/045.分发文件发布.md | 1 | /node/list | /images-en/node-project |
| 文档/040.节点&项目/030.节点脚本.md | 1 | /node/list | /images-en/node-project |
| 实践案例/014.项目监控/0120.DSL 项目接口探活监控.md | 1 | /overview | /images-en/guide |
