# Tessera Launcher · 方块启动器

一个用 **WinUI 3（Windows App SDK 1.8）+ .NET 9** 写的 Minecraft 启动器，单机版，
界面全部矢量绘制 + GPU 合成动效，不含任何游戏本体文件。

> **名字的由来**：`tessera` 是镶嵌画里的一小块方砖 —— 一块一块拼成整幅画。
> 正好对上这个启动器的三个事实：方块、磁贴式界面、多实例拼在一起。
> 徽记就是这块方砖：2×2 马赛克，右下角留一格空着，留给你的下一个世界。

同一套代码提供两种形态：**免安装 exe**（`app\MineLauncher.exe`）和
**UWP 应用包**（`uwp\`，MSIX / 包标识 / 开始菜单磁贴，见下文 UWP 小节）。两者共用配置与游戏目录。

宣传片：`promo\tessera-promo.mp4`（39 秒 / 1080p30）。素材是真实运行截图，
版式与动效由 `promo\render.py` 逐帧合成、`promo\audio.py` 生成氛围音，改文案后 `python promo/render.py` 可重出。

图标：`promo\make_icons.py` 生成全套 `Assets\*.png`（44 / 71 / 150 / 310 / 宽磁贴 / 启动画面 / 任务栏
unplated 变体）。六个候选方案在 `promo\icons.py`，跑一次会出带 16/24/32/48 px 效果条的对比图 ——
徽记几何只有一处定义，改一处全套跟着变。

## 功能

| 模块 | 说明 |
| --- | --- |
| 版本库 | 直接读取 Mojang 官方清单（923 个版本，含远古 alpha/beta、8 个愚人节版），搜索、按类型筛选、排序、一键安装/删除/修复 |
| 实例 | 集中管理已安装的版本与模组：改名（只改显示名或真改文件夹）、修复、转为独立、删除；模组可一键启用/禁用/移除。UWP 版已升级为**多实例**（各自独立的存档/模组/配置，共享版本与资源） |
| 安装 | 客户端 jar、依赖库、natives 解压、资源对象、日志配置全流程下载，SHA1 校验，失败自动重试；已存在的文件逐个校验，坏文件自动重下 |
| 启动 | 解析版本 JSON 生成完整 Java 命令行，按版本需求挑选 Java，旧版本配新 Java 会提前拦下并支持一键补装 Java 8 |
| 加载器 | Fabric / Forge / NeoForge / OptiFine 四种，全部走官方安装器无界面安装；装完自动把加载器版本拍平成自包含，再删除已被取代的原版 |
| 模组 | Modrinth 在线搜索（图标来自 Modrinth）、按游戏版本 + 加载器过滤、一键下载到 `mods/`；UWP 版已扩展到**普通模组 / 整合包 / 光影包 / 资源包 / 数据包**五类（见后文） |
| 账户 | 微软（Minecraft 正版）登录，Xbox Live / XSTS / Minecraft 令牌全链路，登录后自动用正版会话启动；支持上传自定义皮肤、切换披风（UWP 版） |
| 崩溃分析 | 游戏异常退出后读日志和 crash-report，判定原因（内存不足 / Java 太旧 / 模组注入失败 / 依赖缺失 / 驱动问题 / JVM 参数），并支持一键禁用可疑模组或修复版本 |
| 设置 | Java 检测/指定/一键下载（8/17/21）、内存分配、游戏目录、下载源、额外 JVM 参数、加载器装完自动清理原版 |

## 快速开始

1. 双击 `app\MineLauncher.exe`（想要应用包形态就跑 `uwp\install.bat`，见下文）。
2. 首次进入点「设置」→ 若提示缺少 Java，点「下载 Java」装一个 JDK（1.20.5+ 需要 21，老版本需要 8）。
3. 到「版本库」挑一个版本点「安装」，等进度走完（首次会下载数百 MB 资源文件）。
4. 回「启动台」，填个玩家名，点「启动游戏」。
5. 想玩模组：「模组」页选中版本 → 选加载器（Fabric / Forge / NeoForge / OptiFine）→ 安装 → 搜索模组 → 安装。

## 加载器与原版清理

四种加载器都调用各自的官方安装器（`--installClient` 无界面模式）。装完后启动器会：

1. 把加载器版本**拍平**成自包含描述：合并父版本的 libraries / arguments，并把原版客户端 jar 复制到自己的目录；
2. 生成一次启动计划，确认 classpath 里没有缺文件；
3. 确认没有别的版本还依赖这个原版，然后才删除原版文件夹。

任何一步不通过就保留原版，因此不会出现「删完就启动不了」的情况。手动在「库」页点「独立」
可以随时把某个版本转成自包含。

NeoForge 的 maven 仓库在国内网络实测不可达，启动器会先把安装器依赖从镜像预下载到
`libraries`，安装器发现本地已有文件就会跳过联网。

## 目录结构

```
D:\minecraftluncher
├─ app\                     ← 可直接运行的发布产物（含 Windows App SDK 运行时，无需额外安装）
│   └─ MineLauncher.exe
├─ data\                    ← 启动器自身数据
│   ├─ config.json          ← 玩家名 / 内存 / Java 路径 / 下载源
│   ├─ logs\                ← 运行日志
│   └─ java\                ← 内置下载的 JDK
├─ game\                    ← 游戏目录（可在设置里改）
│   ├─ versions\            ← 每个版本一个文件夹
│   ├─ libraries\           ← 依赖库
│   ├─ assets\              ← 资源文件
│   └─ mods\                ← 模组
├─ src\MineLauncher\        ← 源码（WinUI 3 项目）
├─ android\                 ← Android 手机端（arm64，.NET 11 for Android）
│   ├─ Tessera.Android\     ← 主工程（Kotlin 外壳 + 共享 C# 服务层）
│   │   ├─ Game\            ← GLauncher / GJava / GHttp 等游戏启动与运行时管理
│   │   └─ jni\             ← libtessera.so 原生桥（dlopen libjvm.so 建 JVM）
│   ├─ build-apk.ps1        ← 正式签名出包（产物落到 dist\android\）
│   └─ tessera.keystore     ← 分发用签名密钥
├─ uwp\                     ← UWP 应用包版（MSIX）的清单、资产、打包与安装脚本
│   ├─ AppxManifest.xml
│   ├─ assets\              ← 磁贴/启动画面/图标（由 tools\make-assets.ps1 生成）
│   ├─ stage\               ← 组装好的包内容，也是开发者模式注册的部署目录
│   ├─ MineLauncher.Uwp.msix
│   └─ build-uwp.bat / install.bat / uninstall.ps1
├─ uwp-native\              ← 真正的 UWP：AppContainer 外壳 + 全信任扩展（见下）
│   ├─ UwpShell\            ← uap10.0 XAML 界面（沙箱）
│   ├─ Helper\              ← 全信任扩展（复用服务层源码）
│   ├─ tools\               ← 构建 / 安装 / 卸载 / 证书脚本
│   └─ MineLauncher.UwpNative.msix
└─ tools\ReadyCheck\        ← 命令行自检工具（见下）
```

## 从源码构建

```bat
cd /d D:\minecraftluncher\src\MineLauncher
dotnet build -c Release
```

产物会输出到 `D:\minecraftluncher\app\`（csproj 里通过 `OutDir` 指定）。
需要 .NET 9 SDK 或更高版本；Windows App SDK 以自包含方式打包，目标机器不需要预装运行时。

### Android 手机端

```powershell
cd D:\minecraftluncher\android
powershell -ExecutionPolicy Bypass -File .\build-apk.ps1
```

需要 .NET 11 SDK 与 JDK 17/21（.NET for Android 不认 JDK 25，会报 `XA0030`）。
脚本会用 `android\tessera.keystore` 正式签名，仅支持 arm64 设备（minSdk 24 / Android 7.0 起）。

**手机上直接装（不用数据线、不用电脑）**：

    https://github.com/AwA1-1/tessera-launcher/releases/download/v1.0.2/Tessera.Launcher-1.0.0-arm64.apk

用手机浏览器打开这个链接下载，然后在文件管理器里点它安装（需允许「安装未知来源应用」）。
签名证书和 Windows 包是同一个，所以能直接覆盖安装，不用先卸载旧版。

出包文件名带标注，别认错：

| 文件 | 含义 |
| --- | --- |
| `dist\android\Tessera-1.0.0-arm64-最新.apk` | 当前最新构建，**装这一份** |
| `dist\android\Tessera-1.0.0-arm64-旧包.apk` | 上一版，留作回退 |
| `dist\android\Tessera-1.0.0-arm64.apk` | 与「最新」内容相同（老路径兼容） |

每次出包脚本会自动把上一轮的「最新」挪到「旧包」位置，所以这两个名字一直可靠。

脚本默认会**全清重建**（删掉 `obj\` 与 `bin\`）。这一步不是洁癖，是硬性要求：
增量构建会在 `obj\` 里残留上一轮的 R2R 预编译镜像，打出来的
`libassembly-store.so` 变成「旧 R2R + 新程序集」，CoreCLR 加载时校验失败直接
abort —— 托管层一行代码都没跑到，于是没有任何日志，只表现为「一打开就闪退」。
这个坑在 2026-11-29 排查了一整天才定位到（症状是「进程直接死掉，什么都留不下」）。
确实想省时间可以加 `-Incremental`，但出包给人装之前务必确认 obj\ 是干净的。

出包后脚本会自动自检：JNI 符号是否齐全、`TesseraApp` 在 dex 里是否唯一、
`libassembly-store.so` 是否存在且非空、Manifest 的 `android:name` 是否指向
`com.tessera.launcher.TesseraApp`、签名是否有效。任何一项不过就中止出包。

原生桥 `libtessera.so` 单独编译：

```bash
cd D:\minecraftluncher\android\Tessera.Android\jni
bash build.sh    # NDK clang --target=aarch64-linux-android24，直接产出 jniLibs/arm64-v8a
```

**启动游戏时 JVM 参数报 `-XX:` 相关的失败（2026-11-29 修复）**

如果界面报「JVM 创建失败」、native 日志最后一行是
`JNI_CreateJavaVM 失败 rc=-6`，那是 `JNI_EINVAL`——**启动参数不合法**，
不是内存不足也不是版本不兼容。根因是 `Arguments::process_argument`
对「experimental 且未解锁」的 flag 一律拒绝，导致 `Arguments::parse`
返回 `JNI_EINVAL`（`jdk17u src/hotspot/share/runtime/arguments.cpp:2944`）。
HotSpot 原文：

```
Error: VM option 'G1NewSizePercent' is experimental and must be enabled via -XX:+UnlockExperimentalVMOptions.
```

修复做了两道：native 侧在所有用户 `-XX:` 参数之前统一插入
`-XX:+UnlockExperimentalVMOptions` 与 `-XX:+UnlockDiagnosticVMOptions`；
托管侧（`Game/GLauncher.cs`）删掉 `-XX:G1NewSizePercent=20`，并新增
`IsRiskyVmOption()` 把 JDK 17 里 21 个 experimental flag 从版本 json
透传路径上过滤掉。失败时现在还会打印 JNI 错误码释义和实际传入的
每一个 JVM 参数，下次出问题能直接看出是哪一条不合法。

注意 `vm_args.ignoreUnrecognized = JNI_TRUE` 救不了这个场景——它只覆盖
「不认识的参数」和「develop/notproduct 参数」，experimental 不在其列。

**「一打开就闪退」的真实根因（2026-11-30 定案）**

症状是打开就闪退，而且**什么日志都没有**——连 `.NET` 异常都没有，
因为进程在托管层跑起第一行代码之前就死了。查下来是**两个独立的原因**，
症状一模一样，只堵一个不行。

**原因 A：native 自动加载表没剥离（头号根因）**

`.NET for Android` 的 `mono.android.Runtime.initInternal` 会遍历
`libxamarin-app.so` 里 `ApplicationConfig.native_libraries` 记录的每一个库名，
逐个 `System.loadLibrary`。这份表是构建期按 `@(AndroidNativeLibrary)` 生成的。

我们随包的 Pojav/FCL 库（`libpojavexec`、`libbytehook`、`libgl4es`…）是给
游戏 JVM 用的，它们的 `JNI_OnLoad` 只认 `org/lwjgl/glfw/CallbackBridge`，
被 ART 加载时必然找不到，然后 `abort()`/`SIGSEGV`——进程在托管代码执行之前
就死了，`crash.log`、错误页、native 捕获全都没来得及。

`tools/strip-native-autoload.py` 把表里的库名首字符 `l` 改成 `z`（长度不变），
运行时 `loadLibrary("zibpojavexec")` 找不到 → 抛 `UnsatisfiedLinkError` 被
`initInternal` catch 吞掉 → 应用正常启动；而 `lib/arm64-v8a/` 下的真实文件
没动，游戏 JVM 照旧能 dlopen。

**原因 B：陈旧构建产物污染**

改完 `GLauncher.cs` 做增量构建时，`obj\` 里残留着上一轮的 R2R（ReadyToRun）
预编译镜像，打出来的 `libassembly-store.so` 变成「旧 R2R + 新程序集」。
CoreCLR 加载程序集时要做 R2R 镜像校验，校验不过直接 `abort()`，进程当场死掉。

定位手法值得记下来：之前连续几轮「静态排查全部无回归」的结论之所以成立，
是因为每次都比对的**增量构建旧产物**，永远比不出差异。只有删掉 `obj\` 与
`bin\` 做**全清重建**，再和之前的产物逐字节对比，才暴露出：

```
libassembly-store.so   大小完全相同（46898768 字节），却有 2873 万字节不同
托管 DLL  Tessera.Android.dll        哈希相同  → 源码编译结果一致
R2R 镜像 Tessera.Android.r2r.dll     哈希不同  → 陈旧产物
```

现在 `build-apk.ps1` 默认全清重建，并把自检加在出包流程里：

- `android/check-r2r.py` —— 核对 R2R 镜像与托管程序集配套
  （原理：R2R 头记录程序集 MVID，判据是「MVID 在镜像里恰好出现一次」；
  注意 IL 哈希**不是**文件 MD5，MD5/SHA1/SHA256 都对不上）。
- `android/verify-apk.py` —— 核对 APK 里 JNI 符号齐全、`TesseraApp` 在 dex 里唯一、
  **native 自动加载表已剥离干净**、`libassembly-store.so` 存在且含 `.dll` 与 `.r2r.dll`。

出包流程现在是：全清重建 → 剥离自动加载表 → zipalign → 重新签名 → 三道自检。
任何一道不过，脚本直接中止，不会产出可以发出去的包。

**崩溃日志自动落到「下载」目录（不需要数据线）**

给没有 USB 数据线的情况准备的三重保障：

1. **启动期 native 捕获** —— `libtessera_boot.so` 由 Java 侧 `TesseraApp`
   在 `attachBaseContext` 里加载，`__attribute__((constructor))` 抢在 Mono
   初始化之前装好信号处理器（`SIGSEGV`/`SIGABRT`/`SIGBUS`/`SIGILL`/`SIGFPE`/`SIGSYS`）。
   崩溃现场写进 `/data/user/0/com.tessera.launcher/files/tessera/`。
   handler 写完现场后会把信号**原样交还给原 handler** —— CoreCLR 和 ART
   都用 `SIGSEGV`/`SIGTRAP` 做空引用检查和栈溢出探测，启动期抢走这些信号
   会让托管空引用不再被翻译成 `NullReferenceException`，表现同样是「打开就闪退」。
   这支库也必须从自动加载表里剥离（已加进剥离名单）：它的加载时机必须
   晚于 CoreCLR 初始化，否则处理器会被 CoreCLR 覆盖，而且构造函数不会重跑。
2. **系统退出历史** —— `ApplicationExitInfo` 能取回上次 native 崩溃的完整
   tombstone（`TraceInputStream`），哪怕那次进程直接死掉、什么都没留下。
3. **自动导出** —— 下次启动时 `CrashLog.Install` 调用 `CrashExport.ExportPending`，
   通过 `MediaStore` 写入 `下载 → Tessera`。Android 10 起应用对公共目录没有
   直接写权限，这是官方唯一支持的写法；Android 9 及以下直接 `File.WriteAllText`。
   文件名带 `MMdd-HHmmss` 时间戳。

设置页还有个「导出诊断信息到「下载」」按钮，会把完整诊断一次性导出到同一目录：
应用与设备信息、退出历史、崩溃日志，再加**启动器记录**（jar 预检结果、
classpath 条目、每个阶段）和**最近一次游戏日志的末尾** —— Java 层抛的异常栈
就在后者里面，以前这一半恰好被漏掉了。
用户拿手机自带文件管理器打开「下载」就能取走，全程不需要电脑。

4. **主类按三条路加载，每一步都留原因** —— 游戏的 `main` 跑在我们自己
   `pthread_create` 的线程上（先 `AttachCurrentThread`）。JNI 规范里
   `FindClass` 用的是「最近一层 Java 栈帧所属的 ClassLoader」，而原生线程身上
   没有 Java 栈帧，HotSpot 于是退回 bootstrap loader —— 它只认 JDK 自己的
   `jrt:/` 镜像，`java.class.path` 里那几十个 jar 一个都看不见。
   现在依次试：

   1. `FindClass` —— 某些 JRE 把 launcher 类装进了 boot 层，这条路最短
   2. `ClassLoader.getSystemClassLoader()` + `Class.forName(name, false, loader)`
      —— AppClassLoader 读的正是 `java.class.path`
   3. 用 `create_jvm` 留下的 classpath 原文自建一个 `URLClassLoader` 兜底 ——
      万一这个 JRE 的 `java.class.path` 为空或被 jlink 裁掉

   每一步失败都把**具体异常**打出来（`ClassNotFoundException` /
   `UnsupportedClassVersionError` / 静态初始化失败是三种完全不同的毛病），
   三条都失败才报「这些 jar 里确实没有这个类」。

   同时在 JVM 建好之后立刻回读一次 `System.getProperty("java.class.path")`，
   把「JVM 实际生效的长度与项数」和「托管侧给了几项」并排打出来 ——
   这是分辨「jar 没进 classpath」和「类不在 jar 里」的唯一可靠依据。
5. **启动前先验客户端 jar** —— `File.Exists` 只说明有个文件在那儿：0 字节残包、
   下了一半的 jar、镜像返回的 HTML 错误页都能过这一关，然后统统变成同一句
   「找不到主类」。现在启动前用 `ZipFile` 把客户端 jar 真打开，找一趟
   `<mainClass>.class`；找不到就**自动重下**（sha1 校验通过才落盘）再验一次，
   仍然不对就明确说「这个版本的清单可能指向了错误文件」。
   验过之后，`classpath` 的条目名、客户端 jar 的完整路径都写进诊断文件。
6. **Java 版本对不上直接拦** —— 版本 json 里的 `javaVersion.majorVersion`
   就是 Mojang 写的目标版本。Java 17 去加载 1.21 的 class（class file 65）
   会抛 `UnsupportedClassVersionError`，那行栈埋在几千行日志里基本看不见。
   现在启动前比一次，低了就直接说「这个版本需要 Java 21，现在用的是 17」。

7. **JRE 环境属性自己补，VM 一起来先自检** —— 桌面上是 `java` 启动器按 locale
   帮我们算好 `sun.jnu.encoding` 的，我们直接调 `JNI_CreateJavaVM`，这层照顾
   就没有了。安卓既没有 `LANG` / `LC_ALL`，bionic 的 `setlocale` 也只认
   C / C.UTF-8，属性于是为空 —— 而 JDK 17 把 `sun.jnu.encoding` 当**必需项**
   缓存，`java.nio.file` 的第一跳就要用它。症状是
   `Could not initialize class java.nio.file.FileSystems$DefaultFileSystemHolder`，
   之后所有碰 NIO 的类（包括 `net.minecraft.client.main.Main`）都只剩这一句，
   看着像「客户端 jar 里没这个类」，其实 jar 一点问题都没有。
   现在显式传 `sun.jnu.encoding` / `native.encoding` / `user.dir`，并把 JRE 自己的
   `lib` 与 `lib/server` 补进 `java.library.path`（`libnio` 这一批就在那儿，
   桌面启动器同样会自动加）。VM 建好之后还先摸一次
   `FileSystems.getDefault()`：失败就地停下，把**第一次**的异常连同 `Caused by`
   链一起打出来 —— 而不是让 `Main` 去撞那句已经丢了根因的二手信息。

## UWP 应用包版（MSIX）

`uwp\` 目录是同一套代码的 **UWP 应用模型**版本：打完包后应用有包标识、开始菜单磁贴、
启动画面，能在「设置 → 应用」里像普通商店应用一样卸载，崩溃时还能发系统通知。

### 为什么是「打包 + runFullTrust」而不是纯 AppContainer

UWP 的 AppContainer 沙箱里**启动不了 `java.exe`**、也**写不了 `D:\minecraftluncher`**，
而这两件事正是启动器的全部工作。微软对这类应用的官方形态就是
「MSIX 打包 + `Windows.FullTrustApplication` + `runFullTrust` 受限能力」（桌面扩展），
本版本按这个标准实现：包身份、清单能力、磁贴资源全部齐全，进程以完整信任运行。

### 打包与安装

```bat
:: 1. 生成图标 → 编译 Release → 组装 stage → 打包 → 自签名
uwp\build-uwp.bat

