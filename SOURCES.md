# 依赖来源清单

> 由 `./build.sh sources` 根据 manifest.json 与 manifest.lock.json 生成,请勿手改。

共 45 个组件,来自 43 个不同的仓库:启用 44 个,禁用 1 个。
sha256 是首次下载时记录的值;GitHub 页面上若显示 digest,可与之对照。非 GitHub 来源会在仓库行里标出服务器。

## atmosphere

- 用途: 大气层本体(CFW 核心):让主机能运行自制软件、使用金手指等。zip 里还带 hbmenu(自制软件菜单)、daybreak(固件升级工具)、haze(USB 传文件)、reboot_to_payload。
- 仓库: https://github.com/Atmosphere-NX/Atmosphere
- 版本: 1.12.3 — https://github.com/Atmosphere-NX/Atmosphere/releases/tag/1.12.3
- 文件: atmosphere-1.12.3-master-5a18bc2f0+hbl-2.4.5+hbmenu-3.6.1.zip
- 下载: https://github.com/Atmosphere-NX/Atmosphere/releases/download/1.12.3/atmosphere-1.12.3-master-5a18bc2f0%2Bhbl-2.4.5%2Bhbmenu-3.6.1.zip
- sha256: 1620efbe44ac8a5544457fbfdf77f4aedb15fc24f11b8893ad0c16dc5ad52146
- 安装: 解压到 SD 卡根目录
- 备注: CFW 核心;zip 自带 hbl、hbmenu、daybreak、haze、reboot_to_payload

## fusee

- 用途: 大气层自带的直接启动器(payload)。hekate 出问题时的备用入口:在 hekate 的 Payloads 菜单里启动它,不经 hekate 直接进 CFW(SysNAND)。
- 仓库: https://github.com/Atmosphere-NX/Atmosphere
- 版本: 1.12.3 — https://github.com/Atmosphere-NX/Atmosphere/releases/tag/1.12.3
- 文件: fusee.bin
- 下载: https://github.com/Atmosphere-NX/Atmosphere/releases/download/1.12.3/fusee.bin
- sha256: db98505aa13e53f84db5e32f1c5be6fe14172ac2604f2a88102da685cf565f7a
- 安装: 单文件 → bootloader/payloads/fusee.bin
- 备注: 版本必须和 atmosphere 组件的 tag 保持一致,升级大气层时两处一起改。

## hekate

- 用途: 引导器和启动菜单(简体中文版 Nyx 图形界面):选择 CFW(SysNAND)/CFW(EmuNAND)/原版系统,也能备份与还原 NAND、创建 EmuNAND、把 SD 卡变成 U 盘。根目录的 payload.bin 就是它,此机的改装芯片开机读取根目录 boot.dat，打包时由 payload.bin 复制生成。
- 仓库: https://github.com/easyworld/hekate
- 版本: v6.5.6 — https://github.com/easyworld/hekate/releases/tag/v6.5.6
- 文件: hekate_ctcaer_6.5.6_Nyx_1.9.5_sc.zip
- 下载: https://github.com/easyworld/hekate/releases/download/v6.5.6/hekate_ctcaer_6.5.6_Nyx_1.9.5_sc.zip
- sha256: 646a48122844d1aa08c1bf03f71499f9a687ac4449a04134c3e14b770333ab4e
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"move":"hekate_ctcaer_*.bin","to":"payload.bin"} ; {"copy":"payload.bin","to":"atmosphere/reboot_payload.bin"} ; {"copy":"payload.bin","to":"boot.dat"}
- 备注: 简体中文版 hekate/Nyx(easyworld 的分支,和 SwitchScript 同源)。对比官方 v6.5.5:payload、res.pak、emummc.kipm 逐字节相同,只有 bootloader/sys/nyx.bin 不同(带中文字库,约 1.4MB)。第三方构建,未审计;升级时 tag 与官方保持同号。zip 里的 hekate_ctcaer_x.bin 要改名为根目录 payload.bin,并复制成 atmosphere/reboot_payload.bin 使 CFW 内重启回到 hekate。根目录 boot.dat 也由 payload.bin 复制生成。

## ultrahand

- 用途: 浮窗菜单,在游戏或系统界面里按 L+R+↓ 呼出(默认 L+↓ 已改掉,避免误触或与游戏按键冲突),集中调用各个 overlay。自带加载 overlay 的系统模块(ovlloader)以及语言、主题、音效。
- 仓库: https://github.com/ppkantorski/Ultrahand-Overlay
- 版本: v2.6.5 — https://github.com/ppkantorski/Ultrahand-Overlay/releases/tag/v2.6.5
- 文件: sdout.zip
- 下载: https://github.com/ppkantorski/Ultrahand-Overlay/releases/download/v2.6.5/sdout.zip
- sha256: 560ad5eb67069744d035bbd7b3d474fc6b56d2ce4446cc8177f71a9aa22298bc
- 安装: 解压到 SD 卡根目录
- 备注: 浮窗菜单 + ovlloader(7E51A/7E51B)+ 语言/主题/音效,一个包全带,所以不再单独装 nx-ovlloader

## sys-clk

- 用途: CPU/GPU/内存的超频与降频,可以按游戏分别设置。包含系统模块和一个 overlay。
- 仓库: https://github.com/retronx-team/sys-clk
- 版本: 2.0.2 — https://github.com/retronx-team/sys-clk/releases/tag/2.0.2
- 文件: sys-clk-2.0.2.zip
- 下载: https://github.com/retronx-team/sys-clk/releases/download/2.0.2/sys-clk-2.0.2.zip
- sha256: e22506d205fa0cda4c491c7d059efdba33a97fdcc910c8b50e5f8727a7925572
- 安装: 解压到 SD 卡根目录(排除 README.md)
- 备注: 官方 2.0.2 修复管理器标题显示并针对较新固件重新编译;23.0.1 上请实机验证。zip 里自带的 switch/sys-clk-manager.nro 已保留。

