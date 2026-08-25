// ============================================================
// SHT1MB/UB EFirmware Compile Guide（转换版）
// 编译：typst compile specs/SHT1MB/UB-Firmware-Compile-Guide-20210926/SHT1MB/UB-Firmware-Compile-Guide-20210926.typ
// ============================================================
#import "../../lib.typ": *

#let COMPANY = "无锡星汉电子技术有限公司"
#let PRODUCT = "SHT1MB/UB"
#let DOC_TYPE = "固件编译指南"
#let DOC_NO  = "SHT1MB/UB-Firmware-Compile-Guide"
#let FW_VER  = "SW V1.0"
#let DOC_VER = "Rev A"
#let COMPILE_FLOW_IMAGE = none

#cover(
  company: COMPANY,
  doc-type: DOC_TYPE,
  product: PRODUCT,
  subtitle: [*Firmware 编译指南*],
  doc-no: DOC_NO,
  hw-version: FW_VER,
  hw-label: "固件版本",
  doc-version: DOC_VER,
  date: "2023-09-26",
  summary: [
    本文档适用于 *#PRODUCT* 系列固件编译、配置与产物验证工作，汇总了开发环境要求、编译步骤、关键参数与故障排查要点。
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

= 文档目的

== 适用范围

本指南适用于 *#PRODUCT* 相关固件工程的编译、升级、验证与问题定位，覆盖开发环境准备、源码拉取、构建参数配置、镜像生成、烧录验证等关键环节。

== 编译目标

*#PRODUCT* 目标是保证固件在指定平台与版本上可重复构建，并输出满足工程需求的可烧录镜像文件。所有编译操作应在同一代码分支、同一工具链版本及一致环境变量下执行，以避免产物差异。

== 主要术语

#key-points(
  [源码仓库：项目代码根目录，包含内核、驱动、应用、脚本及配置文件],
  [交叉编译器：用于生成目标平台可执行文件的编译工具链],
  [镜像：可直接烧录到设备的固件文件],
  [烧录：将生成镜像写入设备存储器或 SPI / NAND / eMMC 等介质],
)

#pagebreak()

= 编译环境要求

== 基础环境

#spec-tbl(
  [操作系统], [Ubuntu 18.04 / 20.04 LTS（推荐）],
  [CPU], [x86_64 架构，建议 8 核以上],
  [内存], [16 GB 及以上],
  [磁盘空间], [至少 30 GB 可用空间],
  [网络环境], [可访问代码托管平台及镜像源],
  [开发工具], [git、make、gcc、python3、tar、unzip、patch],
)

== 推荐工具链

#spec-tbl(
  [编译器], [GCC 7.5+ / LLVM 12+（按平台适配）],
  [工具链类型], [交叉编译器 / 平台 SDK],
  [版本控制], [Git 2.20+],
  [脚本语言], [Python 3.8+],
  [构建系统], [Make / CMake / Bazel（依具体工程）],
  [辅助工具], [binutils、mkimage、srec_cat、dfu-util（如适用）],
)

#note[
  对于不同平台，交叉编译器路径、目标架构、编译参数需与 BSP 配置保持一致，否则可能出现链接错误、功能异常或运行时崩溃。
]

== 环境检查

执行下列命令确认工具链与环境正常：

#raw(
  block: true,
  lang: "bash",
  "uname -a\ncat /etc/os-release\nmake --version\ngcc --version\npython3 --version\ngit --version",
)

如果未出现预期版本信息，请先完成交叉工具链安装与环境变量配置。

#pagebreak()

= 源码获取与准备

== 仓库拉取

建议以规范分支方式获取源码：

#raw(
  block: true,
  lang: "bash",
  "git clone <repo-url>\ncd <repo-dir>\ngit checkout <release-branch>\ngit submodule update --init --recursive",
)

== 目录结构说明

#spec-tbl(
  [kernel/], [内核源码与平台补丁],
  [drivers/], [底层驱动与平台适配代码],
  [apps/], [应用层程序],
  [configs/], [构建配置与板级配置],
  [scripts/], [编译、打包、烧录脚本],
  [out/], [输出目录，包含镜像与日志],
  [toolchains/], [交叉编译器与 SDK],
)

== 配置文件准备

在编译前确认以下文件存在且正确：

+ `Makefile` 或顶层构建脚本
+ `configs/*.defconfig` 或板级配置文件
+ `toolchains/` 中的交叉编译器路径
+ `scripts/flash.sh` 或烧录脚本

#pagebreak()

= 编译流程

== 1. 配置目标平台

进入源码目录后，执行目标平台配置命令：

#raw(
  block: true,
  lang: "bash",
  "make clean\nmake <board_name>_defconfig\n# 或者\nsource envsetup.sh\n./configure.sh <platform>",
)