:: 2. 安装并启动
uwp\install.bat
```

`install.bat` 会先尝试用签名包正常安装；如果系统的受信任根里没有这张自签名证书
（`0x800B0109`），会自动回退到**开发者模式注册**（`Add-AppxPackage -Register stage\AppxManifest.xml`），
两者都带完整包标识，效果一致。

想让 `.msix` 以标准方式安装（复制到 `WindowsApps`）时，用管理员 PowerShell 跑一次：

```powershell
uwp\trust-cert.ps1     :: 把 cert\MineLauncher-Dev.cer 导入本机「受信任人」
uwp\install.ps1
```

卸载：`pwsh` 里跑 `uwp\uninstall.ps1`，或者直接「设置 → 应用 → 方块启动器 UWP → 卸载」。
卸载**不会**删掉 `data\` 和 `game\`。

### 与免安装版的关系

- 两个形态共用 `D:\minecraftluncher\data`（配置、日志、JDK）和 `D:\minecraftluncher\game`
  （版本、依赖库、资源、模组），已装的版本不用重下。
  打包运行时程序目录是只读的，`AppPaths` 会按 `MINELAUNCHER_ROOT` → 固定安装根目录 → 本地应用数据
  的顺序回落，不会把数据写进包目录。
- 功能完全一致：源码是同一份 `src\MineLauncher`，只是多了包清单和 `PackageInfo`。
- UWP 版额外有的东西：「设置 → 应用包」卡片显示包标识 / 包版本 / 数据目录 / 程序位置；
  游戏崩溃时除了弹窗还会发一条系统 Toast（免安装模式下自动跳过）。
- 重新跑 `build-uwp.bat` 会重建 `stage\`，注册过的包会失效，记得再跑一次 `install.bat`。

截图（`uwp\screenshots\`）：`home.png`、`library.png`、`mods.png`、
`settings-package-card.png`（应用包卡片）、`game-launched.png`（从 UWP 版启动游戏）。

## 真正的 UWP 版（AppContainer 界面 + 全信任扩展）

`uwp-native\` 是**应用模型层面真正的 UWP**：界面进程跑在 AppContainer 沙箱里（`AppContainerExe`、
`uap10.0`、XAML 编译成 `.xbf`），所有涉及进程创建和磁盘读写的操作交给同一个包里的全信任桌面扩展。

```text
uwp-native\
├─ UwpShell\        UWP 外壳：uap10.0 XAML 界面，沙箱内运行（只有 UI 与状态呈现）
├─ Helper\          全信任扩展：net9.0 控制台，复用 src\MineLauncher\Services 全部逻辑
├─ tools\           build-all.ps1（发布+编译+打包+签名）、install.ps1、uninstall.ps1、trust-cert.ps1
├─ cert\            自签名证书（CN=MineLauncher）
├─ screenshots\
└─ MineLauncher.UwpNative.msix
```

### 沙箱与扩展如何配合

```text
[UWP 界面 · AppContainer]
        │ 写请求文件到 包内 LocalState\ipc\jobs，再调 FullTrustProcessLauncher
        ▼
