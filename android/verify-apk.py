#!/usr/bin/env python3
"""APK 出包自检：确认三样最容易翻车的东西都在。

1. lib/arm64-v8a/libtessera_boot.so 里必须有这两个 JNI 符号
   （Java 侧声明 native 方法，符号名对不上就是 UnsatisfiedLinkError，
    而且是「一打开就闪退」那种最难查的闪退）。
2. classes.dex 里 TesseraApp 必须只出现一次
   （AndroidJavaSource 曾经同时进 classes.zip 和绑定 jar，R8 直接拒绝构建）。
3. libassembly-store.so 必须存在且非空
   （这里装着 R2R 预编译镜像；它是「打开就闪退」的元凶所在，
    镜像与程序集不匹配时 CoreCLR 加载即 abort。）

用法：python verify-apk.py <apk路径>
"""
import hashlib
import re
import sys
import zipfile

BOOT_SO = 'lib/arm64-v8a/libtessera_boot.so'
MAIN_SO = 'lib/arm64-v8a/libtessera.so'
STORE_SO = 'lib/arm64-v8a/libassembly-store.so'

REQUIRED_SYMBOLS = (
    b'Java_com_tessera_launcher_TesseraApp_tesseraBootSetPath',
    b'Java_com_tessera_launcher_TesseraApp_tesseraBootNote',
)

# 这些库绝不能出现在 libxamarin-app.so 的 native_libraries 表里。
#
# .NET Android 的 mono.android.Runtime.initInternal 会遍历那张表逐个
# System.loadLibrary。Pojav/FCL 的库（libpojavexec、libbytehook、libgl4es…）
# 是给游戏 JVM 用的，JNI_OnLoad 只认 org/lwjgl/glfw/CallbackBridge，
# 被 ART 加载时必然 abort/SIGSEGV —— 进程在托管代码执行之前就死了，
# 这就是「点图标立刻闪退、什么日志都没有」的头号根因。
#
# libtessera_boot.so 同样不能在里面：它的信号处理器必须晚于 CoreCLR 初始化
# 才安装，被抢先自动加载的话会被 CoreCLR 覆盖，而且构造函数不会重跑。
#
# 处理办法是把这张表里的库名首字符 l 改成 z（长度不变），
# 运行时找不到 → 抛异常被 initInternal 吞掉 → 应用正常启动；
# lib/ 目录下的真实文件没动，游戏 JVM 照旧能 dlopen。
FORBIDDEN_IN_AUTOLOAD = (
    b'libandroidnsbypass.so',
    b'libawt_headless.so',
    b'libbytehook.so',
    b'libc++_shared.so',
    b'libfcl.so',
    b'libgl4es_114.so',
    b'liblinkerhook.so',
    b'libopenal.so',
    b'libpojavexec.so',
    b'libtessera_boot.so',
)

# libtessera.so 故意留在表里：它是我们自己的桥，JNI_OnLoad 只返回版本号。
ALLOWED_IN_AUTOLOAD = (b'libtessera.so',)


def sha1(data: bytes) -> str:
    return hashlib.sha1(data).hexdigest()[:16]


def main(path: str) -> int:
    fails = []
    with zipfile.ZipFile(path) as z:
        names = set(z.namelist())

        print(f'== {path}')
        print(f'   条目 {len(names)} 个')

        # ── 1. 启动期崩溃捕获库 ────────────────────────────────
        if BOOT_SO not in names:
            fails.append(f'缺少 {BOOT_SO}')
        else:
            data = z.read(BOOT_SO)
            print(f'   {BOOT_SO}  {len(data)} 字节  sha1={sha1(data)}')
            for sym in REQUIRED_SYMBOLS:
                if sym in data:
                    print(f'      ✔ 符号 {sym.decode()}')
                else:
                    fails.append(f'{BOOT_SO} 缺少符号 {sym.decode()}')

        # ── 2. 主 native 桥 ────────────────────────────────────
        if MAIN_SO in names:
            data = z.read(MAIN_SO)
            print(f'   {MAIN_SO}  {len(data)} 字节  sha1={sha1(data)}')
        else:
            fails.append(f'缺少 {MAIN_SO}')

        # ── 3. R2R 镜像所在库 ──────────────────────────────────
        if STORE_SO in names:
            data = z.read(STORE_SO)
            print(f'   {STORE_SO}  {len(data)} 字节  sha1={sha1(data)}')
            if len(data) < 1_000_000:
                fails.append(f'{STORE_SO} 体积异常小，R2R 镜像可能没打进去')
        else:
            fails.append(f'缺少 {STORE_SO}')

        # ── 4. TesseraApp 唯一性 ───────────────────────────────
        dex = [n for n in names if re.fullmatch(r'classes\d*\.dex', n)]
        count = 0
        for n in dex:
            data = z.read(n)
            count += data.count(b'Lcom/tessera/launcher/TesseraApp;')
        print(f'   dex 文件 {len(dex)} 个，TesseraApp 描述符出现 {count} 次')
        if count != 1:
            fails.append(f'TesseraApp 出现 {count} 次（应为 1）')

        # ── 4b. native 自动加载表必须已剥离 ─────────────────────
        # 表在 libxamarin-app.so 里。任何一个不该被 ART 自动加载的库
        # 还留在表里，包一装上就会闪退 —— 这是最容易漏掉的一步。
        app_so = 'lib/arm64-v8a/libxamarin-app.so'
        if app_so not in names:
            fails.append(f'缺少 {app_so}')
        else:
            blob = z.read(app_so)
            leaked = [n.decode() for n in FORBIDDEN_IN_AUTOLOAD if n in blob]
            if leaked:
                print(f'   ✘ 自动加载表里还留着：{", ".join(leaked)}')
                fails.append('native 自动加载表没剥离干净 —— 这个包一装上就闪退')
            else:
                print('   ✔ native 自动加载表已剥离干净')
            for n in ALLOWED_IN_AUTOLOAD:
                if n in blob:
                    print(f'   ✔ 自动加载表保留 {n.decode()}')

        # ── 5. 托管程序集与 R2R 镜像 ───────────────────────────
        # .NET 9+ 的 Android 打包不再把托管程序集散成独立文件，
        # 全部塞进 libassembly-store.so（zstd 压缩），
        # 所以只能在里面查名字。
        if STORE_SO in names:
            store = z.read(STORE_SO)
            for want in (b'Tessera.Android.dll', b'Tessera.Android.r2r.dll'):
                if want in store:
                    print(f'   ✔ 程序集库里含 {want.decode()}')
                else:
                    fails.append(f'程序集库里没有 {want.decode()}')

    print()
    if fails:
        print('✘ 自检未通过：')
        for f in fails:
            print('   · ' + f)
        return 1
    print('✔ 自检全部通过')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