## sys-patch

- 用途: 运行时补丁(系统模块):在内存里给系统打补丁,绕过签名校验等限制,使安装游戏、运行自制软件时系统不拦截。取代原包里的 es/nim/nfim/fs/loader 的 ips 补丁文件。
- 仓库: https://github.com/impeeza/sys-patch
- 版本: v1.6.3.0 — https://github.com/impeeza/sys-patch/releases/tag/v1.6.3.0
- 文件: sys-patch-v1.6.3.0.zip
- 下载: https://github.com/impeeza/sys-patch/releases/download/v1.6.3.0/sys-patch-v1.6.3.0.zip
- sha256: 089ecb8c951fbfdf892123e229dda7a3412633faddcab7a5f67b261bee945b81
- 安装: 解压到 SD 卡根目录
- 备注: 运行时打补丁,取代 es/nim/nfim/fs/loader 的 ips 文件补丁

## saltynx

- 用途: 系统模块,能把插件注入到游戏进程里。FPSLocker 依赖它。
- 仓库: https://github.com/masagrator/SaltyNX
- 版本: 2.1.5 — https://github.com/masagrator/SaltyNX/releases/tag/2.1.5
- 文件: SaltyNX.zip
- 下载: https://github.com/masagrator/SaltyNX/releases/download/2.1.5/SaltyNX.zip
- sha256: 6af47f3fab66c28187235eaa6f5b853a1bcbed4c8b7ca95b04547107cdb06104
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/0000000000534C56/flags/boot2.flag"}
- 备注: FPSLocker 的依赖

## fpslocker

- 用途: 帧率锁定/调整的 overlay,可以给支持的游戏设置帧率上限或改善帧率表现。依赖 SaltyNX。
- 仓库: https://github.com/masagrator/FPSLocker
- 版本: 3.5.1 — https://github.com/masagrator/FPSLocker/releases/tag/3.5.1
- 文件: FPSLocker.ovl
- 下载: https://github.com/masagrator/FPSLocker/releases/download/3.5.1/FPSLocker.ovl
- sha256: 8938c08a8b3d9cf7f65ecf7660aad418a487ccafa0489c48907f804e1517f672
- 安装: 单文件 → switch/.overlays/FPSLocker.ovl

## status-monitor

- 用途: 状态监控 overlay,在游戏里显示 CPU/GPU/内存占用、温度、电池、帧率等信息。
- 仓库: https://github.com/ppkantorski/Status-Monitor-Overlay
- 版本: v1.4.1+r5 — https://github.com/ppkantorski/Status-Monitor-Overlay/releases/tag/v1.4.1%2Br5
- 文件: Status-Monitor-Overlay.ovl
- 下载: https://github.com/ppkantorski/Status-Monitor-Overlay/releases/download/v1.4.1%2Br5/Status-Monitor-Overlay.ovl
- sha256: 657f8dc29f7fec19f294a5984b1299992e2b68dd1aeaa378e9dd1fd875cede61
- 安装: 单文件 → switch/.overlays/StatusMonitor.ovl

## ovl-sysmodules

- 用途: overlay:开关系统模块(比如 sys-clk),还能控制关机、WiFi 等,方便不重启就启停模块。
- 仓库: https://github.com/ppkantorski/ovl-sysmodules
- 版本: v1.5.3 — https://github.com/ppkantorski/ovl-sysmodules/releases/tag/v1.5.3
- 文件: ovlSysmodules.ovl
- 下载: https://github.com/ppkantorski/ovl-sysmodules/releases/download/v1.5.3/ovlSysmodules.ovl
- sha256: 261a83c56ba48161fa584d1c722ea5b9e2fe7bfd064e2cf751d75d1b5680dde0
- 安装: 单文件 → switch/.overlays/ovl-sysmodules.ovl

## edizon-overlay

- 用途: 金手指(作弊码)overlay,在游戏中开关金手指。注意:原包里对应的是哪个 EdiZon 文件还没确认。
- 仓库: https://github.com/proferabg/EdiZon-Overlay
- 版本: v1.0.15 — https://github.com/proferabg/EdiZon-Overlay/releases/tag/v1.0.15
- 文件: ovlEdiZon.ovl
- 下载: https://github.com/proferabg/EdiZon-Overlay/releases/download/v1.0.15/ovlEdiZon.ovl
- sha256: 25cc90bf041b35f244863b556b9ac20511568b526c85ebc1966f7eddb57ce709
- 安装: 单文件 → switch/.overlays/ovlEdiZon.ovl
- 备注: 金手指 overlay。你原包里 EdiZon.ovl 与 ovlEdiZon.ovl 并存且大小都和官方不同,来源待确认,先只装这一个

## awoo-installer

- 用途: 游戏安装工具,可以把 NSP/NSZ/XCI/XCZ 安装到主机,来源可以是 SD 卡、USB 或网络。
- 仓库: https://github.com/Huntereb/Awoo-Installer
- 版本: 1.3.6 — https://github.com/Huntereb/Awoo-Installer/releases/tag/1.3.6
- 文件: Awoo-Installer.zip
- 下载: https://github.com/Huntereb/Awoo-Installer/releases/download/1.3.6/Awoo-Installer.zip
- sha256: b40c139d1a7eb30bdd2c8b6fe1884f2691dc51a7b73c7c1cbe594bf898f583a3
- 安装: 解压到 SD 卡根目录

