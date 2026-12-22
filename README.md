# SwitchScript

Switch 大气层个人整合包构建脚本。按照 `manifest.json` 从各组件上游下载指定版本，叠加 `overlay/` 中的配置，校验后生成 SD 卡整合包。部分组件来自第三方分支或非 GitHub 服务器；具体来源和校验值见 [SOURCES.md](SOURCES.md)。

## 获取整合包

在 [Releases](https://github.com/wenzizone/SwitchScript/releases) 下载最新的 `ams-pack-*.zip`，或按下方步骤自行构建。自动检查只有在发现上游更新并构建成功后才会发布，因此刚启用时可能还没有 Release。

每次构建会生成两份 ZIP，下载其中一份即可。两个版本共用其他组件，只在联机功能上有区别。

- `ams-pack-…-ldn-mitm.zip` 包含 ldn_mitm。
- `ams-pack-…-roomcircuit.zip` 包含官方 RoomCircuit 集成包。

两个版本使用同一个系统模块目录。切换版本时，先备份 SD 卡，并清理旧版的联机模块、应用和浮窗，再解压新版，避免直接覆盖后留下旧文件。

GitHub Actions 发布的整合包不包含 Switch 系统固件、`boot.dat` 或 `warmboot_mariko/wb_16.bin`。本地构建时，可以将自备的 `boot.dat` 放在 `overlay/boot.dat`，由打包脚本复制到 ZIP 根目录。`boot.ini` 仍然保留；特定芯片和启动方式可能需要自行准备额外文件。请先备份 SD 卡，并确认固件、硬件和启动方式兼容；构建校验通过不代表已经实机验证。

## 用法

```bash
./build.sh check              # 只解析 tag/资产名,不下载;改完 manifest 先跑这个
./build.sh build              # 打包,产物在 dist/*.zip,解压到 SD 卡根目录即可
./build.sh build --update-lock  # 确认某资产被上游合法重发后,接受新的 sha256
./build.sh sources            # 不联网,生成 SOURCES.md:所有 GitHub 仓库、版本页、下载链接、sha256,供人工核对
JOBS=8 ./build.sh build       # 并发下载数,默认 4。GitHub 会对短时间大量请求限流,别设太大
```

依赖:Bash、`curl`、`jq`、`unzip`、`zip`、`shasum`。网络请求沿用环境里的代理设置。构建脚本解析 GitHub 发布页面；非 GitHub 来源使用对应服务器的 API，包括 GitLab 和 Forgejo。自动更新检查另需 Python 3 和 GitHub CLI，并通过 API 查询发布版本。

## 目录

| 路径 | 作用 |
|---|---|
| `manifest.json` | 组件清单:repo / 固定 tag / 资产正则 / 安装方式。**升级就改这里的 tag** |
| `manifest.lock.json` | 每个资产的 sha256。同 tag 同文件名的内容变了会拒绝构建(防上游被替换) |
| `overlay/` | 你自己的定制,最后叠加到 SD 根目录,**同名文件覆盖组件自带的** |
| `scripts/check_updates.py` | 检查上游正式版并生成自动发布说明 |
| `.github/workflows/update-package.yml` / `build-package.yml` | 定期检查 / 构建和发布 |
| `cache/` `build/` `dist/` | 下载缓存 / 暂存区 / 产物(已 gitignore) |

## 安全护栏

- 仓库被转移或改名(重定向到另一个 owner/repo)时,脚本直接报错,不会悄悄换成别人的二进制。
- 资产正则必须恰好匹配 1 个文件,否则报错。
- 资产 sha256 写入 lock,变化即拒绝。上游偶尔会原地重传同名文件(Fizeau 就发生过),所以拒绝后先比对内容再决定是否 `--update-lock`。
- 并发下载:解析 + 下载并发,安装仍按 manifest 顺序串行(同名文件谁覆盖谁由顺序决定)。任何组件失败都会把全部失败项报完后中止,不出包。
- 打包前校验(`verify_stage`),不通过就不生成 zip、也不覆盖旧 zip:
  - `manifest.json` 的 `required_files` 列出的文件必须都存在且非空;
  - hekate 的 ini 里引用的 `icon` / `payload` / `fss0` / `logopath` 文件必须存在;
  - `atmosphere/contents/` 下每个系统模块必须有 `exefs.nsp`;
  - 不能有超过 FAT32 单文件上限(4GiB)的文件,文件名不能含 FAT 不允许的字符。

## 升级流程

1. 改 `manifest.json` 里对应组件的 `tag`(或设为 `latest`)
2. `./build.sh check`
3. `./build.sh build`
4. 实机验证后再分发

## 和原包的差异(有意为之)

- **不带 ips 文件补丁**(es/nim/nfim/fs/loader),由 sys-patch 运行时补丁取代。
- **不带固件**:本项目不处理固件。`manifest.json` 里可以选填 `"target_firmware": "23.0.1"`,仅作标注:写了才会让 zip 变成 `ams-pack-1.12.2-fw23.0.1-ldn-mitm.zip（另一版后缀为 roomcircuit）` 并写进 `build-info.json`;不写就都不出现。
- **不带** `fuse.ini`(机器专属)、各类日志/崩溃转储、DBI 游戏清单、Awoo 配置(含 gAuthKey)、sys-clk 里的个人超频项。
- **hekate/Nyx 用简体中文版**(`easyworld/hekate` 的 `_sc` 包,SwitchScript 同源)。与官方 v6.5.5 相比只有 `bootloader/sys/nyx.bin` 不同(带中文字库),其余文件逐字节相同。第三方构建、未审计;升级 hekate 时 tag 要与官方同号。
- **Sphaira 接管相册入口**:sphaira 组件的 `post` 先把官方 `hbmenu.nro` 备份为 `switch/hbmenu.nro`,再把 `sphaira.nro` 复制成根目录 `hbmenu.nro`(等同 Sphaira 自带的 “Replace hbmenu on exit”,备份位置一致)。想用回官方 hbmenu:删掉这两条 `post`;已装到 SD 卡上的话,在 Sphaira 里关掉该开关即可还原。这也绕开了 DBI 翻译在 hbmenu 下不稳定生效的问题。
- hekate 的 logo、payload 图标引用已修复(原包指向不存在的文件)。
- hekate 启动菜单的三张图标(`emunand.bmp`/`sysnand.bmp`/`icon_switch.bmp`,带中文文字)原样取自原包，已保存在公开仓库的 `overlay/bootloader/res/`。作者和再分发授权尚未核实；`icon_switch.bmp` 会覆盖上游 hekate 自带的同名文件。
- 只装一个 EdiZon overlay(原包里两个并存)。

## 待决定 / 未验证

- [ ] **hacBrewPackLZ**:官方 Switch 版 v1.5.7，用于压缩游戏；尚未实机验证。压缩和更新游戏前请阅读上游说明并保留原始文件。

- [ ] **easyworld/hekate(中文 Nyx)**:第三方构建,与官方 v6.5.5 只差 `nyx.bin`,我没审计它的源码差异。它在 CFW 启动前以最高权限运行。
- [ ] **hb-appstore、Switch_90DNS_tester、SimpleModDownloader、Moonlight、Switchfin、QuickNTP**:均未在真机验证。hb-appstore v2.3.2 发布于 2023 年,较旧;QuickNTP 选了带中文的 zdm65477730 构建(上游 nedex/QuickNTP 无中文)。
- [ ] **switch-time / Safe_Reboot_Shutdown / sys-clk-manager**(参考酸菜鱼包补的):switch-time 取上游 0.1.6(对方包是 0.1.5);Safe_Reboot_Shutdown 取上游 1.2(仓库已归档,二进制与对方包不是同一份,未审计);sys-clk-manager 是 sys-clk zip 自带的,已取消排除。ReverseNX-Tool 暂未加:masagrator 的仓库已 404,对方包里是 3.2.0 的 “mod” 构建,来源待定。
- [ ] **sys-con**(有线手柄驱动,参考酸菜鱼包):取 o0Zz/sys-con 2.1.3,比对方包里的更新;默认手动(用的时候在 ovl-sysmodules 里开一次,无需重启);未实机验证,二进制未审计。
- [ ] **`enable_mem_mode=1`**(根目录 `exosphere.ini`):参考酸菜鱼包。该项真实存在于大气层,但官方说明只是“是否按引导配置的内存模式处理零售机,零售机默认上限 4GB”;对方更新日志把它和“40M 内存装大 MOD”联系起来,这一点未核实。对方把它放在 `/config/exosphere.ini`,大气层读取的是根目录 `exosphere.ini`,所以这里放到根目录。未实机验证。
- [ ] **Ultrahand 主菜单的中文“重启 / Hekate 引导 / Hekate 挂载 / 关机”**:`overlay/switch/.packages/package.ini` 取自酸菜鱼包(原包里 SCY Tool 的顶层菜单文件),覆盖 Ultrahand 自带的英文版。“重启”下列出的是 `hekate_ipl.ini` 里的启动项,本包的项名带括号和空格,能否被 `reboot boot` 正确识别未实测。酸菜鱼包的 `SCY Tool/` 子目录(隐藏真实入口、金手指默认、充电速度等配置工具)未带入。
- [ ] **SimpleModManager**:2.1.4,只装 nro(`switch/SimpleModManager/`)。使用前要在 SD 卡根目录自己建 `/mods/` 文件夹。参考包里 Ultrahand 配置的 `SimpleModManagerOverlay.ovl` 条目是遗留项,上游当前版本已不带叠加层。
- [ ] **Nextendo（默认禁用）**:上游服务器返回 HTTP 521，暂不检查、下载或安装。恢复服务后，如需启用，可将 `manifest.json` 中 `nextendo` 的 `"enabled": false` 改为 `true`。原配置为 `switch/nextendo.nro` v5.0.2,取自项目自己的 Forgejo 服务器(`git.nextendo.network`),不是 GitHub。第三方二进制、未审计。只装 NRO 本身不会改任何东西,在应用里切到 Nextendo 模式才会改 hosts、`system_settings.ini`、装 DNS 系统模块和“关闭证书校验”补丁(推断自二进制字符串,未实测)。manifest 里用 `"host"` 字段指定非 GitHub 服务器(Forgejo/Gitea 走其 API)。
- [ ] **sphaira**:原仓库 `ITotalJustice/sphaira` 已被所有者转移到 `NaGaa95/sphaira`(转移而非改名),已启用 1.1.2。是否为原作者自愿交接未能证实,二进制未审计。
- [ ] **Lockpick_RCM_Pro**:原版 `shchmue/Lockpick_RCM` 在 GitHub 返回 HTTP 451,改用第三方分支 `sthetix/Lockpick_RCM_Pro`(2.2.0)。未审计源码。
- [ ] **Fizeau(屏幕色彩调节)**:已加入 v2.8.3,附带的 `nvnflinger_cmu` 补丁就是参考包里那批补丁的来源。其 README 只声明支持最新版大气层,与 AMS 1.12.2 的兼容性未核实。bluetooth/btm/hid 三个补丁目录由 MissionControl 提供。
- [ ] **MissionControl、NX-Activity-Log**:新增组件,尚未在真机上验证(含与当前固件的兼容性)。
- [ ] **emuiibo、ldn_mitm、SysDVR、ReverseNX-RT**:新增组件,尚未在真机上验证。`ldn_mitm` 与大气层版本紧耦合(选了 DefenderOfHyrule 分支,其 1.22.2 对应 AMS 1.12.2),**升级大气层时要同步核对它的版本表**。SysDVR 这个版本没有 overlay,用 `switch/SysDVR-conf.nro` 配置。
- [ ] **SaltyNX**:参考包里完全没有 `/SaltySD/`(SaltyNX 的核心文件),新包已带上。实机验证:在游戏里打开 FPSLocker,第一行应显示 `NX-FPS plugin is running`。NX-FPS 已并入 SaltyNX,不需要单独安装。
- [ ] **EdiZon**:原包 `EdiZon.ovl` / `ovlEdiZon.ovl` 与官方 release 大小都对不上,来源待确认;现装的是 proferabg/EdiZon-Overlay。
- [ ] **sys-clk**:已更新至官方 2.0.2;原包是 2025-11 的构建,需实机验证兼容性。
- [ ] **Atmosphere 版本与你主机当前固件的兼容性**:未核对 release notes。
- [ ] **wiliwili、EdiZon 应用、NXThemesInstaller、linkalho、tencent-switcher-gui**:已加入,均未在真机验证。其中 EdiZon 用的是 tomvita 原版 3.8.37a(为兼容大气层 1.10+ 重新编译,但界面基本是英文);linkalho 原仓库 404,改用 impeeza 的仓库;tencent-switcher-gui 仅国行(腾讯版)主机有用。
- [ ] **hwfly_toolbox.bin**:参考包里有,新包没带——只有 Hwfly 芯片用得上,待你确认芯片型号。`boot.dat` 和 `warmboot_mariko/wb_16.bin` 也不包含在包中;特定启动方式可能需要自行准备。
- [ ] **以上全部未在真机上验证**——构建通过只说明文件齐全。

## 系统模块开机自启

默认只有 3 个模块开机自启:`nx-ovlloader`(没有它浮窗菜单呼不出来)、`sys-patch`、`sys-clk`。其余 7 个(SaltyNX、SysDVR、ldn_mitm 或 RoomCircuit、emuiibo、MissionControl、Fizeau、sys-con)默认**不自启**,需要时在浮窗里的 ovl-sysmodules 中手动打开。

做法:这些组件的 `post` 里各有一条 `rm`,删掉它们自带的 `flags/boot2.flag`。想让某个模块恢复自启,删掉对应那条 `rm` 并把它的 TID 加进 `manifest.json` 的 `boot2_flags`。

`manifest.json` 的 `boot2_flags` 是自启集合的"白名单":打包前校验会要求暂存区里的 `boot2.flag` 恰好等于它,多或少都不出包。`requires_reboot` 为 true 的模块(SaltyNX、emuiibo、Fizeau、MissionControl、ldn_mitm)开关后要重启才完全生效。

## 重启行为

CFW 内点"重启"会运行 `atmosphere/reboot_payload.bin`。本包已把它设为 hekate(hekate 组件的 `post` 把 `payload.bin` 复制过去,覆盖大气层自带的 fusee),所以重启后先进 hekate 菜单,可选 CFW / OFW / 工具。

`bootloader/payloads/fusee.bin`(来自大气层 release,与 atmosphere 组件同 tag)作为备用入口,可在 hekate 的 Payloads 菜单启动。

想让重启直接进大气层(fusee,与原包一致):删掉 manifest 里 hekate 组件 `post` 中的 `{ "copy": "payload.bin", "to": "atmosphere/reboot_payload.bin" }` 即可。

改装芯片的"重启"行为因型号而异(有的会每次重新注入 SD 根目录的 `payload.bin`,此时这一项不起作用),未实测。

## GitHub Actions 自动更新

工作流 `Check upstream updates` 每周日 UTC 23:00（北京时间周一 07:00） 检查各启用组件的上游正式版，也可在 Actions 页面手动运行。有更新时，它会调用独立的 `Build Switch package` 工作流，构建、验证、更新锁文件并生成来源清单，然后推送版本变更并发布 Release，正文列出各组件的旧版本和新版本。没有更新时不会自动构建；需要随时打包时，可在 Actions 页面选择 `Build Switch package` 并点击 Run workflow，使用当前清单构建并在同一个 Release 中发布两份 ZIP。自动发布只保留最新 10 个 `package-` 开头的 Release，不删除其他 Release。

图标 BMP 文件保存在仓库中，无需额外的素材密钥。构建仅验证结构与文件完整性，不代表新版组件已通过实机或固件兼容性测试；特别是 Atmosphère 与 ldn_mitm 等组件的版本关系，仍需人工核对。

上游返回错误、仓库迁移、版本回退、文件校验失败或 Fizeau 压缩包结构异常时，工作流会失败并停止发布，需人工检查；Fizeau 更新时会自动识别压缩包外层目录。GitHub 定时任务可能有延迟，长期无活动的仓库可能暂停定时运行。自动提交和发布需要仓库允许 GitHub Actions 对 contents 写入。