#note[
  若系统中存在多个平台配置，必须确认当前目标板型与所选配置一致，否则生成器件镜像可能无法正常运行。
]

== 2. 调整编译参数

常见参数包括：

#spec-tbl(
  [ARCH], [目标架构，例如 arm / arm64 / x86],
  [CROSS_COMPILE], [交叉编译器前缀],
  [BOARD], [目标板型],
  [CFG], [配置开关 / feature flag],
  [IMAGE_TYPE], [镜像类型，例如: uImage / zImage / rootfs / fullimg],
  [DEBUG], [调试符号开关],
)

可在环境变量或 Makefile 中设置：

#raw(
  block: true,
  lang: "bash",
  "export ARCH=arm\nexport CROSS_COMPILE=arm-linux-gnueabihf-\nexport BOARD=ers_board_v1\nmake -j$(nproc)",
)

== 3. 编译执行

#raw(
  block: true,
  lang: "bash",
  "make -j$(nproc) 2>&1 | tee build.log",
)

编译过程中会生成中间产物和最终镜像，建议保留完整日志，便于后续问题排查。

== 4. 输出检查

编译完成后，产物一般位于：

#spec-tbl(
  [out/], [编译产物总目录],
  [uImage], [内核镜像],
  [rootfs.tar.gz], [根文件系统],
  [`*.bin`], [可烧录 binary 文件],
  [`*.img`], [整包镜像],
)

#if COMPILE_FLOW_IMAGE != none {
  plate-fig(
    COMPILE_FLOW_IMAGE,
    [编译流程示意图],
    max-height: 180pt,
  )
}

#pagebreak()

= 镜像生成与校验

== 产物说明

编译完成后，通常需要确认以下文件已生成：

#spec-tbl(
  [bootloader], [Bootloader 镜像],
  [kernel], [Linux 内核镜像],
  [rootfs], [文件系统镜像],
  [final.bin], [整包可烧录镜像],
  [md5sum / sha256sum], [校验文件],
)

== 校验方式

#raw(
  block: true,
  lang: "bash",
  "ls -lh out/\nmd5sum out/*.img\nsha256sum out/*.img\nfile out/*.img",
)

#note[
  若文件的大小、头信息或校验值异常，应立即回查编译参数、分支版本及平台配置，避免在非目标硬件上进行烧录测试。
]

#pagebreak()

= 烧录与验证

== 一般烧录流程

#raw(
  block: true,
  lang: "bash",
  "./scripts/flash.sh -f out/final.img\n# 或\n./scripts/flash.sh --board <board_name> --image out/final.img",
)

== 验证项

#spec-tbl(
  [启动日志], [确认 Bootloader 和 Kernel 正常启动],
  [网络状态], [检查网口或无线网络是否正常],
  [串口输出], [确保系统日志无异常报错],
  [功能测试], [验证目标功能是否与需求一致],
  [稳定性], [执行基础回归测试并检查异常重启],
)

== 常见注意事项

+ 烧录前请确认目标硬件型号与配置一致
+ 若涉及升级，建议先备份旧镜像
+ 使用同一版本工具链避免编译差异
+ 产物输出目录应保留日志和校验文件

#pagebreak()

= 常见问题与处理

== 编译错误

#spec-tbl(
  [问题现象], [原因], [处理建议],
  [找不到交叉编译器], [环境变量未设置或路径错误], [重新配置 CROSS_COMPILE 并校验 toolchain 路径],
  [Makefile 配置错误], [板型或配置文件不匹配], [确认 defconfig 和 BOARD 参数],
  [链接失败], [库版本或头文件不一致], [检查 SDK、依赖版本和补丁是否正确],
  [内核编译失败], [配置项缺失或代码冲突], [清理编译产物并重新执行配置],
)

#warn[
  在分支切换后，请执行 `make clean` 或删除旧输出目录，避免历史编译中间产物干扰当前构建。
]

== 运行问题

#spec-tbl(
  [问题现象], [可能原因], [建议动作],
  [设备无法启动], [镜像不匹配或烧录失败], [重新校验镜像格式和烧录流程],
  [串口输出异常], [配置项错误或调试接口未启用], [检查 console 配置与 pinmux],
  [网络不可用], [驱动未加载或 DTS 配置不正确], [检查设备树和网络脚本],
  [功能不稳定], [底层问题或性能开销过大], [核对日志并逐步回归测试],
)

#pagebreak()

= 版本记录

#spec-tbl(
  [Rev A], [2021-09-26], [初版发布，汇总编译流程、环境要求和常见问题], [工程团队],
)

#v(1.5em)
#hairline()
#v(0.5em)
#text(size: 8pt, fill: rgb("#949494"))[
  本文档仅作为编译与验证参考，具体版本、平台与手册以实际工程代码及硬件资料为准。
  #COMPANY 保留修订、完善和更新文档的权利。
]