## dbi

- 用途: 多功能管理工具:安装游戏、文件管理、数据管理,以及通过 USB/网络和电脑传输文件。这里用的是 DBIPatcher 发布的 DBI.nro,必须和下面的中文翻译文件配套。
- 仓库: https://github.com/rashevskyv/DBIPatcher
- 版本: 921 — https://github.com/rashevskyv/DBIPatcher/releases/tag/921
- 文件: DBI.nro
- 下载: https://github.com/rashevskyv/DBIPatcher/releases/download/921/DBI.nro
- sha256: c600be16cc4835129ed28d441e2cfc56a5dbdbe208f2117c4254dd07a041a3ae
- 安装: 单文件 → switch/DBI/DBI.nro
- 备注: 翻译文件只兼容同一个发布版里的 DBI.nro,所以 DBI.nro 也取自 DBIPatcher,不再用 rashevskyv/dbi。升级时 dbi 与 dbi-translation-zhcn 的 tag 必须同时改。

## dbi-translation-zhcn

- 用途: DBI 的简体中文翻译文件(AI 生成的翻译)。放在 DBI.nro 同目录,文件名必须是 translation.bin,因此安装时从 translation_zhcn.bin 改名。需要繁体可把 asset 改成 translation_zhtw.bin。
- 仓库: https://github.com/rashevskyv/DBIPatcher
- 版本: 921 — https://github.com/rashevskyv/DBIPatcher/releases/tag/921
- 文件: translation_zhcn.bin
- 下载: https://github.com/rashevskyv/DBIPatcher/releases/download/921/translation_zhcn.bin
- sha256: 2a0710e696ae72cc0f8fce211bab038628a3a8d413c50a26288b5ad4983ff98e
- 安装: 单文件 → switch/DBI/translation.bin
- 备注: 只兼容同一发布版的 DBI.nro,tag 要与 dbi 组件保持一致。

## jksv

- 用途: 存档备份与恢复工具,把游戏存档导出到 SD 卡,也能还原。
- 仓库: https://github.com/J-D-K/JKSV
- 版本: 12/02/2025 — https://github.com/J-D-K/JKSV/releases/tag/12%2F02%2F2025
- 文件: JKSV.nro
- 下载: https://github.com/J-D-K/JKSV/releases/download/12%2F02%2F2025/JKSV.nro
- sha256: a2b7f6372a4b81f3c3194aa6f96f2824bdea853b9a8ebf8c4a008d0d865a0cbf
- 安装: 单文件 → switch/JKSV/JKSV.nro
- 备注: tag 含斜杠(12/02/2025),所以用 latest

## lockpick-rcm-pro

- 用途: hekate 里的 payload(小工具):从你自己的主机提取密钥(prod.keys、title.keys),供电脑端工具使用;同时会自动备份 PRODINFO 到 SD 卡的 /backup/ 下。
- 仓库: https://github.com/sthetix/Lockpick_RCM_Pro
- 版本: 2.2.0 — https://github.com/sthetix/Lockpick_RCM_Pro/releases/tag/2.2.0
- 文件: Lockpick_RCM_Pro-2.2.0.zip
- 下载: https://github.com/sthetix/Lockpick_RCM_Pro/releases/download/2.2.0/Lockpick_RCM_Pro-2.2.0.zip
- sha256: 41011c1d018ca359dca6bd52b460cf5e52fb38d574b028958b876967cb13f577
- 安装: 解压到 SD 卡根目录
- 备注: 第三方分支,未审计源码。来历:shchmue/Lockpick_RCM(已被 GitHub 因法律原因屏蔽,HTTP 451)→ THZoria/Lockpick_RCMaster → sthetix/Lockpick_RCM_Pro。zip 内为 bootloader/payloads/Lockpick_RCM_Pro.bin 和 config/lockpick_rcm_pro/config.ini。

## tegraexplorer

- 用途: hekate 里的 payload(小工具):不进系统就能浏览和修改 SD 卡、NAND 里的文件,还支持脚本。
- 仓库: https://github.com/suchmememanyskill/TegraExplorer
- 版本: 4.2.0 — https://github.com/suchmememanyskill/TegraExplorer/releases/tag/4.2.0
- 文件: TegraExplorer.bin
- 下载: https://github.com/suchmememanyskill/TegraExplorer/releases/download/4.2.0/TegraExplorer.bin
- sha256: d41481cfee1f719c68e95fd2bd9a49360e4111721763faae986ec79878fce0ca
- 安装: 单文件 → bootloader/payloads/TegraExplorer.bin

## commonproblemresolver

- 用途: hekate 里的 payload(小工具):用来排查和修复常见的启动/文件问题。
- 仓库: https://github.com/zdm65477730/CommonProblemResolver
- 版本: 0.3.4 — https://github.com/zdm65477730/CommonProblemResolver/releases/tag/0.3.4
- 文件: CommonProblemResolver.bin
- 下载: https://github.com/zdm65477730/CommonProblemResolver/releases/download/0.3.4/CommonProblemResolver.bin
- sha256: 43d110d7d8b31c5f29aff3c21df278669a1b72a68df6fec920899d05ef81ef48
- 安装: 单文件 → bootloader/payloads/CommonProblemResolver.bin

## sphaira