[LauncherHelper · 全信任]  ← 同一个包，清单里声明 windows.fullTrustProcess + rescap:runFullTrust
        │ 读 config / 起 java.exe / 下载版本 / 分析崩溃
        ▼
[D:\minecraftluncher\game + data]   ← 沙箱界面自己碰不到这些路径
```

- 每次操作 = 一个请求 JSON + 一个结果 JSON（结果里带进度和日志），界面 300ms 轮询。
  没有长连接、没有 AppService 后台任务，任何一端挂掉都不会把另一端拖死。
- 结果文件同时回传一份数据快照（已装版本、模组、配置），所以界面**不需要文件系统权限**，
  连 `broadFileSystemAccess` 都不申请。
- 打开游戏后扩展会一直活着，把 java 的 stdout 逐行写进结果文件，界面据此显示实时日志；
  游戏退出后跑一遍崩溃归因，把结论和「一键修复」按钮一起回传。

### 构建与安装

```bat
:: 需要带 UWP 工作负载的 VS2022（本机在 D:\VS2022）
uwp-native\build.bat     :: 发布扩展 → 全量重编外壳 → makeappx 打包 → 包内自检 → 自签名
uwp-native\install.bat   :: 标准安装；证书不受信任时自动退回开发者模式注册，装完自动启动自检
```

编译这条链需要注意的三个坑（脚本里都已处理）：

1. UWP 的 `uap10.0` 项目必须声明 `RuntimeIdentifiers`（含 `win10`），否则 NuGet 还原后
   报「doesn't list 'win10' as a RuntimeIdentifier」。
2. `Microsoft.NuGet.targets` 的 `InjectNetCoreFrameworkBlockIfLockFileExists` 只适用于旧
   `project.json` 流程，用 PackageReference 时会把 `ProjectLockFile` 指向 `project.assets.json`
   导致必然误报，项目文件里用同名空目标覆盖掉即可。
3. 未安装 .NET Native 时导出的是 `UseDotNetNativeToolchain=false`（JIT 运行），功能一致、启动稍慢。

### 框架依赖（0x80073CF3 / 装上了却一启动就闪退）

这个包是**普通托管 UWP**（x64 / x86 不走 .NET Native），清单里因此带着几条
`<PackageDependency>`。装过 Visual Studio 的机器这些框架包早就在了，所以一直没人注意；
干净系统上它们是缺的，表现有两种：`Add-AppxPackage` 直接报 `0x80073CF3`（依赖项缺失），
或者开发者模式注册装上了、双击却闪退。

| 架构 | 框架包 | 最低版本 | 作用 |
| --- | --- | --- | --- |
| x64 / x86 | `Microsoft.VCLibs.140.00` | 14.0.33519.0 | C++ 运行库（UWPShim 与 XAML 底层） |
| x64 / x86 | `Microsoft.NET.CoreRuntime.2.2` | 2.2.31331.1 | 托管 UWP 的 CLR |
| x64 / x86 | `Microsoft.NET.CoreFramework.Debug.2.2` | 2.2.31327.1 | 框架程序集（UWP SDK 默认注入） |
| arm64 | `Microsoft.VCLibs.140.00` | 14.0.33519.0 | 同上 |
| arm64 | `Microsoft.NET.Native.Framework.2.2` | 2.2.29512.0 | .NET Native 框架 |
| arm64 | `Microsoft.NET.Native.Runtime.2.2` | 2.2.28604.0 | .NET Native 运行时 |

> 表里的版本是 Release 实际附带的版本，都高于包清单要求的最低版本（arm64 的
> `Microsoft.VCLibs.140.00` 清单只要求 14.0.22929.0，附件给的是 14.0.33519.0）。

三个包都是微软签名的官方再分发件，不依赖我们的自签名证书。Release 里按架构各带一份，
文件名就是包名加架构（`Microsoft.VCLibs.140.00-x64.appx` 这种）：

- `install.bat` 会先按本机架构检测这几项，缺哪个从 Release 下哪个（落到 `deps\`，下次复用），
  每个都校验 SHA-256，装完再装主包 —— 干净系统上一条命令装完；
- 只想补依赖：`powershell -ExecutionPolicy Bypass -File tools\install.ps1 -DepsOnly`；
- 离线装：把对应架构的 `.appx` 放进 `deps\`，然后
  `Add-AppxPackage -Path Tessera.Launcher-1.0.5-x64.msix -DependencyPath .\deps\*.appx`。

报错对照：`0x80073CF3` 缺依赖；`0x80073CFB` 同版本已装过（不是错误，
说明依赖齐了）；`0x800B0109` 是主包证书没被信任，与依赖无关。

### 启动闪退怎么查

UWP 外壳闪一下就没，多半是包不自洽，不是逻辑问题。排查顺序：

1. `%LOCALAPPDATA%\Packages\MineLauncher.UwpNative_hp1jvg2jfb25j\LocalState\boot.log`
   —— 启动里程碑（`App ctor` → `OnLaunched` → 各页面 ctor → `InitialState: ok`）都在这里，
   `crash.log` 存托管异常堆栈。**两个文件都没有**，说明崩溃发生在托管入口之前。
2. 这种情况下几乎都是 `resources.pri`（编译后的 XAML）和 `UwpShell.exe` 版本不一致：
   增量构建会把新 exe 和旧 pri 混在一个包里。`build-all.ps1` 现在强制 `/t:Rebuild`，
   并在打包后解包校验 `UwpShell.exe / resources.pri / UwpShell.xr.xml / WinMetadata /
   helper\LauncherHelper.exe / Assets` 六项齐全，缺一项就直接报错不出包。
3. 另一个历史坑：安装脚本删 `stage\` 重新展开时，如果旧实例还在跑，已注册的包就指向了
   被挖空的目录，下一次启动同样闪退。`install.ps1` 现在会先 `Stop-Process` 再卸载重装，
   装机最后还会自动拉起一次做自检，失败会直接打印 `boot.log` 尾部并返回非 0。

### 界面里版本列表、「运行日志」突然全空

`boot.log` 里如果有 `state: root=C:\minecraftluncher ... versions=0 logTail=0`，就是**数据根目录被选错了**，
不是数据丢了。

`AppPaths.Resolve()` 在打包形态下按 `D:\minecraftluncher` → `C:\minecraftluncher` 顺序探可写性，
探法是往候选目录写一个 `.write-test` 再删掉。外壳重建（改主题/改壁纸）时会有两个扩展进程几乎同时启动
（一个刷 Java 列表、一个取状态），**共用同一个探针文件名就会互相踩**：后写的一方拿到共享冲突，
把好好的 D 盘判成不可写，整个启动器切到空的 C 盘根目录。

现在探针文件名带随机后缀（`.write-test-<guid>`），失败还会重试一次。稳定复现过 4 次，修完全部消失。
如果机器上已经留下了 `C:\minecraftluncher`（里面只有空目录和一份默认 config），可以直接删掉。


### 与另外两个形态的关系

- 共用同一份 `data\` 与 `game\`：`AppPaths` 在打包形态下固定落到 `D:\minecraftluncher`。
- 功能对齐 WinUI 3 版：版本库（925 个版本、愚人节徽章、安装/重装）、四种加载器安装、
  库（改名/修复/删除、模组启停与删除、Modrinth 搜索安装）、设置（内存、Java 检测与补装、
  自动删原版）、崩溃归因与一键修复。
- 截图为真机拍摄（`uwp-native\screenshots\`）：`home.png`、`versions.png`、`library.png`、
  `settings.png`、`game-running.png`（从 UWP 外壳启动 NeoForge 1.21.1）、`crash-analysis.png`。

## 命令行自检

`tools\ReadyCheck` 是复用同一套服务代码的控制台工具，方便排查问题：

```bat
cd /d D:\minecraftluncher\tools\ReadyCheck
dotnet run -c Release -- manifest            :: 拉取版本清单，统计各类型数量
dotnet run -c Release -- java                :: 列出检测到的所有 Java
dotnet run -c Release -- inspect 1.21.1      :: 解析某个版本的依赖/资源/参数结构
dotnet run -c Release -- install 1.21.1      :: 完整安装并校验落地文件
dotnet run -c Release -- plan 1.21.1         :: 只生成启动命令，检查占位符替换与 classpath 完整性
dotnet run -c Release -- launch 1.21.1 40    :: 真正启动游戏并抓 40 秒日志
dotnet run -c Release -- mods 1.21.1         :: 验证 Modrinth 搜索与文件解析
dotnet run -c Release -- getmod 1.21.1 sodium :: 真实下载一个模组到 mods\
dotnet run -c Release -- loaders forge 1.21.1 :: 列出某加载器适配该版本的版本号
dotnet run -c Release -- loader forge 1.21.1  :: 完整安装加载器（fabric/forge/neoforge/optifine）
dotnet run -c Release -- clean <加载器id> <原版id> :: 测试拍平 + 删除原版
dotnet run -c Release -- april               :: 核对愚人节版本表是否都能在清单里找到
dotnet run -c Release -- crash               :: 用样本日志跑一遍崩溃归因
dotnet run -c Release -- jdk 8               :: 从 Adoptium 下载 JDK 8 到 data\java\
```

## 文件完整性

启动器在下载前会逐个判断目标文件是否可复用：声明了大小的严格比对大小，没有大小信息的
（例如 Fabric 的 maven 库）检查文件头，识别出「服务器返回 HTML 错误页」和「截断的 jar」。
判定为坏的文件会先删除再重新下载，因此**重复点一次安装就等于修复**；版本库里每个已安装
版本右侧也有独立的「修复」按钮。

## 崩溃归因

游戏退出后启动器会（只认本次启动之后新生成的 crash-report，不会拿上一次的旧报告误判）：

- 扫描最近的日志尾部和 `crash-reports` 里的 `Description:`；
- 按关键词判定原因：`OutOfMemoryError`、`UnsupportedClassVersionError`、`Mixin apply failed`、
  `Missing or unsupported mandatory dependencies`、`ClassNotFoundException`、`GLFW error`、
  `Unrecognized option` 等；
- 补丁类崩溃单独识别：`did not modify any bytecode` / `ignorePatchFailure` 归为
  「模组与游戏版本不兼容」，不再笼统地写成「疑似模组报错」；
- 网络类崩溃单独识别：日志里出现 `Service unavailable` 或
  `Expected BEGIN_OBJECT but was STRING` + `Yggdrasil`，说明 Mojang 会话服务器返回了网页，
  归为「连不上 Mojang 服务器」，**不会**把锅甩给 mods 目录里的模组；
- 把日志里出现位置最靠后的模组 id 认作「嫌疑模组」（读 `fabric.mod.json` / `mods.toml`）；
- 弹窗给出原因 + 建议，并按情况提供一键动作：禁用可疑模组、把内存提到 8192 MB、修复该版本、
  移除冲突的 OptiFine。第一条的标题已经由卡片标题显示，正文里不再重复一遍。

## UWP 版的五类内容与正版登录

UWP 版（`uwp-native\`）在原有基础上补了下面这些，WinUI 3 版的界面没有改动。

### 首次启动引导

第一次打开（`config.json` 里 `GuideSeen` 为 0）会自动进「上手引导」，共 7 步：
三分钟上手 → **先定文件位置** → 确认 Java → 装第一个版本 → 库与模组筛选 → 账户与皮肤 → 可以开始了。

- **文件路径**那步可以直接点「选择游戏目录…」挑一个位置，落盘时立刻建出
  `versions / libraries / assets / mods`；选到只读盘或没权限的位置会当场报错并保留原路径，
  不会等到装版本时才炸一半。路径统一转成绝对路径 + 反斜杠再存。
- **Java** 那步列出本机所有 Java 并标出适合的版本区间，一个没有可以直接下载 Java 21。
- 最后一步「完成并开始」或任意一步「跳过引导」都会把版本号写回 `GuideSeen`；
  中途点左侧导航离开不写，下次启动会重新从第一步开始。

引导内容按**版本号**管理，定义在 `UwpShell\Bridge\GuideCatalog.cs`。以后加新功能的流程是：

1. 往 `GuideCatalog.Steps` 追加一步，`Since` 填新的版本号；
2. 把 `GuideCatalog.Version` 改成同一个数字。

这样老用户升级后第一次启动只会看到「新功能导览」里新增的那几页（步骤条上带绿色「新」标），
不会被迫重看整套。已看过的版本号存在 `LauncherConfig.GuideSeen`，跟着 `config.json` 走。
设置页 → 引导 → 「重新观看引导」会把版本号清零再打开一遍。

### 五类附加内容

「库」页顶部是五个分类标签，切换后推荐与搜索都按分类走：

| 分类 | Modrinth 项目类型 | 安装位置 |
| --- | --- | --- |
| 模组 | `mod` | `game\mods\` |
| 整合包 | `modpack` | 按 `.mrpack` 下标铺开到游戏目录（见下） |
| 光影包 | `shader` | `game\shaderpacks\` |
| 资源包 | `resourcepack` | `game\resourcepacks\` |
| 数据包 | `datapack` | `game\datapacks\` |

- 打开页面时默认按下载量拉一批**推荐**，不用先打字；搜索框留空再点「搜索」也会回到推荐。
- 光影/资源包/数据包没有「加载器」概念，请求时不会带 loader facet，否则一条都搜不到。
- 模组分类默认只显示「与已装加载器适配」的项目，标题行右侧的按钮可以临时放开（见下面「按已装加载器自动筛选」）。
- 当前版本没有适配文件时会自动退回全版本再搜一次，并在状态栏提示「显示的是其他版本的同类项目」。
- 「已安装」列表按分类显示，支持启用/禁用（改 `.disabled` 后缀）与移除。
- 列表每行带项目图标（`icon_url`，解码到 72px），没有图的项目用标题首字占位。

### 项目详情页

点列表里任意一项进入详情页（不是左侧导航项，返回按钮回到库页面并保留原来的搜索结果）：

- 头部：图标、标题、作者 · slug · 许可证 · 更新时间、下载 / 关注 / 支持版本数、加载器与分类、客户端/服务端要求；
- 「安装」按钮：模组/光影/资源包/数据包走 `modInstall`，整合包走 `packInstall`（会再确认一次）；
- 「自动翻译」：见下；
- 「在浏览器打开」：跳 `modrinth.com/<类型>/<slug>`。

### 本地翻译

说明正文由扩展先转成纯文本（去 Markdown 图片、链接、HTML 标签、注释）再送过来，翻译也吃同一份文本。
点「自动翻译」是一条**三级链路**，前一级不成才降级：

| 顺位 | 引擎 | 说明 |
| --- | --- | --- |
| 1 | 本机大模型 | Ollama（`11434`）、LM Studio（`1234`）、Jan（`1337`）、LocalAI（`8080`）、llama.cpp（`8000`），都走 OpenAI 兼容的 `/v1/models` + `/v1/chat/completions`；也可在设置里填自定义端点 |
| 2 | 在线机翻 | 微软 Edge 翻译 → Google gtx → MyMemory，可在设置里整体关掉 |
| 3 | 离线术语库 | 内置约 600 条 Minecraft 与通用词/短语，完全不联网 |

每一级出来都要过**质量闸门**：长行里三成以上还是整句英文、或全文中文字母占比低于 42%，就当这一级没翻完，
自动降级到下一级——不会把半生不熟的结果丢给用户。

几个关键细节：

- **术语掩码**：发出去之前先把 `Fabric / Forge / NeoForge / Sodium / Create / OptiFine` 这类词换成 `{{0}}` 占位符，
  翻完再换回来。不这么做，机翻会把 "Fabric and Forge" 翻成「布料和锻造」、"Thanks for using Sodium" 翻成「感谢使用钠」。
- **按句切块**：段落太长时按句号/问号/叹号边界切，不硬切字符。之前硬切会把句子断在中间，模型只看到半句就放弃翻译，
  中英混杂多半是这么来的。
- **词形派生**：离线术语库会给每个词自动补 `-s/-es/-ed/-ing/-er/-est` 等变形，覆盖率从 500 词提到 3000+ 条，
  `customize / customizes / customizing / customized` 都能命中。
- **微软端点**：`edge.microsoft.com/translate/auth` 在 2026 年 8 月已下线（固定 404），现在用免鉴权的单步端点
  `POST edge.microsoft.com/translate/translatetext?from=en&to=zh-CHS&api-version=3.0`，请求体是**字符串数组**，
  必须带 `Origin` / `Referer` / 浏览器 UA。

翻完按钮变成「查看原文」，随时可以切回英文。设置页有「测试翻译引擎」，会真跑一句并把结果和引擎名一起显示出来。

### 按已装加载器自动筛选

装模组最冤的失败是把 Forge 模组丢进 Fabric 的 `mods` 目录：文件装得上，进游戏直接崩。

所以「库」页的模组分类默认套一层筛选，条件由扩展算好放进快照的 `modFilter`：

1. 当前选中版本自带加载器 → 直接用它（`MC 1.21.1 · Fabric`）；
2. 当前版本是原版，但装了同 MC 版本的加载器版本 → 用那一批（可能是 `Fabric/NeoForge`，facets 里按**数组内 OR** 一起查）；
3. 当前版本是原版、也没有同 MC 版本的加载器版本 → 退到最近装的加载器版本，并在标题下方用黄字说明「MC 版本不同」；
4. 一个加载器版本都没有 → 不筛，提示先去版本库装。

标题行右侧的按钮可以临时关掉筛选。**关掉只放开加载器，MC 版本仍然照当前版本走**——连 MC 一起放开的话，
1.12 的模组会混进 1.21 的列表，装上去照样崩。但「下哪个 jar」始终用 `primaryLoader` 单值，
不会因为列表放开就把另一个加载器的包写进 `mods`。

### 本地账户的皮肤与披风

离线账号没有 Mojang 那边存皮肤的地方，客户端只能读本地文件，所以走
[CustomSkinLoader](https://www.curseforge.com/minecraft/mc-mods/customskinloader) 的 LocalSkin：

| 项目 | 位置 |
| --- | --- |
| 皮肤 | `game\CustomSkinLoader\LocalSkin\skins\<玩家名>.png`（同时写一份小写名） |
| 披风 | `game\CustomSkinLoader\LocalSkin\capes\<玩家名>.png` |
| 鞘翅 | `game\CustomSkinLoader\LocalSkin\elytras\<玩家名>.png` |

- 账户页离线状态可以改**本地玩家名**（改完皮肤要重新选，文件名跟着玩家名走）；
- 「选择本地皮肤」只校验 PNG 头（尺寸必须 64×64 / 64×32 / 128×64），文件复制到位后立刻生成预览；
- 配置 `game\CustomSkinLoader\CustomSkinLoader.json` 会被自动维护：`LocalSkin` 作为 `loadlist` 第一项，
  已有的皮肤站配置（Mojang / 第三方 API）原样保留；文件损坏先备份成 `.bak` 再重建；
- 状态快照里带 `cslInstalled`，mods 里没有 CustomSkinLoader 时页面会直说「游戏里不会显示」，
  并弹一个「现在安装」——从 Modrinth 拉一个适配当前版本的放进 `mods\`；
- 预览图放在外壳自己的 `LocalState\preview\`（文件名带内容哈希），沙箱才读得到。

#### CustomSkinLoader 在 NeoForge 1.21.1 上闪崩的原因

装完 CSL 后启动会直接崩在 `SkinManager`：

```
IllegalStateException: Transformation rule 'customskinloader:skin-manager-patch/skin-manager.constructor.v1'
selected net/minecraft/client/resources/SkinManager ... but did not modify any bytecode
```

这**不是 CSL 的 bug，是我们的 classpath 少了一个 jar**。CSL 15.x 是「bootstrap + 运行时重映射」架构，
它靠 classpath 上的 `version.json` 判断当前是哪个游戏版本：

1. 先读 `client-<版本>-<时间戳>-extra.jar` 里的 `version.json`；
2. 读不到就退回读 `net/minecraft/realms/RealmsSharedConstants` 的协议号——这个类 **1.21.1 已经删了**；
3. 两条路都断 → 版本被当成 `0`（1.14 之前）→ 拿老补丁去改 1.21.1 的类
   → `did not modify any bytecode` → 加载 `SkinManager` 时抛异常，游戏直接退出。

修法是把原版 extra jar 放回 `-cp`。它里面**没有一个 class**，只有 `version.json` 和 `assets/data`，
所以不会和 NeoForge 补丁 jar 抢 `minecraft` 自动模块（这一点在 CSL 的 issue #387 里由维护者确认）。
`LaunchService.BuildClasspath` 现在会自己找 `libraries\net\minecraft\client\<版本>-<时间戳>\` 下的
`*-extra.jar` 并加进去，启动器日志里会打一行：

```
neoforge-21.1.267 classpath 108 项，原版 extra jar 已加入
```

加上之后，同一个 CSL 15.1 的日志从 `Compiled 11 of 47 transformation rule(s)` 变成
`Compiled 16 of 47`，并且 `SkinManager` 用的是 `constructor.v2` 而不是 v1，渲染补丁
（`PlayerRenderer` / `CapeLayer` / `PlayerTabOverlay`）全部应用成功。

> 同一个坑会影响所有「靠读 `version.json` 判断游戏版本」的模组，不只是 CSL。

### 整合包安装

Modrinth 的 `.mrpack` 是一个 zip：`modrinth.index.json` 列出所有要下载的文件（直链 + SHA1），
`overrides/` 放 config、资源包这类自己维护的文件。安装流程：

1. 下载 `.mrpack` 并读出下标（整合包名、Minecraft 版本、需要的加载器及版本）；
2. 装对应加载器（Fabric / Forge / NeoForge，缺原版会先补原版）；
3. 按下标把所有文件下载到游戏目录（跳过 `env.client = unsupported` 的条目，带 SHA1 校验）；
4. 解压 `overrides/` 与 `client-overrides/`，后写覆盖先写。

> 整合包会写进**当前游戏目录**（与模组共用一份 `mods\`），安装前会弹确认框。想多套整合包并存，先把
> 设置里的游戏目录换到别的文件夹。

### 正版登录（微软账号）

- 用的是 Minecraft 自己的 client id `00000000402b5328`，走 `login.live.com` 授权码流程，
  所以**不需要自建 Azure 应用、也不等 Mojang 审批**。
- 授权页交给系统的 `WebAuthenticationBroker` 打开（就是那个带 Minecraft 背景图的微软登录框）；
  万一被拦，会自动退到「用浏览器打开 + 粘贴回调链接」。
- 令牌链路：微软 access token → Xbox Live → XSTS → Minecraft access token → 档案（名字、UUID、皮肤、披风）。
- 凭据存在 `data\session.json`（含 refresh_token），过期自动续期；退出登录会删除该文件。
- 登录后启动游戏会自动注入 `--uuid / --accessToken / --userType msa / --xuid`，可以直接进正版服务器；
  没登录时仍按离线模式启动（UUID 由用户名哈希得出，令牌填 `0`）。

### 皮肤与披风（正版 vs 本地）

- 正版：选 64×64 或 64×32 的 PNG，选经典/纤细手臂模型，上传后立即生效；「恢复默认」清掉自定义皮肤。
  披风列出账号拥有的那些，点「使用」切换，也可以「隐藏披风」。两个操作都要求先登录，未登录时按钮是灰的。
- 本地（离线）：见上一条「本地账户的皮肤与披风」，皮肤/披风走 CustomSkinLoader 的 LocalSkin 目录，
  页面会显示预览与 CSL 是否已安装。

### 「版本库」闪退修复

旧版本第二次点进「版本库」有概率闪退，原因是 XAML 里 `FilterBox` 的 `SelectedIndex="0"` 在
`InitializeComponent` 期间就触发了 `SelectionChanged`，那时静态缓存 `_cache` 还在（上次留下的），
而 `VersionList` 这个控件字段还没赋值 → 空引用。现在加了 `_ready` 门闸和控件空检查。

同时给整个外壳加了三层异常兜底：`Application.UnhandledException`（`Handled = true`，连续 24 次后放行）、
`TaskScheduler.UnobservedTaskException`、`AppDomain.UnhandledException`，全部写入
`LocalState\crash.log`，界面层不再因为一次绑定异常就整窗退出。

### 任务锁与超时

外壳和扩展之间靠 `LocalState\ipc` 下的文件信箱通信，一个任务用 `<id>.lock` 表示「有人在处理」。
以前锁只在超过 40 条结果被清理时才顺手删掉，于是磁盘上会堆一串空锁；更麻烦的是扩展如果在任务中途被杀，
锁会留下来而结果文件永远不会出现，界面就要等到 15 分钟超时才报错。现在：

- 任务结束（成功或失败）一律 `Release(id)` 还锁，`pending.txt` 若还指向它就一并清掉。
- 抢锁失败时先判断僵尸锁：锁存在、结果不存在、且锁超过 90 秒没被动过，就删掉重抢。
- 清理时顺带扫掉落单超过 1 小时的锁文件。
- 外壳侧加「无响应」判定：90 秒连结果文件都没建出来，直接报「扩展没有响应」，不再干等 15 分钟。

## UWP 版：实例 / 外观 / 皮肤库 / 玩家 / 联机 / 前置依赖 / 种子预览

这一批功能只做在 UWP 版（`uwp-native\`），WinUI 3 版界面未改动；共享的 `src\MineLauncher\Services\`
按需扩了签名，全信任扩展直接复用源码。

### 实例（原「库」）

**实例 = 你装的这个版本或整合包**。装一个原版、装一个加载器、装一个整合包，都会自动新建一个实例，
mods / saves / config 各自独立，这就是版本隔离。

- 每个实例是 `%ROOT%\instances\<slug>\` 下的一份游戏目录：`mods / saves / config / resourcepacks /
  shaderpacks / datapacks` 各自独立，`versions / libraries / assets` 用 **NTFS 目录联接（mklink /J）**
  指向默认实例，不复制几百 MB。
  联接不需要管理员权限，也不需要开发者模式。
- **装整合包（`packInstall`）先建实例再落地**：`mods`、`overrides` 全部写进这个实例自己的目录，
  装第二个包时不会把第一个包的模组混进来。实例上记 `PackName` / `PackPath`，
  **同一个包重复安装会复用原实例**（当更新），不会每装一次就多一个。
- **装原版（`installVersion`）/ 装加载器（`installLoader`）同样建实例**：已经有实例在用这个版本
  （重装、整合包自带）就不再建。默认实例不算「在用」——它只是共享文件的家。
- **删版本会连实例一起删**：`deleteVersion` 先找出 `VersionId` 指向它的实例，删完版本再把那些实例的
  目录整棵删掉（mods / 存档 / 配置）。以前只删 `versions\<id>`，界面上看不见了、磁盘上还堆着几百 MB 模组——
  这就是「删除整合包没删本地包」的根因。默认实例不能删，只把它那条版本引用清掉。
- **删实例会连整合包本体一起删**：`PackPath` 指向的 `.mrpack` 缓存（`data\packs\`）一并清掉，
  且只在这个文件确实位于 `data\packs\` 下时才动。
- **删实例删的是「这个包带来的全部东西」**：模组之外还有**资源包、光影包、数据包、配置**。
  `packInstall` 会把包内文件（`files[]` + `overrides/` + `client-overrides/`）写进实例目录下的
  `.tessera-pack.json` 安装清单；删除时先读清单，再整棵删目录。
- **共享目录里的历史残留也会清**：早期版本把整合包直接装进 `game\`，那批文件没有所属实例。
  删除实例时按清单（清单丢了就现场拆 `.mrpack` 索引）在共享根目录里删同名文件，
  只动 `mods / resourcepacks / shaderpacks / datapacks / config` 五个目录，**saves 永远不碰**。
  返回值的 `purgedFiles` / `purgedBytes` 就是这一步清掉的量。
- **更新包会删掉新版已移除的文件**：旧清单对新清单做差集，避免废弃模组/资源包留在实例里打架。
- **删除实例必须先拆 reparse point 再递归删**，否则会顺着联接把共享的 `versions` 整锅端掉。
  `Instances.Delete` 里手写了一遍 `FileAttributes.ReparsePoint` 判断，就是为了这个。
- 目录名 `Slug()` **只保留 ASCII**（实例名可以中文，目录名不行：老版本 Forge 读中文路径的资源会乱码），
  全是中文时退化成 `inst`；允许 `.`，所以 `1.20.1` 会做成同名目录，比 `1201` 好认。
- 切实例会同步 `LastVersionId`，不然「启动游戏」启动的还是上一个实例的版本。
- 只删 `instances\` 底下的目录；用户自己在 D 盘别处建的目录只移除记录，不动文件。

### 外观（强调色 / 主题 / 壁纸）

- 8 组强调色、深/浅主题、自定义壁纸（可调强度）。存在 `ApplicationData.Current.LocalSettings`，
  不走 `config.json`——它必须在第一帧之前同步读到。
- 页面里的颜色都是 `StaticResource`，**解析那一刻就固化了**，改字典不会让已经画出来的控件变色。
  所以「应用外观」的实现是 `App.ReloadShell()`：丢掉旧 Frame、重建 MainPage（重建后会把用户送回原来那一页）。
  代价是一次页面重建，比要求重启好。
- **换主题必须改画刷的 `Color`，不能换画刷对象**：`App.xaml` 里的 `Style`（`PageTitle` / `Card` / `SectionTitle` …）
  在资源字典加载那一刻就把 `SolidColorBrush` **实例**抓进 Setter 了。如果 `resources[key] = new SolidColorBrush(...)`，
  那些 Setter 还握着旧的白色画刷——浅色主题下「启动台」标题、`运行日志`卡片底会停在深色主题的样子，
  怎么重建外壳都不变色（实测踩过）。现在 `Appearance.Set` 只改 `brush.Color`，字典和所有 Setter 一起更新。
- 控件模板（`ControlTemplate`）里的悬停/按下/选中色也必须是资源键。写死成深灰的话，一切浅色主题，
  选中的导航项就变成白底上一块黑洞。`NavItem*Brush` / `FieldBrush` / `TrackBrush` / `PreviewBrush` 都是为此加的。
- 警示色 `WarnBrush`（`#F0B429`）在浅色卡片上对比度不到 2:1，浅色主题下换成 `#A96A00`；`DangerBrush` 同理压到 `#C50E1F`。
- 壁纸强度 0–85% 映射到页面不透明度 `255 - 强度×180`（最低 60）：强度 32% 时页面约 77% 不透明，壁纸只透一点点，
  70% 以上才明显。压住壁纸的那层罩子跟着主题走（深色压黑、浅色压白），否则浅色界面的深字会掉进深壁纸里。
