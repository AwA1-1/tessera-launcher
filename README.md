# Tessera Launcher · 方块启动器

一个安静的启动器。不含游戏本体，不偷偷联网，也不假装什么都能修好。  
A quiet launcher. It don't ship the game, doesn't phone home, and won't pretend it can fix everything.

## 它到底干嘛的 / What it actually does

说穿了没什么神秘的。版本清单在 Mojang 服务器上，启动器照着清单把客户端 jar、一堆依赖库和资源文件拉下来，每个都拿 SHA1 对着验一遍，坏了就重下。启动的时候把这些拼成一条 Java 命令行，扔给 `java.exe`，然后就没它什么事了——剩下的都是游戏自己的事。

Nothing magic here. The version list lives on Mojang's server. We fetch the client jar, a bunch of libraries and asset files, check every one against SHA1, and re-download the bad ones. At launch we stitch all that into one Java command line, hand it to `java.exe`, and step aside. There is a lot of files involved, but that's basically the job.

装加载器（Fabric / Forge / NeoForge / OptiFine）走的是各自的官方安装器，静默装完。装好之后启动器把版本"拍平"——把父版本的东西并进来，变成自包含的，再确认没别人依赖它，才删掉原版。哪一步没把握，原版就留着。宁可多占点硬盘，也别删完就启动不了。

Loaders use their own official installers, quietly. After that we "flatten" the version — merge the parent's libraries and arguments in so it stands on its own — and only delete the vanilla copy once nothing else needs it. If any step looks unsure, vanilla stays. A few extra MB beats a launcher that just do nothing on click.

崩溃了它会翻日志和 crash-report 猜个原因（内存不够 / Java 太老 / 模组打架 / 缺依赖），给你一个能点的修复按钮。猜错了也会明说，不装懂。

When it crashes, it reads the logs and crash report and guess the cause (low memory, old Java, two mods fighting, missing library), then hands you a button that might fix it. If the guess is wrong, it says so instead of pretending.

UWP 版多绕了一圈：界面跑在沙箱里，碰不到磁盘、也起不了进程，所以这些脏活全交给同一个包里的全信任扩展。两边靠 JSON 文件传话，界面每 300 毫秒瞄一眼结果。没有长连接，一头挂了也不会把另一头拖下水。

The UWP build takes a detour: the UI runs in a sandbox and can't touch the disk or spawn processes, so a full-trust helper in the same package does the dirty work. The two talk through JSON files, with the UI peeking at the result every 300ms. No persistent connection, so if one side dies the other keeps breathing.

---

## 两种形态 / Two flavors

- **免安装 exe**：`app\MineLauncher.exe`，双击就跑，WinUI 3 + .NET 9。
- **UWP 包**：`uwp-native\`，MSIX、开始菜单磁贴，界面在沙箱、活在扩展里，x86 / x64 / ARM64 三种架构。
- **Portable exe**: `app\MineLauncher.exe`, double-click and go. WinUI 3 + .NET 9.
- **UWP package**: `uwp-native\`, MSIX with Start-menu tiles; sandboxed UI, full-trust helper. x86 / x64 / ARM64.

两边共用一份配置和游戏目录，来回切不会丢东西。翻译默认走本机小模型，不往外发——模组说明也没什么值得上传的。

Both share one config and game folder, so switching between them loses nothing. Translation runs on a small local model by default and never sends text out — mod descriptions aren't exactly state secrets.

---

## 上手 / Getting started

1. 双击 exe（想要磁贴就跑 `uwp-native\install.bat`）。
2. 设置里看看 Java 有没有，缺了点一下下载。老版本要 8，新版本要 21。
3. 版本库挑一个装。第一次会拉几百 MB，去倒杯水。
4. 启动台填个名字，启动。想玩模组就先装 Fabric / Forge，再去模组页搜。
5. Double-click the exe (or run `uwp-native\install.bat` if you want tiles).
6. Check Java in settings; download one if missing. Old versions want 8, new ones want 21.
7. Pick a version in the library and install. First run pulls a few hundred MB — go make tea.
8. Type a name on the home screen and launch. For mods, install Fabric / Forge first, then search in the mods tab.

---

## 一句实话 / One honest note

下载慢的时候它也会卡住，跟大家一样；它只是尽量把出问题的地方说清楚，别让你对着转圈圈发呆。安装包、依赖包和历次版本见 [GitHub Releases](https://github.com/AwA1-1/tessera-launcher/releases)。

It gets stuck on slow downloads too, same as everybody; it just tries to say what went wrong so you're not staring at a spinner for ten minutes. Installers, framework deps and older builds live over at [GitHub Releases](https://github.com/AwA1-1/tessera-launcher/releases).