- 用途: 自制软件菜单,作为 switch/sphaira/ 下的一个应用启动,不替换自带的 hbmenu。
- 仓库: https://github.com/NaGaa95/sphaira
- 版本: 1.1.4 — https://github.com/NaGaa95/sphaira/releases/tag/1.1.4
- 文件: sphaira.zip
- 下载: https://github.com/NaGaa95/sphaira/releases/download/1.1.4/sphaira.zip
- sha256: 1f136a006a60877e5cbf08fe787548ca2c4c980e3cd77fda2b58526fb3c5b528
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"copy":"hbmenu.nro","to":"switch/hbmenu.nro"} ; {"copy":"switch/sphaira/sphaira.nro","to":"hbmenu.nro"}
- 备注: 原仓库 ITotalJustice/sphaira 已被其所有者转移到 NaGaa95/sphaira(ITotalJustice 账号仍存在,README 与 wiki 仍指向旧地址,提交历史完整、仍在活跃更新)。是否为原作者自愿交接未能证实,可到 README 里 GBAtemp 帖或 Discord 核实;二进制未审计。 并让 Sphaira 接管相册入口:先把大气层自带的官方 hbmenu.nro 备份为 switch/hbmenu.nro,再把 sphaira.nro 复制成根目录 hbmenu.nro(效果等同 Sphaira 自带的“Replace hbmenu on exit”开关,备份位置也一致,所以关掉该开关时能还原)。此组件必须排在 atmosphere 之后。想改回官方 hbmenu,删掉这两条 post 即可。

## missioncontrol

- 用途: 让第三方蓝牙手柄(如 Xbox、PlayStation 系列等)能通过蓝牙连接到 Switch,具体支持的型号以项目说明为准。系统模块 + 蓝牙/HID 补丁。
- 仓库: https://github.com/ndeadly/MissionControl
- 版本: v0.16.2 — https://github.com/ndeadly/MissionControl/releases/tag/v0.16.2
- 文件: MissionControl-0.16.2-master-ae377e66.zip
- 下载: https://github.com/ndeadly/MissionControl/releases/download/v0.16.2/MissionControl-0.16.2-master-ae377e66.zip
- sha256: b36fe8478bd498a69915ed293f5f3a008b6ee3397e1f365867e6153a8e8d41a9
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/010000000000bd00/flags/boot2.flag"}
- 备注: zip 里带 atmosphere/exefs_patches 下的 bluetooth_patches、btm_patches、hid_patches,正是参考包里那三个补丁目录的来源(参考包只有补丁、没有系统模块本体 010000000000bd00)。需实机验证与固件 23.0.1 的兼容性。

## nx-activity-log

- 用途: 查看游戏游玩记录(游玩时长、启动次数等)的应用。
- 仓库: https://github.com/zdm65477730/NX-Activity-Log
- 版本: v1.6.0 — https://github.com/zdm65477730/NX-Activity-Log/releases/tag/v1.6.0
- 文件: NX-Activity-Log.nro
- 下载: https://github.com/zdm65477730/NX-Activity-Log/releases/download/v1.6.0/NX-Activity-Log.nro
- sha256: c04a84744535fc483222593771a8781cef564314a1766e754821b0c69919eea4
- 安装: 单文件 → switch/NX-Activity-Log/NX-Activity-Log.nro
- 备注: 仓库来历(是否为 tallbl0nde/NX-Activity-Log 的分支)未核实,二进制未审计。安装路径 switch/NX-Activity-Log/ 是按常规约定,未在真机上确认。

## sys-con

- 用途: 有线手柄/USB 手柄驱动:把插在底座或转接头上的 USB 手柄(Xbox 360/One、PS 系列、部分第三方手柄等)当作 Switch 手柄用。含系统模块、配置程序 switch/sys-con.nro 和 config/sys-con/config.ini。
- 仓库: https://github.com/o0Zz/sys-con
- 版本: 2.1.3 — https://github.com/o0Zz/sys-con/releases/tag/2.1.3
- 文件: sys-con-2.1.3.zip
- 下载: https://github.com/o0Zz/sys-con/releases/download/2.1.3/sys-con-2.1.3.zip
- sha256: 399cee1adcd04e6d18c3c1794ae6c56ff381cc06a049e2c09232f26f6f41298f
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/690000000000000D/flags/boot2.flag"}
- 备注: o0Zz 是 cathery/sys-con(2.0 之前)的后继维护分支,是否为原作者交接未核实,二进制未审计。酸菜鱼包里的是更旧的一版(系统模块 185 KB,这里 211 KB),不是同一份。按你定的开机自启策略改为手动:需要时在 ovl-sysmodules 里打开(无需重启)。想开机自启:删掉下面的 rm 并把 690000000000000D 加进 boot2_flags。

## emuiibo

- 用途: amiibo 模拟器:用保存的虚拟 amiibo 数据代替实体 amiibo 刷游戏。含系统模块、overlay 和 /emuiibo/ 数据目录。
- 仓库: https://github.com/XorTroll/emuiibo
- 版本: 1.1.3 — https://github.com/XorTroll/emuiibo/releases/tag/1.1.3
- 文件: emuiibo.zip
- 下载: https://github.com/XorTroll/emuiibo/releases/download/1.1.3/emuiibo.zip
- sha256: 0153a9a53cbfc2c59f7ed19a2bdf04a637f1def21e6243fab2b4a6c88209e0de
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/0100000000000352/flags/boot2.flag"}
- 备注: zip 外层多套了一层 SdOut/,用 strip 去掉。发布页另有 emuiigen.jar(电脑端生成工具),不在包内。

## ldn-mitm

