#!/usr/bin/env python3
"""核对 R2R 预编译镜像与托管程序集是否配套。

背景：「一打开就闪退」的真正根因是**陈旧 R2R 镜像**。
增量构建时 obj/ 里残留着上一轮的 R2R 镜像，打出来的
libassembly-store.so 里是「旧 R2R + 新程序集」。CoreCLR 加载程序集时
要核对 R2R 头里记录的 MVID，对不上直接 abort()，进程当场死掉，
托管层一行代码都没跑到 —— 于是没有任何日志。

【检测原理】
R2R 镜像由托管程序集编译而来，头里的 ModuleInfoRow 记录了该程序集的
MVID。所以：

    新的程序集 + 旧的 R2R  →  新程序集的 MVID 在旧 R2R 里找不到
    新的程序集 + 新的 R2R  →  MVID 恰好出现一次

只要在 R2R 镜像里找不到当前程序集的 MVID，就说明镜像是陈旧的，
CoreCLR 起来就会 abort。这个检查能在**构建阶段**把闪退拦下来，
不用再等真机闪一次才发现。

用法：
    python check-r2r.py <R2R镜像> <托管程序集>
"""
import struct
import sys


def read_mvid(d):
    """从托管程序集（PE/CLI）里取 MVID（#GUID 流里的 GUID）。

    元数据根布局：
        'BSJB'(4) Major(2) Minor(2) Reserved(4) VersionLength(4)
        Version(VersionLength, 4 字节对齐) Flags(2) Streams(2)
        StreamHeader[]: {Offset(4) Size(4) Name(以 0 结尾, 4 字节对齐)}
    """
    bsjb = d.find(b'BSJB')
    if bsjb < 0:
        return None
    vlen = struct.unpack_from('<I', d, bsjb + 12)[0]
    p = bsjb + 16 + vlen
    _flags, nstreams = struct.unpack_from('<HH', d, p)
    p += 4
    for _ in range(nstreams):
        off, size = struct.unpack_from('<II', d, p)
        p += 8
        name = b''
        while d[p] != 0:
            name += bytes([d[p]])
            p += 1
        p += 1
        p = (p + 3) & ~3          # 流名按 4 字节对齐
        if name == b'#GUID':
            # #GUID 流通常只有 16 字节，就一个 GUID —— 那就是 MVID
            return d[bsjb + off:bsjb + off + 16]
    return None


def main(r2r_path, assembly_path):
    r2r = open(r2r_path, 'rb').read()
    asm = open(assembly_path, 'rb').read()

    mvid = read_mvid(asm)
    if not mvid:
        print('✘ 托管程序集里读不出 MVID：' + assembly_path)
        return 1
    print(f'== 托管程序集 {assembly_path}')
    print(f'   {len(asm)} 字节  MVID {mvid.hex()}')

    print(f'== R2R 镜像 {r2r_path}')
    hdr_count = r2r.count(b'RTR\x00')
    print(f'   {len(r2r)} 字节  RTR 头 {hdr_count} 处')

    n = r2r.count(mvid)
    if n == 1:
        print('   ✔ MVID 恰好出现一次 —— 镜像与程序集配套')
        return 0
    if n == 0:
        print('   ✘ R2R 镜像里没有这个程序集的 MVID')
        print('     → 镜像是陈旧的！这正是「一打开就闪退」的元凶')
        print('     → 删掉 obj\\ 与 bin\\ 全清重建，或用 build-apk.ps1（默认全清）')
        return 1
    print(f'   ✘ MVID 出现了 {n} 次，镜像结构异常')
    return 1


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1], sys.argv[2]))
