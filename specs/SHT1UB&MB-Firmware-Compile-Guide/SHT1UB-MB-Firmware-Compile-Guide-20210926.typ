// ============================================================
// SHT1MB / SHT1UB 固件编译指南
// 编译：typst compile --root . --font-path fonts \
//   specs/SHT1UB&MB-Firmware-Compile-Guide/SHT1UB-MB-Firmware-Compile-Guide-20210926.typ
// ============================================================
#import "../../lib.typ": *

#let COMPANY = "无锡星汉电子技术有限公司"
#let PRODUCT = "SHT1MB / SHT1UB"
#let DOC_TYPE = "固件编译指南"
#let DOC_NO  = "SHT1MB/UB-Firmware-Compile-Guide"
#let FW_VER  = "OpenWrt r46550"
#let DOC_VER = "Rev 1.4"
#let ASSET   = "/specs/SHT1UB&MB-Firmware-Compile-Guide/assets/"
#let shot(file, caption, max-height: 168pt) = plate-fig(
  ASSET + file,
  caption,
  max-height: max-height,
)
#let cmd(body) = raw(block: true, lang: "bash", body)

#cover(
  company: COMPANY,
  doc-type: DOC_TYPE,
  product: PRODUCT,
  subtitle: [基于 OpenWrt r46550 的固件编译与串口升级],
  doc-no: DOC_NO,
  hw-version: FW_VER,
  hw-label: "固件基线",
  doc-version: DOC_VER,
  date: "2021-09-26",
  summary: [
    本文档给出 *#PRODUCT* 系列产品的通用固件编译步骤，以及通过调试串口更新固件的方法。
    SHT1UB 使用 Qualcomm Atheros AP147 配置，SHT1MB 使用 Atheros DB120 配置。
  ],
)

#show: body => setup-clean(
  company: COMPANY,
  doc-type: DOC_TYPE,
  product: PRODUCT,
  version: DOC_VER,
  body,
)

#pagebreak()

= 修订记录

#tbl(
  ("版本", "日期", "变更说明", "作者"),
  cols: col-4,
  [1.0], [2021-09-26], [初始版本], [Ton],
)

#pagebreak()

= 概述

本文档给出 *#PRODUCT* 系列产品的通用固件编译指导，并给出通过调试串口更新固件的方法。

固件版本基于 *OpenWrt r46550*。两款产品使用同一套源码，区别仅在 Target Profile：

#spec-tbl(
  [SHT1UB], [Qualcomm Atheros AP147 reference board],
  [SHT1MB], [Atheros DB120 reference board],
)

= 适用人群

本文档适用于具备一定 Linux 软件开发基础的正式用户。

#pagebreak()

= 编译环境搭建

== 安装操作系统

推荐使用 *Ubuntu 14.04.3 LTS*。操作系统安装请参照：

#text(font: mono, size: 9pt)[http://www.ubuntu.com/download/desktop/install-ubuntu-desktop]

== 安装编译依赖

#cmd("sudo apt-get install gcc g++ binutils patch bzip2 flex bison make autoconf gettext texinfo unzip sharutils subversion libncurses5-dev ncurses-term zlib1g-dev git gawk libssl-dev")

== 更新系统软件

#cmd("sudo apt-get update")

更新后重新启动。

== 获取 OpenWrt 源码

本文档将源码安装在 `/home/lics/code/` 目录下。切换到当前用户主目录后执行：

#cmd("mkdir code
cd code
git clone https://git.openwrt.org/openwrt.git ers
cd ers
./scripts/feeds update -a
./scripts/feeds install -a
git checkout 367c4188921d77f5edb3dcfd148a59652fbfff37
make menuconfig")

进入 `menuconfig` 后，选择：

*Advanced configuration options (for developers) → Toolchain Options → C library implementation → uClibc*

#shot("toolchain-uclibc.png", [Toolchain Options 中选择 uClibc])

退出并保存后，编辑内核版本：

#cmd("vi target/linux/ar71xx/Makefile")

将 `KERNEL_PATCHVER` 更改为 `3.18`：

