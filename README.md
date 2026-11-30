# Tessera Launcher

A Minecraft launcher for Windows, packaged as an MSIX app. The UI runs in an
AppContainer shell; anything that touches the disk or starts a process goes
through a full-trust helper process that ships inside the same package.

This repository holds the x64 build. It is a personal project, written to learn
the WinUI 3 / UWP app model and how the launcher side of Minecraft actually
works. It contains no game files and is not affiliated with Mojang or Microsoft.

| | |
| --- | --- |
| Package | `Tessera.Launcher` 1.0.0.0, x64 |
| Target | Windows 10 1809 or newer, Windows 11 |
| Runtime | self-contained (.NET 9); a JRE is required for the game itself |
| Size | ~42 MB |

## Install

The package is signed with a self-signed certificate, so Windows will refuse it
until that certificate is trusted. Either run `install.bat`, which does the
following two steps for you, or do them by hand.

1. Trust the certificate (administrator PowerShell, once):

   ```powershell
   Import-Certificate -FilePath .\MineLauncher.cer `
       -CertStoreLocation Cert:\LocalMachine\TrustedPeople
   ```

2. Install:

   ```powershell
   Add-AppxPackage .\Tessera.Launcher.msix
   ```

The `.msix` is not stored in the repository. It is a 42 MB binary and GitHub's
API refuses blobs that large, so it is published as a release asset instead:

- [Tessera Launcher 1.0.3 (x64)](https://github.com/AwA1-1/tessera-launcher/releases/download/v1.0.3/Tessera.Launcher-1.0.3-x64.msix)

`install.bat` looks for `Tessera.Launcher.msix` next to itself and downloads it
from the latest release when the file is missing, so a fresh clone is still a
double-click install. The download is verified against the SHA-256 digest that
GitHub records for the asset, and a mismatch aborts the install instead of
registering a broken package.

If the certificate route is blocked by policy, `install.bat` falls back to
registering the package in developer mode, which produces the same package
identity. Uninstalling through Settings → Apps leaves your `data` and `game`
folders alone.

You need a JRE to actually run the game. The launcher detects what is installed
and can download JDK 8 / 17 / 21 for you; 1.20.5 and newer need 21, older
versions need 8.

## What it does

### Version library

Reads Mojang's official version manifest directly (900+ versions, including the
old alpha/beta builds and the April Fools releases). Search, filter by release
type, sort, install, reinstall, repair, delete. April Fools versions are marked
so you know what you are getting into.

### Instances

An instance *is* the thing you installed — a vanilla version, a loader build, or
a modpack. Installing any of them creates a new instance, which is what gives you
version isolation.

Every instance is its own game directory under `instances\<slug>\` with separate
`mods`, `saves`, `config` and skin folders. `versions`, `libraries` and `assets`
are shared through NTFS directory junctions rather than copied, so a second
instance does not cost another few hundred MB. Deleting an instance detaches the
junctions first, which is the difference between removing one instance and
removing every shared version by accident. Folder names are ASCII-only (old
Forge builds mis-read non-ASCII paths); the display name can be anything.

- **Installing a modpack** creates an instance named after the pack and writes
  the mods and overrides into that instance's own directory, so a second pack
  cannot mix its mods into the first one. The instance records the pack name and
  the cached `.mrpack`, and installing the same pack again updates that instance
  instead of creating another.
- **Installing a vanilla version or a loader** creates an instance too. If an
  instance already uses that version (a reinstall, or a pack that needs it),
  nothing new is created — and the default instance does not count, it is only
  the home of the shared files.
- **Deleting a version deletes the instances that use it**, files included.
  This is the fix for the bug where deleting a modpack made it disappear from the
  UI while its mods stayed on disk: the delete used to remove only
  `versions\<id>`. The default instance cannot be removed, so only its version
  reference is cleared.
- **Deleting an instance also deletes the cached `.mrpack`**, and only when that
  file really sits under `data\packs\`.

### Installing a version

Client jar, libraries, native extraction, asset objects and log config are all
downloaded in one pass with SHA-1 verification. Existing files are checked
before they are reused, so clicking install a second time is also how you repair
an installation: a file that fails its size or header check is deleted and
fetched again.

### Loaders

Fabric, Forge, NeoForge and OptiFine, installed through each project's own
installer in headless mode. Afterwards the loader version is flattened into a
self-contained description (parent libraries and arguments merged, vanilla
client jar copied in), the launch plan is generated once to confirm the
classpath is complete, and only then is the now-unreferenced vanilla version
removed. If any step fails the vanilla version is kept, so a bad install cannot
leave you with nothing to launch.

### Content: five kinds

The library page has five tabs, and both recommendations and search follow the
selected tab:

| Tab | Modrinth type | Installs into |
| --- | --- | --- |
| Mods | `mod` | `mods\` |
| Modpacks | `modpack` | unpacked into the game directory |
| Shaders | `shader` | `shaderpacks\` |
| Resource packs | `resourcepack` | `resourcepacks\` |
| Data packs | `datapack` | `datapacks\` |

The page opens with a download-ranked list, so you do not have to type anything
first. Shaders, resource packs and data packs are queried without a loader
facet. If the selected Minecraft version has no matching build, the search falls
back to all versions and says so in the status line. Each row shows the project
icon; projects without one fall back to their initial. Installed items can be
enabled, disabled (`.disabled` suffix) or removed.

There is a detail page per project: icon, author, licence, last update, download
and follower counts, supported versions, loaders, client/server requirements,
plus install, translate and open-in-browser.

### Loader-aware filtering

Putting a Forge mod into a Fabric `mods` folder installs fine and then crashes
the game, so the mods tab filters by the loader of the selected version:

1. the version carries its own loader — use it;
2. the version is vanilla but a loader build of the same Minecraft version is
   installed — use that set (OR within the facet array);
3. neither — fall back to the most recently installed loader build and say the
   Minecraft version differs;
4. no loader at all — no filter, with a hint to install one first.

The button next to the heading temporarily lifts the loader filter. It only
lifts the loader: the Minecraft version stays pinned, because mixing 1.12 mods
into a 1.21 list crashes just as reliably. The jar that gets downloaded always
follows a single primary loader, so lifting the filter cannot write another
loader's build into `mods\`.

### Required dependencies

When a mod is installed, Modrinth's `dependencies` are walked breadth-first over
`required` entries only (depth limit 3, visited set for cycles). The result is
reported as "added required dependency: Sodium" or "N required dependencies not
found". If there is no build for the current version the lookup retries without
the version facet, so one minor version difference does not break the chain.

### Modpacks

A `.mrpack` is a zip with a `modrinth.index.json` listing every file to download
(direct URL plus SHA-1) and an `overrides/` folder. Installing one: read the
index, install the loader it asks for (vanilla first if missing), download every
entry that is not `env.client = unsupported` with SHA-1 checks, then unpack
`overrides/` and `client-overrides/` in that order. Modpacks are unpacked into
the current game directory, which is confirmed before starting.

### Accounts

Microsoft login using Minecraft's own client id, through the
`login.live.com` authorization code flow, so no Azure app registration and no
Mojang review is involved. The authorization page is opened with the system web
authentication broker; if that is blocked, the launcher falls back to opening a
browser and pasting the redirect URL.

Token chain: Microsoft access token → Xbox Live → XSTS → Minecraft access token
→ profile (name, UUID, skins, capes). Credentials live in `data\session.json`
including the refresh token, renewed as needed, deleted on sign-out. A signed-in
launch injects `--uuid`, `--accessToken`, `--userType msa` and `--xuid`, so
online servers accept it. Signed out, it launches offline as usual.

### Skins and capes

For a Microsoft account: upload a 64×64 or 64×32 PNG, choose classic or slim
arms, switch between the capes the account owns, or hide the cape. For an
offline profile there is no Mojang-side storage, so local skins go through
CustomSkinLoader's `LocalSkin` folder (`skins`, `capes`, `elytras`, one PNG per
player name). The launcher maintains `CustomSkinLoader.json` with `LocalSkin`
first in the load list and leaves any existing skin-site entries untouched; a
corrupt file is backed up before being rebuilt. If CustomSkinLoader is not
installed the page says so plainly and offers to install it from Modrinth.

### Skin library

Two sources: NameMC's skin gallery (downloaded into the library) and local PNG
files. Library entries live in `data\skins\` with an `index.json`, deduplicated
by the first 12 hex digits of the SHA-1.

The gallery page itself is behind Cloudflare and cannot be fetched by the app,
so the catalogue ships as a snapshot inside the assembly (150 entries: id,
author, likes, age). The originals at `s.namemc.com/i/<id>.png` are unrestricted
and downloaded straight as 64×64 images, 24 at a time, cached in the package's
`LocalState`. Pasting a `namemc.com/skin/<id>` link or a bare id also works.

The preview is a software-rasterised 3D box character, no DirectX and no network
calls: vertex transform, perspective projection, back-face culling, per-face
depth sort, triangle rasterisation with perspective-correct UVs, alpha blending,
2× supersampling. Six cuboids (head, body, two arms, two legs), second layer
inflated by half a unit, alpha-tested. Dragging rotates the model, and the
preview renders at whatever size the panel is. Capes are previewed on a body
rather than floating in space.

### Player profiles

Multiple offline profiles in `config.json` (`Players` + `ActivePlayerId`).
Switching a profile renames the matching `LocalSkin` files so the skin follows
the name.

### Servers and LAN

Saved servers are checked against `api.mcsrvstat.us` for online count, version,
MOTD and icon; "join" uses `--quickPlayMultiplayer` where the version supports
it. "Create room" runs a real official server for the current instance: it
downloads `server.jar` for that version, writes `eula.txt`, overrides the
thirteen relevant `server.properties` keys and starts the JVM with its output
redirected into `logs\launcher-server.log` so the server survives the launcher
process exiting. The page refreshes the LAN address a few seconds after start
and then quietly every ten seconds while the server runs.

### Seed map preview

Worlds are listed from the current instance's `saves\*`, and the seed is read
from `level.dat` (gzip-compressed NBT, big-endian; both `WorldGenSettings.seed`
and the older `RandomSeed` are tried). The map is rendered by Chunkbase in an
Edge `--app` window, sized like a standalone preview with no address bar, pinned
to the right `platform=java_1_<minor>` parameter. UWP's own WebView is the old
EdgeHTML engine and cannot run the modern site; WebView2 is not available to
UWP apps. If Edge is missing the launcher falls back to the default browser.

### Onboarding

First start opens a seven-step guide: quick tour, file locations, Java check,
first version, library and mod filters, account and skins, ready. The file
location step creates `versions / libraries / assets / mods` immediately and
fails there and then if the folder is read-only, instead of half-way through an
install. The guide is versioned: adding a step only shows that step to existing
users, and it can be replayed from settings.

### Appearance

Eight accent colours, dark and light themes, optional wallpaper with adjustable
strength (0–85%, mapped to page opacity so a low setting only tints). Applied by
rebuilding the shell frame, which returns you to the page you were on. Theme
switching changes brush colours in place rather than replacing brush objects,
because styles capture brush instances when the resource dictionary loads.

### Crash analysis

After the game exits, the launcher reads only crash reports written during that
session — not a stale one from last week — and classifies the cause:
`OutOfMemoryError`, `UnsupportedClassVersionError`, `Mixin apply failed`,
missing mandatory dependencies, `ClassNotFoundException`, GLFW errors,
unrecognised JVM options. Patch failures (`did not modify any bytecode`,
`ignorePatchFailure`) are reported as a mod/game version mismatch rather than a
generic "a mod crashed". A Mojang session server returning HTML is reported as a
connection problem, not blamed on the mods folder. The last mod mentioned in the
log is treated as the suspect, read from its `fabric.mod.json` or `mods.toml`.
Where it makes sense the dialog offers a one-click action: disable the suspect
mod, raise the heap to 8192 MB, repair the version, or remove a conflicting
OptiFine.

### Local translation

Project descriptions can be translated. The chain degrades rather than fails:

1. a local model server — Ollama, LM Studio, Jan, LocalAI or llama.cpp over the
   OpenAI-compatible `/v1/models` and `/v1/chat/completions`, or a custom
   endpoint;
2. online machine translation — Microsoft Edge translator, then Google gtx,
   then MyMemory (can be turned off);
3. a bundled offline glossary of roughly 600 Minecraft and general terms, with
   automatic `-s/-es/-ed/-ing/-er/-est` forms, around 3000 entries in total.

Every stage passes a quality gate before its output is accepted: if more than
30% of a long line is still whole English sentences, or the Chinese character
ratio is under 42%, the stage counts as unfinished and the next one runs.
Loader and mod names (`Fabric`, `Forge`, `NeoForge`, `Sodium`, `Create`,
`OptiFine`) are masked as placeholders before sending, so "Fabric and Forge"
does not come back as "cloth and forging". Long paragraphs are split on sentence
boundaries rather than at a character count.

### CustomSkinLoader and the extra jar

CustomSkinLoader 15.x decides which game version it is patching by reading
`version.json` from the classpath, falling back to a protocol constant that was
removed in 1.21. With neither available it assumes a pre-1.14 version and its
older patch fails with `did not modify any bytecode`, taking `SkinManager` down
with it. The fix is to put the vanilla `client-<version>-<timestamp>-extra.jar`
back on the classpath, which contains no classes at all (only `version.json` and
assets), so it does not compete for the `minecraft` module. The launcher adds it
automatically and logs the fact. The same issue affects any mod that reads
`version.json` to detect the game version.

## Joining across networks: Terracotta / FRP / VoxLink

The built-in room feature covers players on the same LAN. Three more channels
handle the case where they are not.

**Terracotta 0.4.2** - the official Rust binary with embedded EasyTier. The
launcher only downloads and verifies it, starts the process, and drives its
local REST API (`/state/ide`, `/state/scanning`, then polls `/state`). The
binary is never modified, so calling it over HTTP stays on the right side of
the AGPL. It sniffs the vanilla 4445 LAN broadcast (`[MOTD]..[/MOTD][AD]port[/AD]`)
and turns `host-ok` into a room code such as `U/XXXX-XXXX-XXXX-XXXX`, which is
interoperable with HMCL and PCL rooms.

Two things worth knowing:

- It is single-instance via a global mutex. If HMCL already holds it, the
  launcher says so instead of pretending to start.
- A room code only means the room exists. The tunnel still needs a reachable
  EasyTier relay; when DNS cannot resolve `easytier.cn` / `easytier.top` the
  state goes to `exception`. The UI translates that into plain language rather
  than showing the raw state string.

**FRP 0.72.0** - ships the official `frpc` and generates a TOML with
`serverAddr` / `serverPort` / `auth.token` / `transport.heartbeat*` and one TCP
proxy. A public `frps` of your own is required. Success is decided by
`login to server success` plus `start proxy success` in the frpc log, not by
guessing that the port opened. Verified end to end on loopback: `frps` on 7000,
`25599` mapped to `26000`, a second process received `HELLO-FROM-MC-SERVER`
through the tunnel and echoed back.

**VoxLink** - a different kind of thing: a client-side mod. Both players install
it, versions and loader must match, the host opens the world to LAN, creates a
VoxLink room in game, and the guest joins with the room code over P2P. Fabric,
Forge and NeoForge only; vanilla, Quilt and OptiFine cannot use it and the UI
says so up front.

Because the helper is one short-lived process per command, Terracotta and frpc
run under a `--daemon net` daemon instead: commands write an intent to
`net-want.json` with a monotonic sequence number, the daemon executes it and
publishes `net-status.json`, and callers poll the state file. The daemon decides
liveness by PID only - judging by "how long since the last refresh" made a
45-second hosting task look dead and spawned a second daemon that fought over
the same intent file.

## Downloads: resume, source failover, hash checks

All three live in `HttpService` and are shared by every platform (Android has an
equivalent Kotlin implementation).

- **Resume** - probe with `Range: bytes=N-` and a `206 Partial Content` check,
  then continue writing `.part`. No 206 means start over. A `416` means the
  local `.part` is longer than the remote file, so it is discarded.
- **Source failover** - every file gets mirror, official and reverse-mapped
  original URLs. `SourceHealth` ranks by per-host failure count, so a host that
  keeps failing moves down the list and recovers after one success.
- **Hash checks** - SHA1 plus SHA256 when the source provides one. A mismatch
  deletes the `.part` and moves to the next source, so a bad file never grows
  into a bigger bad file.

Verified with the `tools/DownloadCheck` harness against a local HTTP server:

| Scenario | Result |
| --- | --- |
| `ok` | plain download, 24 ms |
| `resume` | stream cut then resumed, 25.3 s; server recorded `range:1`, proving a real Range request with only the remainder transferred |
| `switch` | primary source returned 500, failover to backup succeeded in 965 ms |
| `corrupt` | server served wrong bytes; failed as expected, no file left behind, error names the sha256 mismatch |

## The download bar

Every platform has a persistent download bar at the bottom of the main window. It lives on the
shell, not on a page, and that is the whole point.

Downloads used to run inside page `async` methods with progress written back to page controls.
Switching pages clears the Win7 content panel or rebuilds the UWP `Frame`, so the progress
disappeared. The thread kept running, but it looked like the download had been cut off.

Tasks now belong to `DownloadCenter` (`DownloadHub` on UWP) and pages only submit and await:

- **Collapsed**: task name and stage, progress bar, percentage, time remaining (falls back to
  elapsed when it cannot be estimated), cancel, expand.
- **Expanded**: the queue, failures and recent completions, with retry/cancel per row.
- **Serial**: one at a time, the rest queue up, so two tasks never fight over the same `.part`.
- **Persisted**: `data/downloads.json`. History survives a restart, and anything still running
  at exit is marked as interrupted instead of hanging at 37% forever.
- **Notification**: a tray balloon on completion, so the result is visible when minimised.

One "fake hang" went away with it: installing a version starts by downloading the client jar
(22 MB for 1.20.1), and that step used to report 0% once at the beginning and nothing afterwards.
It now reports byte progress (throttled to 250 ms), and the library/asset batches weight progress
by file size instead of counting finished files.

Verified with a local 16 MB source throttled to 400 KB/s: the task took **44.26 s**, and switching
the UI from Home to Multiplayer mid-flight left it running (23% → 55% → 84% → done, 16,777,216 bytes
matching the source). Real installs of `fabric:1.20.1` and `vanilla:1.20.1` go through the same queue
and show each stage in the bar; failures show the real error and can be retried.

## Architecture

```
[UWP shell · AppContainer]
        │ request JSON written to LocalState\ipc\jobs,
        │ then FullTrustProcessLauncher
        ▼