- 整合包版本: ldn-mitm
- 用途: 让本地联机游戏改走局域网/网络联机(通常配合 switch-lan-play 使用)。含系统模块、配置 overlay 和配置应用。
- 仓库: https://github.com/DefenderOfHyrule/ldn_mitm
- 版本: v1.22.3 — https://github.com/DefenderOfHyrule/ldn_mitm/releases/tag/v1.22.3
- 文件: ldn_mitm.zip
- 下载: https://github.com/DefenderOfHyrule/ldn_mitm/releases/download/v1.22.3/ldn_mitm.zip
- sha256: 620b183577f718092fe25feb68b81acd0d6bcc0a2e90c5ea3bdc64cf65806f68
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/4200000000000010/flags/boot2.flag"}
- 备注: 选 DefenderOfHyrule 分支而非原版 spacemeowx2:其 README 版本表写明 ldn_mitm 1.22.2 对应 Atmosphere 1.12.2(与本包一致),原版最新 1.25.1 只对应 AMS 1.11.1。升级大气层时需同步核对版本表。

## roomcircuit

- 整合包版本: roomcircuit
- 用途: 让支持本地无线联机的 Switch 游戏通过 RoomCircuit 联机。
- 仓库: https://github.com/SEc-123/Roomcircuit_lanywhere-selfhost
- 版本: v0.9.24 — https://github.com/SEc-123/Roomcircuit_lanywhere-selfhost/releases/tag/v0.9.24
- 文件: switch-online-integration.zip
- 下载: https://github.com/SEc-123/Roomcircuit_lanywhere-selfhost/releases/download/v0.9.24/switch-online-integration.zip
- sha256: ebbb469524242e8b5c9e2347b7e71d2e1918ff7484d9c109bac61065a1064287
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/4200000000000010/flags/boot2.flag"}
- 备注: 官方集成包。与 ldn_mitm 使用同一个系统模块目录，分别打包；默认手动启用。

## sysdvr

- 用途: 把 Switch 的画面和声音通过 USB 或网络传到电脑/手机(需要另装对应客户端)。这里装的是 Switch 端:系统模块 + SysDVR-conf 配置应用。
- 仓库: https://github.com/exelix11/SysDVR
- 版本: v6.3 — https://github.com/exelix11/SysDVR/releases/tag/v6.3
- 文件: SysDVR.zip
- 下载: https://github.com/exelix11/SysDVR/releases/download/v6.3/SysDVR.zip
- sha256: d86b0d5c88b8882d52d477b6a0892bb406b5999d0bb61e2888ec5beb2428db6f
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/00FF0000A53BB665/flags/boot2.flag"}
- 备注: 选完整版 SysDVR.zip(而非 SysDVR-USB-Only.zip)。发布页的各平台客户端不在包内。Ultrahand 里预登记的 SysDVR.ovl 这个版本没有对应 overlay,用 switch/SysDVR-conf.nro 配置。

## reversenx-rt

- 用途: 强制让游戏按掌机模式或底座模式运行(比如掌机下用底座的分辨率),常与 sys-clk 配合。
- 仓库: https://github.com/masagrator/ReverseNX-RT
- 版本: 2.2.1 — https://github.com/masagrator/ReverseNX-RT/releases/tag/2.2.1
- 文件: ReverseNX-RT-ovl.ovl
- 下载: https://github.com/masagrator/ReverseNX-RT/releases/download/2.2.1/ReverseNX-RT-ovl.ovl
- sha256: 13a77b5ce56df8946cd7d543df51d87b5b3a40f19e484bc02bf4a1184d642a85
- 安装: 单文件 → switch/.overlays/ReverseNX-RT.ovl
- 备注: 依赖 SaltyNX 1.4.3+(本包有 2.1.4)和 Tesla 环境(Ultrahand 提供)。文件名按 Ultrahand 已登记的 ReverseNX-RT.ovl 命名,会显示为"底座模式"。

## wiliwili

- 用途: 哔哩哔哩的第三方客户端(Switch 版),可以在主机上看 B 站视频。
- 仓库: https://github.com/xfangfang/wiliwili
- 版本: v1.6.0 — https://github.com/xfangfang/wiliwili/releases/tag/v1.6.0
- 文件: wiliwili-NintendoSwitch.zip
- 下载: https://github.com/xfangfang/wiliwili/releases/download/v1.6.0/wiliwili-NintendoSwitch.zip
- sha256: 70e5165e3d2224641aed330c8a3a0094203d0e3551aca34e09b27b072827b087
- 安装: 解压到 SD 卡根目录
- 备注: zip 里是 wiliwili/wiliwili.nro,用 zipfile 只取这一个文件(zip 里的说明文件不带)。参考包里的 wiliwili.nro 与 v1.6.0 大小相同但内容不同(约 70% 字节不同),应是不同版本的构建。

## edizon-app

- 用途: 金手指(作弊码)管理与搜索应用;与 edizon-overlay 配套使用。
- 仓库: https://github.com/tomvita/EdiZon-SE
- 版本: 3.8.37a — https://github.com/tomvita/EdiZon-SE/releases/tag/3.8.37a
- 文件: edizon.zip
- 下载: https://github.com/tomvita/EdiZon-SE/releases/download/3.8.37a/edizon.zip
- sha256: 6558c51561f685c53c7673a618465d1aa17df33b77eeabf819ab8d2cf10cbced
- 安装: 解压到 SD 卡根目录
- 备注: tomvita 原版。3.8.37a 是为兼容 Atmosphere 1.10.0+ 重新编译的版本(发布说明)。用户指定此仓库。只取 edizon.zip 里的 EdiZon.nro;该 zip 还捆绑了 Breeze、sys-ftpd-10k 配置、reboot_to_hekate.nro 和两个额外系统模块(420000000000000F、420000000000012B),这里不装。发布页另有 EdiZon_alt.zip(去掉 dmnt title id 检查的特殊版,作者说不需要就忽略),未选用。界面基本是英文:我数过,参考包里的 EdiZon.nro 有 688 个中文片段,此版本几乎没有。