#shot("kernel-patchver.png", [将 KERNEL\_PATCHVER 改为 3.18])

保存并退出后，OpenWrt 基本编译环境搭建完毕。

#pagebreak()

= 必要的修改

编辑 `target/linux/ar71xx/image/Makefile`，将 `db120_mtdlayout` 修改为：

#cmd("db120_mtdlayout=mtdparts=spi0.0:256k(u-boot)ro,64k(u-boot-env)ro,14528k(rootfs),1472k(kernel),64k(art),16000k@0x50000(firmware)")

如下图：

#shot("db120-mtdlayout.png", [修改 db120\_mtdlayout 分区表], max-height: 190pt)

#pagebreak()

= SHT1UB 固件生成

切换至 `/home/lics/code/ers` 目录，运行：

#cmd("make menuconfig")

在 OpenWrt Configuration 界面中：

#spec-tbl(
  [Target System], [Atheros AR7xxx/AR9xxx],
  [Target Profile], [Qualcomm Atheros AP147 reference board],
)

#shot("ap147-target-profile.png", [SHT1UB：选择 Qualcomm Atheros AP147])

退出配置界面时，会提示 *Do you wish to save your new configuration?*，请选择 *Yes*：

#shot("ap147-save-config.png", [退出 menuconfig 时保存配置])

然后编译：

#cmd("make V=s -j")

`V=s` 表示输出详细调试信息。首次编译时间较长。当窗口出现以下提示时，表示编译完成：