[LauncherHelper · full trust]  ← same package, windows.fullTrustProcess
        │ config, java.exe, downloads, crash analysis
        ▼
[game + data directories]      ← the sandboxed UI cannot reach these
```

One request JSON and one result JSON per operation, with progress and log lines,
polled by the UI every 300 ms. No long-lived socket and no AppService background
task, so either side can die without taking the other with it. Results carry a
data snapshot (installed versions, mods, config), which is why the UI process
needs no file-system permission at all — not even `broadFileSystemAccess`.

Task locking uses `<id>.lock` files. Locks are released on success and failure
alike; a lock with no result that has not been touched for 90 seconds is treated
as a zombie and taken over, and the UI reports "helper not responding" after 90
seconds instead of waiting out a 15-minute timeout.

## Build from source

Requires Visual Studio 2022 with the UWP workload, the .NET 9 SDK, and the
Windows 10 SDK.

```bat
uwp-native\build-all.ps1 -Platform x64
```

The script publishes the helper, rebuilds the shell, packs with `makeappx`,
unpacks the result to verify that `UwpShell.exe`, `resources.pri`,
`UwpShell.xr.xml`, `WinMetadata`, `helper\LauncherHelper.exe` and `Assets` are
all present, then signs with a self-signed certificate. Without .NET Native
installed the shell runs on the JIT, which works the same and starts a little
slower.

## Android

The launcher also ships as an arm64 APK for Android 7.0 and newer. It talks to
the game through an in-process JVM bridge, so the game window is drawn inside
the launcher rather than in a separate app.

- [Tessera Launcher 1.0.0 (Android arm64)](https://github.com/AwA1-1/tessera-launcher/releases/download/v1.0.2/Tessera.Launcher-1.0.0-arm64.apk)

Allow "install unknown sources" on the phone, then open the APK. It is signed
with the same certificate as the Windows package, so a build signed with the
same identity replaces it without an uninstall.

### Crash logs land in "Downloads" without a cable

There is no USB debugging involved. If the app dies, the next launch writes the
crash report to `Downloads / Tessera` through `MediaStore`, and the phone's own
file manager is enough to pull it off the device.

Three layers cover the failure modes:

1. **Early native capture.** `libtessera_boot.so` is loaded from the Java
   `Application` subclass in `attachBaseContext`, and its constructor installs
   signal handlers (`SIGSEGV`, `SIGABRT`, `SIGBUS`, `SIGILL`, `SIGFPE`,
   `SIGSYS`) before the Mono runtime comes up. The handler writes the fault
   context to the app's private directory and then **hands the signal back to
   the previous handler** — CoreCLR and ART both use `SIGSEGV` and `SIGTRAP`
   for null checks and stack probing, so stealing those signals during startup
   turns managed null references into a silent exit instead of a
   `NullReferenceException`.
2. **System exit history.** `ApplicationExitInfo` returns the full tombstone
   of the previous native crash, even for a process that died before any
   managed code ran.
3. **Automatic export.** On the next start `CrashExport.ExportPending` copies
   whatever the first two layers collected into `Downloads / Tessera`, with a
   timestamp in the filename. Settings also has an "export diagnostics" button
   that writes the complete diagnostic bundle to the same folder.

### Two causes of "it crashes the moment it opens"

Both were found the hard way and both are now guarded by the build.

**The native autoload table was not stripped.** `.NET for Android` walks
`ApplicationConfig.native_libraries` in `libxamarin-app.so` and calls
`System.loadLibrary` for every entry. The bundled Pojav and FCL libraries are
meant for the game JVM — their `JNI_OnLoad` only recognises
`org/lwjgl/glfw/CallbackBridge` — so ART loading them aborts the process
*before the first line of managed code*, which is why the crash log was always
empty. `tools/strip-native-autoload.py` removes them from the table, and the
build now runs it (plus `zipalign` and a re-sign) on every package.

**Stale build output.** An incremental build leaves the previous run's
ReadyToRun image in `obj\`, so `libassembly-store.so` ends up holding an old
R2R image next to a new assembly. CoreCLR verifies the MVID recorded in the
R2R header at load time, fails, and aborts. The build therefore does a clean
rebuild by default, and two gates block a bad package from ever shipping:

- `android/check-r2r.py` — checks that the R2R image and the managed assembly
  match. The test is that the assembly's MVID occurs exactly once in the image.
- `android/verify-apk.py` — checks the package: JNI symbols present,
  `TesseraApp` defined exactly once in the dex, `libassembly-store.so` present
  and non-empty, `Manifest` pointing at `com.tessera.launcher.TesseraApp`.

Either gate failing aborts the build.

## Known limitations

- **A Microsoft account must own Java Edition.** Login uses Minecraft's own
  client id, so online servers accept the session, but an account without a
  profile is stopped at the profile step.
- **Modrinth is the only content source.** CurseForge needs an API key.
- **NameMC has no public API.** The gallery page is behind Cloudflare, so the
  "popular" list is a snapshot bundled with the build. Single skins by link or
  id are unaffected.
- **Seed preview depends on Chunkbase and Edge.** The site changing or rate
  limiting will break the preview; the fallback is opening it in a browser.
- **Rooms need manual port forwarding** for players outside the LAN. The
  launcher starts the server and reports the address; the router is your side of
  the problem.
- **Local skins need CustomSkinLoader.** Files in `LocalSkin\` are only assets;
  the mod is what puts them on the model, and it has to be reinstalled per
  Minecraft version.
- **`mods\` is shared** between versions in the same instance. A Sodium build
  for 1.21.1 will be rejected by Fabric on another version; crash analysis
  points this out.
- **Modpacks unpack into the current game directory** and overwrite same-named
  config files.
- **Quilt packs install their files but not Quilt itself**; the four supported
  loaders are Fabric, Forge, NeoForge and OptiFine.
- **Offline translation is term-by-term**, readable but stiff.
- Very old versions (before 1.6) use the legacy asset layout, which is
  implemented; they require Java 8, which the launcher offers to install.

## Disclaimer

Written for learning purposes. Not affiliated with Mojang or Microsoft, and it
ships no game assets. Please buy Minecraft; offline mode is for local testing.