## nxthemes-installer

- 用途: 主题安装工具,把主题安装到 HOME 菜单。
- 仓库: https://github.com/exelix11/SwitchThemeInjector
- 版本: nxt-3.0.2 — https://github.com/exelix11/SwitchThemeInjector/releases/tag/nxt-3.0.2
- 文件: NXThemesInstaller.nro
- 下载: https://github.com/exelix11/SwitchThemeInjector/releases/download/nxt-3.0.2/NXThemesInstaller.nro
- sha256: 36ac0fac5477e08a176b2f155b8b3c170c1291004d943541348599bae8cf97a1
- 安装: 单文件 → switch/NXThemesInstaller/NXThemesInstaller.nro
- 备注: 参考包里的版本更旧(8.2MB),这里是 2026-09 的 nxt-3.0.2(10.5MB)。

## linkalho

- 用途: 离线关联 NNID 账号的工具:关联或取消关联已有账号而不丢存档,操作时会自动备份到 /switch/linkalho/backups(据 GameBrew 的描述,我没有逐项核对)。
- 仓库: https://github.com/impeeza/linkalho
- 版本: v2.0.2 — https://github.com/impeeza/linkalho/releases/tag/v2.0.2
- 文件: linkalho-v2.0.2.zip
- 下载: https://github.com/impeeza/linkalho/releases/download/v2.0.2/linkalho-v2.0.2.zip
- sha256: 79463930b9973c1bf3bb23ef22a2dc5d0fa55daf940b1964dcae67839c749bfa
- 安装: 解压到 SD 卡根目录
- 备注: 原作者仓库 rdmrocha/linkalho 现在在 GitHub 上返回 404,这里用的是 impeeza 的仓库(impeeza 也是 sys-patch 的作者)。两者的关系我没能证实,二进制未审计。据 GameBrew:"重启到 payload"在 Mariko 主机上不可用。

## tencent-switcher-gui

- 用途: 国行(腾讯版)主机专用:在腾讯模式与国际模式之间切换,不用改 prodinfo。非国行主机用不上。
- 仓库: https://github.com/CaiMiao/Tencent-switcher-GUI
- 版本: 0.1.1 — https://github.com/CaiMiao/Tencent-switcher-GUI/releases/tag/0.1.1
- 文件: tencent-switcher-gui.nro
- 下载: https://github.com/CaiMiao/Tencent-switcher-GUI/releases/download/0.1.1/tencent-switcher-gui.nro
- sha256: c3b8a02d3d523a9b07b75873d7f7a9988c55fca0768e2a91d3cc4ac737d1b5ce
- 安装: 单文件 → switch/tencent-switcher-gui.nro
- 备注: 已核实:发布版 0.1.1 与参考包里的文件 md5 完全一致。据 GameBrew:该工具可解除国行的 eShop 与界面区域限制,但联网仍有较大风险。

## nsp-forwarder

- 用途: 在主机上生成并安装 NSP 转发器(NSP→NRO forwarder),让自制软件以 HOME 菜单图标的形式出现并直接启动(README 标题:Generate and Install NSP to NRO forwarders on your Switch)。
- 仓库: https://github.com/TooTallNate/switch-nsp-forwarder
- 版本: 0.0.8 — https://github.com/TooTallNate/switch-nsp-forwarder/releases/tag/0.0.8
- 文件: nsp-forwarder.nro
- 下载: https://github.com/TooTallNate/switch-nsp-forwarder/releases/download/0.0.8/nsp-forwarder.nro
- sha256: c668d6cf665ec8f38faf6288d7767df2ca3796bb0502ac25a5ae20eeecd4bdb5
- 安装: 单文件 → switch/nsp-forwarder/nsp-forwarder.nro
- 备注: 发布页还有 nsp-forwarder.nsp(应用自身的安装包形式),包内不带,只装 .nro。装转发器 NSP 需要系统放行未签名的 NSP,本包由 sys-patch 的 [es] 补丁提供(config.ini 里已开启)。安装路径 switch/nsp-forwarder/ 是按常规约定,未在真机确认。作者 TooTallNate(nx.js 作者),二进制未审计。

## fizeau

- 用途: 屏幕色彩调节:调色温、饱和度、色相,单独校正颜色通道,调对比度、伽马、亮度,可按日出日落定时自动切换,还能调暗屏幕。原理是利用 GPU 自带的颜色管理单元(CMU)。含系统模块、应用、overlay 和配置。
- 仓库: https://github.com/averne/Fizeau
- 版本: v2.8.3 — https://github.com/averne/Fizeau/releases/tag/v2.8.3
- 文件: Fizeau-2.8.3-5bf3f0d.zip
- 下载: https://github.com/averne/Fizeau/releases/download/v2.8.3/Fizeau-2.8.3-5bf3f0d.zip
- sha256: 65145e8d6137a9921edf4d79b0bc3a4f6dda9069ff8794642e00377e33fc9652
- 安装: 解压到 SD 卡根目录
- 解压后处理: {"rm":"atmosphere/contents/0100000000000F12/flags/boot2.flag"}
- 备注: zip 带 atmosphere/exefs_patches/nvnflinger_cmu(28 个补丁),正是参考包里那 27 个补丁的来源(参考包只有补丁、没有本体)。Ultrahand 里已预登记 Fizeau.ovl 为"色彩调节"。其 README 写明只支持最新版大气层,与 AMS 1.12.2 的兼容性未核实。有用户反馈旧版本在熄屏或重启后需重新打开 overlay 才生效(搜索结果标题,未核实是否仍存在)。 2026-11-15 上游重传了同名 zip:内容套了一层 Fizeau-2.8.3-5bf3f0d/(用 strip 去掉),并多 1 个 nvnflinger_cmu 补丁;程序文件逐字节不变。升级 tag 时 strip 目录名要一起改。