- 「去掉壁纸」要连文件一起删。只清设置的话 `LocalState` 里会一直躺着一张几 MB 的图。
- **`Application.Resources` 不能在 App 构造函数里访问**：UWP 此时资源字典还没接好，
  直接抛 `0x8000FFFF (E_UNEXPECTED)`，而且是在托管入口抛的，连 crash.log 都来不及写（实测启动画面一闪就退）。
  改到 `OnLaunched` 里灌，仍早于任何页面解析，`StaticResource` 照样取到正确颜色。

### 皮肤库

- 来源只有两条：**NameMC 皮肤广场**（下载进库）和**本地 PNG**（导入）。不再按正版玩家名去 Mojang 抓皮肤——
  那是别人账号上的东西，拉下来存进自己库没有意义。
- NameMC 那条链路是这样绕过去的：
  - 广场页面 `namemc.com/minecraft-skins` 整站有 Cloudflare 门（curl / `HttpClient` / PowerShell 全部 403），
    程序里进不去，所以**目录随版本内置**：`Helper\skins-catalog.json`（150 条榜单快照，id / 作者 / 点赞 / 时长），
    编译时作为 `EmbeddedResource` 打进程序集。
  - 皮肤原图在 `https://s.namemc.com/i/<id>.png`，那台 CDN **没有任何防护**，直连就是 64×64 原图。
  - 缩略图按批（24 张）下到 `LocalState\preview\nm-<id>.png`，界面按 `ms-appdata:///local/preview/nmid.png` 读，
    下过的不再重复拉；首次进页面会看到「正在下载皮肤图 24/150」。
  - 输入框支持粘贴 `namemc.com/skin/<id>` 链接或裸 16 位 id，先归一化（`TryNormalizeId`），再走同一条 peek 下载。
