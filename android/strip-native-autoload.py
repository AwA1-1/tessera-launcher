#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
把「不该被 .NET 运行时自动加载」的原生库从 ApplicationConfig 的
native_libraries 表里摘掉。

背景（这是「打开 App 就闪退」的真正原因）：

    .NET Android 的 mono.android.Runtime.initInternal 会遍历
    libxamarin-app.so 里 ApplicationConfig.native_libraries 记录的每一个
    库名，逐个 System.loadLibrary。这份表是构建期按 @(AndroidNativeLibrary)
    生成的，与当前 ABI 无关 —— 所以打 x64 包时它同样列着 arm64 的那些库。

    我们随包的 Pojav/FCL 库（libpojavexec、libbytehook、libgl4es …）是给
    游戏 JVM 用的，它们的 JNI_OnLoad 只认 org/lwjgl/glfw/CallbackBridge。
    被 ART 加载时必然找不到，然后 abort()/SIGSEGV —— 进程在托管代码
    执行之前就死了，crash.log、错误页、native 捕获一个都来不及。

    loadLibrary 失败（找不到库）这条路是安全的：initInternal 会 catch
    UnsatisfiedLinkError 继续往下走。已在模拟器上实测。

做法：

    只改库名的首字符（l -> z），长度不变、文件布局不变，运行时
    loadLibrary("zibpojavexec") 找不到 → 抛异常被吞 → 应用正常启动。
    而 lib/arm64-v8a/libpojavexec.so 这个文件本身没动，游戏 JVM 仍然
    能按原名 dlopen。

用法：

    python tools/strip-native-autoload.py <apk> [--dry-run]
"""

import sys
import os
import zipfile

# 这些是给游戏 JVM 用的，绝不能被 ART 的 initInternal 自动加载。
# libtessera.so 故意不在列表里：它就是我们自己的桥，JNI_OnLoad 只返回
# 版本号，被提前加载无害，而且 DllImport 时更容易在 namespace 里找到。
#
# libtessera_boot.so 必须在列表里，原因和上面几个不同：
# 它靠 __attribute__((constructor)) 在 dlopen 的瞬间装信号处理器，
# 而它的加载时机必须**晚于 CoreCLR/Mono 初始化** ——
# CoreCLR 用 SIGSEGV/SIGTRAP 做空引用检查与栈溢出探测，
# 谁后装谁说了算。如果被 ART 的 initInternal 抢先自动加载，
# 我们的处理器会在 CoreCLR 装自己的之前就位，随后被 CoreCLR 覆盖，
# 等于白装；而且 dlopen 同一支库不会重跑构造函数，
# 后面再 System.loadLibrary("tessera_boot") 也补不回来。
# 所以必须让它**只能**由 Java 侧 attachBaseContext 里的
# System.loadLibrary("tessera_boot") 加载。
USER_LIBS = [
    "libandroidnsbypass.so",
    "libawt_headless.so",
    "libbytehook.so",
    "libc++_shared.so",
    "libfcl.so",
    "libgl4es_114.so",
    "liblinkerhook.so",
    "libopenal.so",
    "libpojavexec.so",
    "libtessera_boot.so",
]


def patch_blob(blob, names):
    """在 libxamarin-app.so 的字节流里把这些库名首字符改掉。

    返回 (新内容, [(库名, 命中次数)])。
    """
    data = bytearray(blob)
    report = []

    for name in names:
        raw = name.encode("ascii")
        # 首字符 l -> z，长度不变，C 字符串仍然完整
        poisoned = b"z" + raw[1:]
        hits = 0
        start = 0
        while True:
            pos = data.find(raw, start)
            if pos < 0:
                break
            data[pos:pos + len(raw)] = poisoned
            hits += 1
            start = pos + len(raw)
        report.append((name, hits))

    return bytes(data), report


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2

    apk = argv[1]
    dry = "--dry-run" in argv

    if not os.path.isfile(apk):
        print("找不到 APK: " + apk)
        return 2

    with zipfile.ZipFile(apk) as z:
        targets = [i for i in z.infolist()
                   if i.filename.startswith("lib/") and i.filename.endswith("/libxamarin-app.so")]

        if not targets:
            print("这个包里没有 lib/*/libxamarin-app.so，无需处理。")
            return 0

        patched = {}
        for item in targets:
            blob = z.read(item.filename)
            new_blob, report = patch_blob(blob, USER_LIBS)
            total = sum(n for _, n in report)

            print("=== %s ===" % item.filename)
            for name, n in report:
                if n == 0:
                    print("    %-26s 未出现（这个 ABI 可能没有它）" % name)
                else:
                    print("    %-26s 命中 %d 处，已改为 z%s" % (name, n, name[1:]))

            if new_blob != blob:
                if len(new_blob) != len(blob):
                    print("    !! 长度变了，放弃")
                    continue
                patched[item.filename] = new_blob
                print("    共改写 %d 处" % total)
            else:
                print("    无需改动")

        if dry:
            print("\n--dry-run：不写回文件。")
            return 0

        if not patched:
            print("\n没有需要改的内容。")
            return 0

        # 重写 zip：逐条复制，保持原有顺序与压缩方式
        tmp = apk + ".patched"
        with zipfile.ZipFile(apk) as zin, zipfile.ZipFile(tmp, "w") as zout:
            for item in zin.infolist():
                if item.filename in patched:
                    zout.writestr(item, patched[item.filename])
                else:
                    zout.writestr(item, zin.read(item.filename))

    os.replace(tmp, apk)
    print("\n已写回并覆盖: " + apk)
    print("注意：APK 内容变了，必须重新 zipalign + apksigner 签名。")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