## nextendo(已禁用)

- 用途: Nextendo(Prelude):让主机连接第三方私服(Nextendo 网络)而不是任天堂官方服务器。在应用里切换 Nextendo 模式 / Nintendo 模式;切到 Nextendo 模式时它才会改动 SD 卡(hosts、系统补丁、DNS 系统模块等),切回 Nintendo 模式会撤销。
- 仓库: https://git.nextendo.network/NextendoNetwork/Prelude-Nextendo
- 版本: v5.0.2 — https://git.nextendo.network/NextendoNetwork/Prelude-Nextendo/releases/tag/v5.0.2
- 文件: nextendo.nro
- 下载: https://git.nextendo.network/NextendoNetwork/Prelude-Nextendo/releases/download/v5.0.2/nextendo.nro
- sha256: 1403200c36529ca4ef67fe2393dfaf00eb6da9872a2e24b4011c161c56ce5a9f
- 安装: 单文件 → switch/nextendo.nro
- 备注: 托管在项目自己的 Forgejo 服务器(git.nextendo.network),不在 GitHub(旧版应用内更新已连不上 GitHub)。25MB,第三方二进制,未审计。Nextendo 模式会: 改写 atmosphere/hosts/*.txt(先备份为 .bak)、改 atmosphere/config/system_settings.ini、装 DNS 系统模块(4200000000000666,开机自启)、装“关闭证书校验”补丁(系统 ssl 与浏览器)。从其内嵌域名看会涉及 accounts.nintendo.com / baas.nintendo.com,所以 Nextendo 模式下不要登录真实的任天堂账号。以上为对二进制字符串的推断,未实测。

## hb-appstore

- 用途: 自制软件商店(Homebrew App Store):在主机上联网浏览、下载、更新自制软件。
- 仓库: https://github.com/fortheusers/hb-appstore
- 版本: v2.3.2 — https://github.com/fortheusers/hb-appstore/releases/tag/v2.3.2
- 文件: switch-extracttosd.zip
- 下载: https://github.com/fortheusers/hb-appstore/releases/download/v2.3.2/switch-extracttosd.zip
- sha256: cce5b9447fa2b28bb67904cc6477d5fa21adce814b0d2e74558ea64fb3f53f7f
- 安装: 解压到 SD 卡根目录
- 备注: 用官方 Switch 解压包,会放到 switch/appstore/(含 .get/repos.json 软件源列表和背景音乐)。v2.3.2 发布于 2023-03,较旧,是否仍能正常联网取包未实测。SwitchScript 里的“黑商店”只是它给这个工具起的叫法。

## switch-90dns-tester

- 用途: 检测 90DNS 屏蔽是否生效:测试主机能不能连上任天堂服务器。屏蔽生效 = 连不上。用来验证 atmosphere/hosts 里的屏蔽规则。
- 仓库: https://github.com/meganukebmp/Switch_90DNS_tester
- 版本: v1.1.0 — https://github.com/meganukebmp/Switch_90DNS_tester/releases/tag/v1.1.0
- 文件: Switch_90DNS_tester.nro
- 下载: https://github.com/meganukebmp/Switch_90DNS_tester/releases/download/v1.1.0/Switch_90DNS_tester.nro
- sha256: 0ce5c67e93983f14161148b8796726ebf6b4f86ffb77b49b842fe017c7e5fd14
- 安装: 单文件 → switch/Switch_90DNS_tester/Switch_90DNS_tester.nro
- 备注: 注意:进入 Nextendo 模式后 hosts 会被它改写,此时测试结果不代表原来的屏蔽状态。

## switch-time

- 用途: 修改主机系统时间/时区(EmuNAND 与 SysNAND 时钟可分别设置),也能手动对时。
- 仓库: https://github.com/3096/switch-time
- 版本: 0.1.6 — https://github.com/3096/switch-time/releases/tag/0.1.6
- 文件: switch-time.nro
- 下载: https://github.com/3096/switch-time/releases/download/0.1.6/switch-time.nro
- sha256: e8f19340411af6d2b6808d0ce534b346599b785132490e9f09a5f7e6eeb0a742
- 安装: 单文件 → switch/switch-time.nro

## safe-reboot-shutdown

- 用途: 按 L 关机、按 R 重启的小工具,比长按电源键安全。
- 仓库: https://github.com/dezem/Safe_Reboot_Shutdown
- 版本: 1.2 — https://github.com/dezem/Safe_Reboot_Shutdown/releases/tag/1.2
- 文件: Safe_Reboot_Shutdown.zip
- 下载: https://github.com/dezem/Safe_Reboot_Shutdown/releases/download/1.2/Safe_Reboot_Shutdown.zip
- sha256: 30ad2116b6882bc77fc2a7fb500e5481c1eb178d4b5aee04d98d603b6f3f6a65
- 安装: 解压到 SD 卡根目录
- 备注: 上游仓库已归档(2023-05 之后不再更新),版本固定为 1.2(2022-10);二进制未审计。你原包里的同名 nro 大小不同(185 KB,上游 277 KB),不是逐字节同一份,来源未知。

## simplemoddownloader

- 用途: 在主机上直接下载并安装游戏 Mod(据其说明来源是 GameBanana),Mod 通过 LayeredFS 放进 atmosphere/contents/。
- 仓库: https://github.com/PoloNX/SimpleModDownloader
- 版本: 2.3.0 — https://github.com/PoloNX/SimpleModDownloader/releases/tag/2.3.0
- 文件: SimpleModDownloader.nro
- 下载: https://github.com/PoloNX/SimpleModDownloader/releases/download/2.3.0/SimpleModDownloader.nro
- sha256: d43076f965245b7f657bf424704485dd68597127aafa4e0c4e07f1b5982bc199
- 安装: 单文件 → switch/SimpleModDownloader/SimpleModDownloader.nro

## moonlight

- 用途: Moonlight 客户端:把电脑上的游戏串流到 Switch 上玩(电脑端需要 NVIDIA GameStream 或 Sunshine 之类的串流服务)。
- 仓库: https://github.com/XITRIX/Moonlight-Switch
- 版本: v1.5.0 — https://github.com/XITRIX/Moonlight-Switch/releases/tag/v1.5.0
- 文件: Moonlight-Switch.nro
- 下载: https://github.com/XITRIX/Moonlight-Switch/releases/download/v1.5.0/Moonlight-Switch.nro
- sha256: 594167a17b587d3bf828ea3477afbe71c114b4ef5d25940ea4ca831788d0af69
- 安装: 单文件 → switch/Moonlight/Moonlight-Switch.nro

## switchfin

- 用途: Jellyfin 媒体库客户端:播放你自建的 Jellyfin 服务器上的影音。
- 仓库: https://github.com/dragonflylee/switchfin
- 版本: 1.0.1 — https://github.com/dragonflylee/switchfin/releases/tag/1.0.1
- 文件: Switchfin.nro
- 下载: https://github.com/dragonflylee/switchfin/releases/download/1.0.1/Switchfin.nro
- sha256: 80d59ed864092a9ebcb152dc770111bc6f598f2bb920d3cac81209a68ed9eb81
- 安装: 单文件 → switch/Switchfin/Switchfin.nro

## quickntp

- 用途: 时间同步浮窗:用网络对时校准系统时间。你的 hosts 屏蔽了任天堂服务器,主机无法自动校时,时间可能慢慢走偏。
- 仓库: https://github.com/zdm65477730/QuickNTP
- 版本: 1.6.0 — https://github.com/zdm65477730/QuickNTP/releases/tag/1.6.0
- 文件: QuickNTP.zip
- 下载: https://github.com/zdm65477730/QuickNTP/releases/download/1.6.0/QuickNTP.zip
- sha256: 1ae65b3e2889f3472d3a65c69ce8ec9e7d7f5a6fde753b75748fb144a7f84649
- 安装: 解压到 SD 卡根目录
- 备注: 选了 zdm65477730 的构建而不是上游 nedex/QuickNTP:它带 zh-Hans 中文语言文件,配置路径是 config/QuickNTP/config.ini;上游(同为 1.6.0)没有中文,配置是 config/quickntp.ini,两者的 .ovl 文件内容不同,差异原因未核实。想换回上游,改 repo 为 nedex/QuickNTP、asset 为 ^quickntp-.*\.zip$。

## simplemodmanager

- 用途: Mod 管理器:管理放在 SD 卡 /mods/ 下的游戏 Mod(LayeredFS),按预设一键启用或停用。用法:Mod 按 /mods/<游戏名>/<Mod名>/<与 atmosphere 目录一致的结构> 放置。
- 仓库: https://github.com/nadrino/SimpleModManager
- 版本: 2.1.4 — https://github.com/nadrino/SimpleModManager/releases/tag/2.1.4
- 文件: SimpleModManager.nro
- 下载: https://github.com/nadrino/SimpleModManager/releases/download/2.1.4/SimpleModManager.nro
- sha256: 50031babc9fa28da497f2f18751fc0ae6abe1a17db5ae722bff47fda53c13349
- 安装: 单文件 → switch/SimpleModManager/SimpleModManager.nro
- 备注: 只装 nro。上游 2.1.0 起的发布已不再带 Tesla 叠加层(旧版 1.6.0~2.0.4 才有 SimpleModManagerOverlay.ovl),也没有装 SimpleModManagerConsole.nro。需要自己在 SD 卡根目录建 /mods/ 文件夹。参考包里的 Ultrahand 配置有一条 SimpleModManagerOverlay.ovl(“MOD管理”)是遗留项,对应的 .ovl 并不存在。与 SimpleModDownloader(PoloNX,负责下载 Mod)是不同的工具。

## hacbrewpacklz

- 用途: 压缩已安装的 Switch 游戏或游戏文件,使用 LZ4 减少存储占用。
- 仓库: https://gitlab.com/ismaellozanoperezserrano/hacbrewpacklz
- 版本: v1.5.7 — https://gitlab.com/ismaellozanoperezserrano/hacbrewpacklz/-/releases/v1.5.7
- 文件: hacBrewPackLZ.nro
- 下载: https://gitlab.com/ismaellozanoperezserrano/hacbrewpacklz/-/releases/v1.5.7/downloads/hacBrewPackLZ.nro
- sha256: bab445ab6d82e36ca4da5f512876d795bcb0fbf34728ff1b528ca9f2492bc01f
- 安装: 单文件 → switch/hacBrewPackLZ.nro
- 备注: 官方 Switch 版本;未实机验证。压缩游戏及后续更新前请参阅上游说明并备份原始游戏文件。