#cmd("make[2]: Leaving directory `/home/lics/code/ers'
make[1]: Leaving directory `/home/lics/code/ers'")

此时可在 `/home/lics/code/ers/bin/ar71xx-uClibc` 中看到镜像文件：

#shot("ap147-output-images.png", [SHT1UB 编译产物目录], max-height: 150pt)

#note[
  编译过程中部分软件包可能无法直接下载，请自行获取后放入 `dl` 目录。
]

将以下两个文件复制到 Windows 主机（可通过 Samba 共享，配置方法请自行查阅）：

#key-points(
  [`openwrt-ar71xx-generic-ap147-010-kernel.bin`],
  [`openwrt-ar71xx-generic-ap147-010-rootfs-squashfs.bin`],
)

#pagebreak()

= SHT1MB 固件生成

切换至 `/home/lics/code/ers` 目录，运行：

#cmd("make menuconfig")

在 OpenWrt Configuration 界面中：

#spec-tbl(
  [Target System], [Atheros AR7xxx/AR9xxx],
  [Target Profile], [Atheros DB120 reference board],
)

#shot("db120-target-profile.png", [SHT1MB：选择 Atheros DB120])

退出配置界面时，请选择 *Yes* 保存：

#shot("db120-save-config.png", [退出 menuconfig 时保存配置])

然后编译：

#cmd("make V=s -j")

首次编译时间较长。当窗口出现以下提示时，表示编译完成：

#cmd("make[2]: Leaving directory `/home/lics/code/ers'
make[1]: Leaving directory `/home/lics/code/ers'")

此时可在 `/home/lics/code/ers/bin/ar71xx-uClibc` 中看到镜像文件：

#shot("db120-output-images.png", [SHT1MB 编译产物目录], max-height: 150pt)

#note[
  编译过程中部分软件包可能无法直接下载，请自行获取后放入 `dl` 目录。
]

将以下两个文件复制到 Windows 主机：

#key-points(
  [`openwrt-ar71xx-generic-db120-kernel.bin`],
  [`openwrt-ar71xx-generic-db120-rootfs-squashfs.bin`],
)

#pagebreak()

= 使用源代码进行编译

下载源代码，请联系我们获取链接地址。

将 `ers_20170117.tar.gz` 移动至 `/home/lics/code` 目录后执行：

#cmd("tar -zxvf ers_20170117.tar.gz
cd ers
make V=s -j")

当窗口出现以下提示时，表示编译完成：

#cmd("make[2]: Leaving directory `/home/lics/code/ers'
make[1]: Leaving directory `/home/lics/code/ers'")

此时可在 `/home/lics/code/ers/bin/ar71xx-uClibc` 中看到镜像文件。

默认产物为 *SHT1UB* 镜像，将以下两个文件复制到 Windows 主机：

#key-points(
  [`openwrt-ar71xx-generic-ap147-010-kernel.bin`],
  [`openwrt-ar71xx-generic-ap147-010-rootfs-squashfs.bin`],
)

如需生成 *SHT1MB* 固件，请运行 `make menuconfig`，将 Target System 选择为 *Atheros AR7xxx/AR9xxx*，Target Profile 选择为 *Atheros DB120 reference board*，退出并保存后再编译，然后将以下文件复制到 Windows 主机：

#key-points(
  [`openwrt-ar71xx-generic-db120-kernel.bin`],
  [`openwrt-ar71xx-generic-db120-rootfs-squashfs.bin`],
)

#pagebreak()

= 更新固件

本章给出通过调试串口更新设备固件的方法。

== 准备工作

#key-points(
  [SHT1MB / SHT1UB 设备及天线],
  [24 V PoE 或电源适配器],
  [网线若干],
  [USB 转 TTL 串口调试板 1 块],
  [Windows PC 1 台],
  [TFTPD 软件（http://tftpd32.jounin.net/tftpd32\_download.html）],
  [PuTTY 软件（请自行搜索下载）],
)

妥善连接设备及天线，并按顺序连接 UART 接口与 USB 转 TTL 串口调试板。

*SHT1UB* UART 接口定义：

#spec-tbl(
  [1], [3.3 V],
  [2], [CPU RXD],
  [3], [CPU TXD],
  [4], [GND],
)

*SHT1MB* UART 接口定义：

#spec-tbl(
  [1], [CPU RXD],
  [2], [CPU TXD],
  [3], [GND],
)

== 配置串口

运行 PuTTY，选择 Connection type 中的 *Serial*。Serial line 填写所用 PC 的串口号（可在 Windows 设备管理器中查看），本文档使用 COM4；Speed（波特率）填写 *115200*。点击 *Open* 开始运行：

#shot("putty-serial.png", [PuTTY：Serial / COM4 / 115200], max-height: 200pt)

== 配置 TFTP 服务器

为 PC 增加 `192.168.2.1` 地址。

运行 TFTPD，将 *Current Directory* 设置为第 5 / 6 / 7 章所得固件的目录，本文档中为 `C:\Users\lics\Desktop\ERS`；将 *Server interfaces* 设置为 `192.168.2.1`：

#shot("tftpd-settings.png", [Tftpd64：目录与服务器地址], max-height: 190pt)

点击 *Show Dir* 可查看当前服务器目录文件：

#shot("tftpd-directory.png", [Tftpd64 目录中的 kernel / rootfs 镜像], max-height: 140pt)

请确保 PC 防火墙处于关闭状态。在 Windows 7 中可通过：控制面板 → Windows 防火墙 → 打开或关闭 Windows 防火墙。

== 进入 U-Boot 并烧录

为设备加电。当串口出现 `Hit any key to stop autoboot` 时，敲击 *Esc* 键，输入密码 `zencheer` 进入 u-boot 命令行。此时可通过以下命令检查网络：

#cmd("ping 192.168.2.1")

如果串口出现 `host 192.168.2.1 is alive`，表示网络连接正常。如果出现 `ping failed; host 192.168.2.1 is not alive`，请检查网线连接以及 PC 防火墙是否关闭。

网络正常后，在串口中输入：

#cmd("run lk && run lf")

当串口出现如下信息时，表示固件更新完成：

#shot("putty-upgrade-complete.png", [U-Boot 通过 TFTP 写入 rootfs 完成])˚√

此时输入 `re` 命令重启板卡即可。

#v(1.5em)
#hairline()
#v(0.5em)
#text(size: 8pt, fill: faint)[
  本文档仅作为编译与升级参考。工具链版本、源码提交与镜像文件名以实际工程为准。
  #COMPANY 保留修订本文档的权利。
]