- 披风**只收本地文件**：页面上「导入披风」写 `kind=cape`，`LocalAccount.ApplyCapeAsync` 落到 `LocalSkin\capes\`。
  在线披风来源（Mojang 档案里的 CAPE）随「按玩家名抓皮肤」一起删掉了。
- 库文件在 `data\skins\`，索引 `index.json`，按 SHA1 前 12 位去重；`Source` 记 `namemc:<id>` 或 `manual`。
- 预览是**软件光栅的 3D 盒子人**（`Bridge\SkinModel3D.cs`），不引 DirectX、不联网：
  顶点变换（偏航 + 俯仰）→ 透视投影 → 背面剔除 → 按面中心深度排序 →
  三角形光栅化（透视校正插值 UV）→ alpha 混合 → 2× 超采样降采样。
  - 人形就是 6 个长方体：头 8³、身 8×12×4、臂 4×12×4、腿 4×12×4；坐标「脚底中心 = 原点，1 单位 = 1/16 方块」。
  - 贴图 UV 按 Minecraft 展开图约定：每个面的正视图 = 站在该面外侧看过去的样子
    （顶面上边朝 +Z、正面左边朝 -X、右侧面贴图右边朝 -Z）。
  - 第二层（帽子/外套/袖子/裤腿）往外膨胀 0.5 单位，靠 alpha 混合叠在里层上；透明像素直接跳过。
  - 默认视角 −26° 偏航 / −7° 俯仰，模型占画面约 81% 高；**预览区多大就渲染多大**，
    窗口缩放、换分辨率都不会切到头脚（之前固定 220×310 塞在右下角，行高只有 131，头脚全被裁）。
  - **每个面的边缘都叠了一圈环境光遮蔽（`AoWidth` / `AoDarkest`）**。这条不是装饰：
    手臂和躯干同色、共面（都在 z = −2）、法线相同，光照系数也一样，不加 AO 会渲染成一整块方板，
    看上去就像「人物手臂两侧缺失」（实测被用户报过）。做法是在光栅化里按
    `min(u-u0, u1-u, v-v0, v1-v)` 算到贴图边界的距离，0.7 贴图像素以内压暗到 74%。
    MC 自己的 smooth lighting 做的也是同一件事——把盒子的接缝压暗。
  - 拖动旋转走 `ManipulationMode="TranslateX"`：**指针被 capture 之后 `GetCurrentPoint` 返回的坐标会一直停在
    按下那一刻**（实测 x 从头到尾是同一个值），PointerMoved 那套方案直接失效。另外配了 ‹ › 两个按钮。
- **披风预览是穿在身上的**：10×16×1 的薄板挂在 z=2.4~3.4（身体背面 z=2 之外），贴图取 `(1,1,10,16)`，
  正反两面都画；身体借库里第一张皮肤，一张都没有就用内置素体（不然披风就是浮在空中的一块布）。
- **左腿/左臂的外层 UV 在 (0,48) 和 (48,48)，不是「右腿外层往下挪 16」**：
  写成 (20,64)/(36,64) 会越出 64×64 贴图，采样被 clamp 到第 63 行（鞋底那圈白），
  整条左腿外面会变成一块死白，截图上看起来像「模型少了一条腿」。
- **64×32 远古皮肤没有第二层**，也没有独立左臂/左腿分区：判 `Height == 32` 就跳过所有外层，左臂左腿复用右侧贴图。
- **`WriteableBitmap` 是线程亲和的**：`await` 里写过 `ConfigureAwait(false)` 就会切到线程池，
  再访问 `PixelBuffer` 直接 `RPC_E_WRONG_THREAD (0x8001010E)`。3D 渲染也一样——CPU 那段同步跑在 UI 线程，
  只有 PNG 解码是 `await`，最后 `CopyTo` 必在 UI 线程。
- 列表缩略图仍是「头部特写」（`SkinRenderer.RenderThumbAsync`）：40×40 的格子塞 3D 全身只会糊成一团；
  账户页那两张 104×104 / 96×48 的小图也还是平面纸片人，尺寸太小，3D 看不出结构。
- **广场磁贴用自定义 `GridViewItem` 模板**（`ShelfItem`）：默认模板那套圆角选中块和 4px 外边距跟这套平面设计不合，
  换成「1px 描边随状态变色」。副作用：UIA 的 `SelectionItemPattern.Select()` 对这种容器**不触发 SelectionChanged**
  （自动化脚本会看到 `IsSelected=True` 但界面没反应），自动化测试必须用真实鼠标点击。

### 多玩家档案

- `config.json` 里 `Players` + `ActivePlayerId`，切档案时把 `LocalSkin\skins|capes\<名字>.png` 跟着改名的
  逻辑在 `LocalAccount.RenamePlayerFiles`。
- **绑定玩家列表时会触发 `SelectionChanged`**，那是代码在设 `ItemsSource`，不是用户点的。
  所有「列表 + 选中即动作」的页面都有 `_bindingPlayers` / `_bindingInstances` 门闸，绑定期间不响应。
- UWP 的 `SelectedIndex="0"` 也会在 `InitializeComponent` 期间触发 `SelectionChanged`，那时具名控件字段还是 null，
  所以这类事件处理器开头必须判空。

### 联机

- 收藏服务器 → `api.mcsrvstat.us/3/<address>` 查状态（在线人数、版本、MOTD、图标 base64）。
  **这个接口不带 User-Agent 直接 403**，`ServerService.CreateClient()` 里显式挂了 UA。
- 「进入」用 `--quickPlayMultiplayer <address>` 直接进服；1.20 以前不传这个参数，改为提示手点。
- 「创建房间」= 在本机给当前实例起一个真正的官方服务端：
  下 `server.jar`（按版本从 Mojang 取）、写 `eula.txt`（`eula=true`）、覆盖 `server.properties` 的 13 个关键项、
  用 `.cmd` 拉起 JVM 并把输出重定向到 `logs\launcher-server.log`。
  用 `.cmd` 而不是直接 `Process.Start`，是为了让 java 的输出落到文件：父进程（全信任扩展）退出后
  管道关闭会把服务端带走。
- `serverStart` 只等 1.2 秒就返回，那时 JVM 刚起步，局域网地址和日志还没出来。
  页面在开服后 4 秒补一次刷新，之后每 10 秒静默刷一次（只在服务端运行中、且停在联机页时才刷）。
- 首次开服 Windows 会弹防火墙询问，**点「允许」局域网里的人才能连**；这条也写在界面上了。

### 前置依赖自动安装

- 安装模组时读 Modrinth 的 `dependencies`，只跟 `dependency_type == "required"` 走 BFS（`MaxDepth = 3`，
  `visited` 去重），装完把依赖 id 换成项目名回报「已自动补上前置：Sodium」或「有 N 个前置没找到」。
- 当前版本没有匹配构建时会退回「不限版本」再找一次，避免因为一个小版本差异整条链断掉。

### 种子地图预览

- 存档列表来自当前实例的 `saves\*`，种子从 `level.dat` 读：gzip 包 NBT，**大端序**（`BinaryReader` 是小端，
  所有多字节整数要自己拼）。1.16 起种子在 `WorldGenSettings.seed`，`RandomSeed` 已经没了，两条都要试。
- 地图交给 **Edge 的 `--app` 窗口**渲染：`msedge.exe --app=<url> --window-size=1280,940`，
  没有地址栏，看起来就是一个独立的预览窗口，内核是 Chromium，Chunkbase 一切正常。
  - **为什么不嵌在界面里**：UWP 的 `WebView` 是旧 EdgeHTML 内核，现代版 Chunkbase 用 ES module + WASM + 精灵图，
    实测两种表现——要么加载后直接退回站点首页（带 hash 也进不去地图），要么报 `spriteLoadError`；
    UWP 也不支持 WebView2。这不是参数没调对，是内核版本的问题。
  - 试过在**全信任扩展里开一个 WPF + WebView2 窗口**（包是本地缓存的 1.0.3179.45）：代码能编译，
    但 WPF 的自带字体资源（`fonts/*.compositefont`）在 UWP 打包的 `CompileXaml`/CoreRuntime 资源提取阶段
    直接报「无法序列化」，整个 msix 打不出来。为一扇窗口把打包链搞坏不值得，退回 Edge 方案。
  - 网址带 `platform=java_1_<minor>`（1.21.1 → `java_1_21`），不然站点默认按最新版画，地形算法差得远。
  - 加载失败时给兜底面板 + 「在浏览器打开」。
- 存档图标复制到 LocalState 时**文件名必须是 ASCII**：`ms-appdata:///` 的 URI 里带中文时
  `BitmapImage` 直接解码失败（实测 `world-新的世界-xxxx.png` 坏掉），现在用目录名 MD5 前 8 位兜底。

## 跨网联机：陶瓦 / FRP / VoxLink

局域网房间解决「同一个路由器下」；跨网、跨省、跨运营商这三条渠道是另一回事。

### 陶瓦联机（Terracotta 0.4.2）

- 官方 Rust 二进制 + 内嵌 EasyTier。启动器只做三件事：下载并校验、起进程、调它自己的本地 REST
  （`/state/ide` → `/state/scanning` → 轮询 `/state`）。**不修改二进制**，AGPL 方面是干净的进程间调用。
- 它自己嗅探 4445 上的原版 LAN 广播（`[MOTD]..[/MOTD][AD]端口[/AD]`），扫到端口后转 `host-ok` 并
  生成联机码 `U/XXXX-XXXX-XXXX-XXXX`（base-34）。房间码与 HMCL / PCL 的陶瓦房间互通。
- 实测路径：下载 8,135,914 字节（gh-proxy 镜像，4.6s，SHA256 与官方 digest 一致）→ 起进程 →
  `Rocket has launched from http://127.0.0.1:PORT` 解析端口 → 开房 → 拿到 `U/CJ3G-31A4-L8AL-1WER`、
  `U/YVA0-J703-5L1P-N7N0` → 停止后进程退干净。
- 两个已知坑：
  - **单实例**（全局 mutex）。HMCL 开着陶瓦时再开拿不到锁，启动器把原因直说，不假装在启动。
  - **联机码 ≠ 一定能连上**。它要连 EasyTier 公共中继；本机 DNS 解析不到 `easytier.cn` / `easytier.top`
    时会进 `exception`。界面把 phase 翻成人话（「与陶瓦中继的连接被断开，检查 DNS 或换网络」），
    不再甩英文状态码。
- 长命进程交给 `--daemon net` 守护进程（下面「守护进程」一节）。

### FRP 内网穿透（frp 0.72.0）

- 用官方 `frpc`，生成 TOML：`serverAddr` / `serverPort` / `auth.token` / `transport.heartbeat*` / 一条 tcp proxy。
  需要自备公网 `frps`（`bindPort` 默认 7000，1 核 1G 够）。
- 成功判定看日志里同时出现 `login to server success` 和 `start proxy success`，不看端口猜。
- 实测：本机起 `frps(7000)` + `frpc`，把 `25599` 映射到 `26000`，另一进程透过隧道收到
  `HELLO-FROM-MC-SERVER` 并回显 `ECHO:FRP-E2E-TEST`。

### VoxLink（Modrinth 联机模组）

- **和上面两个不是一类东西**：VoxLink 是客户端模组，双方都要装、版本与加载器要对得上；
  房主在游戏里「对局域网开放」→ 点 VoxLink 建房间拿房间码，朋友输码走 P2P。
- 只支持 Fabric / Forge / NeoForge；纯原版、Quilt、OptiFine 装不了，界面直接写出来。
- 实测：从 Modrinth 装上 `voxlink-1.2.2-1.21_1.21.5-fabric.jar`（990,967 字节，314 个条目，
  `fabric.mod.json` 里 `id=voxlink`），前置自动补齐。

### 守护进程（架构约束催生的设计）

helper 是「一条命令一个短进程」，命令返回进程就退。陶瓦和 frpc 要一直活着，塞进命令进程会被回收
（日志里能看到 `Releasing global mutex`）。所以拆出 `--daemon net`：

- 命令只投递意图写 `data/net-want.json`（带自增 `Seq`），守护进程执行并把状态写 `data/net-status.json`，
  前端轮询状态文件；`WaitAsync` 300ms 一次、拿到 `Error` 立刻抛。
- 守护进程**只按 pid 判活**，不按「多久没刷新」判活——否则它执行 45 秒开房任务时会被当成死了，
  再拉起第二个，两个抢同一个 want 文件（这个 bug 真出现过，x86 版开房超时就是它）。
- 守护进程启动时起点取 `ReadStatus()?.LastSeq` 而不是 `ReadWant()?.Seq`，否则会把刚投递的指令当成已处理。

## 下载：断点续传 / 自动换源 / 哈希校验

三件事都在 `HttpService`，四端共用（Android 是 Kotlin 侧的等价实现 `GHttp.DownloadAsync`）。

- **断点续传**：先 `Range: bytes=N-` 探 `206 Partial Content`，命中就接着写 `.part`；没命中整份重下；
  `416` 说明本地 `.part` 比远端还长（多半上次下坏了），删掉重来。
- **自动换源**：同一文件准备镜像 + 官方 + 反查出的原始地址（assets / maven 那一套）；
  `SourceHealth` 按 host 记失败次数排序，连续失败多的排后面，成功一次回血。换源对上层透明。
- **哈希校验**：SHA1 与（有的话）SHA256 都校；不过就删 `.part` 换源，不会把错文件续成更大的错文件。

实测用 `tools/DownloadCheck` 自检工程（本地 HTTP 服务器 + 四个场景）：

| 场景 | 结果 |
| --- | --- |
| `ok` | 正常下载 24ms |
| `resume` | 先断流再续传 25.3s，服务器统计 `range:1` —— 真的发了 Range，只传剩余部分 |
| `switch` | 首选源 500，自动切备用源 965ms 成功 |
| `corrupt` | 服务器返回错内容，按预期失败、文件不落地、错误里写明 sha256 不一致 |

## 下载栏：切页面不打断下载

主窗口底部常驻一条下载栏，四端都有。它挂在主窗体上、不属于任何页面——这是重点。

以前的下载写在页面的 `async` 方法里，进度也写回页面控件。Win7 切页面是 `Controls.Clear()`，
UWP 是 `Frame` 导航重建，页面一没进度就没人显示了。线程其实还在跑，但看起来就是「下载被切断」。

现在任务归 `DownloadCenter`（UWP 是 `DownloadHub`），页面只负责提交和等结果：

- **收起态**：任务名 · 当前阶段 / 进度条 / 百分比 / 剩余时间（估不出时显示已用）/ 取消 / 展开
- **展开态**：任务列表（排队、失败、刚完成的都在），可选中重试或取消，另有清空与查看记录
- **串行执行**：一次一个，后面排队。并发会抢带宽，也会让两个任务抢同一个 `.part`
- **落盘**：`data/downloads.json`。重启后历史还在；上次没跑完的标成「上次退出时未完成」，不会永远挂着 37%
- **完成通知**：托盘气泡，窗口最小化也能看到结果

顺带修掉一个「假卡死」：装版本时第一阶段是下客户端 jar（1.20.1 是 22MB），原来只在开头报一次 0%，
下载期间没有任何中间值，界面上 0% 钉三十多秒。现在客户端下载接了字节进度（250ms 节流），
依赖库与资源那一批也从「完成几个文件」改成按文件大小加权。

实测：本地造了一个 16MB、限速 400KB/s 的源，任务耗时 **44.26 秒**；期间把界面从「启动台」切到「联机」，
进度 23% → 55% → 84% 继续走，最后「已完成」，文件 16,777,216 字节且内容与源一致。
真实安装 `fabric:1.20.1` / `vanilla:1.20.1` 走同一条队列，栏里逐段显示
「下载客户端 → 下载依赖库 → 下载资源文件」。失败也照实显示（例如 Fabric meta 被掐断时写明 URL），可点重试。

## 已知限制

- **正版登录需要账号拥有 Java 版**：登录用的是 Minecraft 官方 client id，能进正版验证服务器；
  但必须有正版档案，没有档案会在「取档案」这一步被拦下并给出提示。WinUI 3 版界面尚未接入这套流程（只有 UWP 版有账户页）。
- **模组源只有 Modrinth**：CurseForge 需要 API Key，未接入。
- **NameMC 没有公开接口**：广场页面整站 Cloudflare，服务端抓不到（curl / `HttpClient` 一律 403）；
  能直连的只有 `s.namemc.com` 的图片。所以「热门榜单」是随版本内置的快照，
  想跟进最新榜单要重新抓一次 `Helper\skins-catalog.json`（`tools\build-skin-catalog.py` 就是干这个的）。
  任意单张皮肤不受影响：粘贴链接或 id 就能下载。
- **种子预览依赖 Chunkbase + Edge**：地图在 Edge 的 `--app` 窗口里渲染（UWP 的 WebView 内核太旧跑不了），
  没装 Edge 时退回默认浏览器；站点改版或限流时预览也会失败，界面给「在浏览器打开」兜底。
- **房间的跨网访问要自己映射端口**：启动器只负责开服和报地址，路由器端口映射是网络环境的事。
- **本地皮肤要装 CustomSkinLoader**：文件放进 `LocalSkin\` 只是素材，真正把皮肤贴到玩家模型上的是 CSL 模组；
  没装的时候账户页会提示，并可以一键从 Modrinth 装到当前 `mods\`。
  装好后由 CSL 渲染，所以换 MC 版本时要重装对应构建（否则 CSL 会被加载器拒载，崩溃卡片会直接点名它）。
- **CSL 15.x 需要原版 extra jar 在 classpath 上**：启动器已经自动加好（见上面的
  「CustomSkinLoader 在 NeoForge 1.21.1 上闪崩的原因」）。如果你换成别的启动器跑同一个游戏目录，
  要自己确认 `client-<版本>-<时间戳>-extra.jar` 在 `-cp` 里，否则 CSL 会把游戏版本当成 0 然后崩。
- **离线翻译是术语直译**：本机没有 Ollama 时用的是内置离线词库，能看懂大意，但句子会比较生硬；
  描述里的代码、命令、URL 会原样保留。
- **`mods/` 是共享目录**：所有版本共用一个模组文件夹。给 1.21.1 装的 Sodium 放到 26.3 上会因版本不匹配
  被 Fabric 拒绝加载（崩溃分析会提示这一点）。需要多版本并存时请手动只保留匹配的模组。
- **整合包会铺到共享游戏目录**：装完会改 `LastVersionId` 并覆盖同名 config。装之前确认当前目录是你想玩的那份。
- **Quilt 整合包只能装文件**：加载器安装器只实现了 Fabric / Forge / NeoForge / OptiFine，Quilt 整合包会把文件铺好但不会装 Quilt 本身。
- 极老版本（1.6 以前）的资源映射（virtual/resources）已实现；这类版本只认 Java 8，启动器会提示并
  支持一键补装，但不会自动静默下载。
- 下载源默认官方；BMCLAPI 镜像若不可用会自动回退官方源。NeoForge 的仓库恒定走镜像。

## 免责声明

本项目仅用于学习 WinUI 3 与启动器原理，与 Mojang / Microsoft 无关，不包含任何游戏资源。
请购买正版 Minecraft，离线模式仅供本地测试。
