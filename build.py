#!/usr/bin/env python3
"""Build Elite for the MEGA65.

    python build.py                  build elite65.prg and elite65.d81
    python build.py --max            start with a maxed-out commander
    python build.py --art            redraw the dashboard first (needs numpy and Pillow)

Needs two things that aren't included:

  * The original source: git clone https://github.com/markmoxon/elite-source-code-commodore-64
    either in this folder or next to it, or use --original to say where it is
  * BeebAsm (https://github.com/stardot/beebasm), in this folder or on your PATH, or use --beebasm
"""
import argparse, glob, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(HERE, "tools")
sys.path.insert(0, TOOLS)
from pack import pack
import shade
import texture

ORIGINAL = "elite-source-code-commodore-64"
WORK = os.path.join(HERE, "build-output")
SRC = "1-source-files/main-sources/"
DIALS = 0x4A00                          # where the C64's dashboard goes in the artwork
OUT = "3-assembled-output/"
OPTIONS = """_VERSION=8
_VARIANT=2
_REMOVE_CHECKSUMS=TRUE
_MATCH_ORIGINAL_BINARIES=TRUE
_MAX_COMMANDER=%s
_FRAMECAP=2
"""


def find(name, given, places=()):
    if given:
        return given
    for p in places:
        hits = glob.glob(p)
        if hits:
            return hits[0]
    hit = shutil.which(name)
    if not hit:
        sys.exit("Can't find %s. Use --%s to say where it is." % (name, name))
    return hit


def run(*cmd):
    r = subprocess.run(cmd, cwd=WORK, capture_output=True, text=True, errors="replace")
    if r.returncode:
        sys.exit("%s failed:\n%s" % (os.path.basename(cmd[0]), (r.stderr or r.stdout)[-2000:]))
    return r.stdout


def labels(path):
    text = open(path).read()
    return {k.lstrip("."): int(float(v)) for k, v in re.findall(r"'([^']+)':\s*(-?[\d.]+)L?", text)}


def commander_checksums(data, start):
    """The game refuses to believe a commander file whose checksums are wrong."""
    ch, cy = 0x49, 0
    for i in range(0x49, 0, -1):
        ch = ch + cy + data[start + i + 7]
        cy, ch = ch >> 8 & 1, ch & 255
        ch ^= data[start + i + 8]
    ch3, cy = 0x49, 0
    for i in range(0x49, 0, -1):
        ch3 ^= i
        bit = ch3 & 1
        ch3 = ch3 >> 1 | cy << 7
        ch3 = ch3 + bit + data[start + i + 7]
        cy, ch3 = ch3 >> 8 & 1, ch3 & 255
        ch3 ^= data[start + i + 8]
    data[start + 0x52] = ch ^ 0xA9
    data[start + 0x53] = ch3
    data[start + 0x54] = ch


def write_d81(title, ident, files):
    """Make a 1581 disk image, which is what the MEGA65's disk drive uses."""
    at = lambda t, s: 256 * ((t - 1) * 40 + s)
    disk, free = bytearray(at(81, 0)), {t: set(range(40)) for t in range(1, 81)}
    name = lambda n: n.upper().encode().ljust(16, b"\xa0")
    free[40] -= {0, 1, 2, 3}
    disk[at(40, 3):at(40, 3) + 2] = b"\x00\xff"
    spare = iter([(t, s) for i in range(1, 40) for t in (40 - i, 40 + i) for s in range(40)])
    for n, (fname, data) in enumerate(files):
        blocks, last, first = [data[i:i + 254] for i in range(0, len(data), 254)], None, None
        for block in blocks:
            track, sector = next(spare)
            free[track].remove(sector)
            here = at(track, sector)
            if last is not None:
                disk[last:last + 2] = bytes([track, sector])
            first, last = first or (track, sector), here
            disk[here:here + 2 + len(block)] = bytes([0, len(block) + 1]) + block
        disk[at(40, 3) + 32 * n + 2:at(40, 3) + 32 * n + 32] = bytes([0x82, *first]) + name(fname) + bytes(9) + bytes([len(blocks) & 255, len(blocks) >> 8])
    disk[at(40, 0):at(40, 0) + 4] = bytes([40, 3, 0x44, 0])
    disk[at(40, 0) + 4:at(40, 0) + 0x1D] = name(title) + b"\xa0\xa0" + ident.upper().encode() + b"\xa03D\xa0\xa0"
    for half in (0, 1):
        b = at(40, 1 + half)
        disk[b:b + 7] = (b"\x28\x02" if half == 0 else b"\x00\xff") + b"D\xbb" + ident.upper().encode() + b"\xc0"
        for i in range(40):
            f = free[1 + half * 40 + i]
            disk[b + 16 + 6 * i:b + 22 + 6 * i] = bytes([len(f)]) + sum(1 << s for s in f).to_bytes(5, "little")
    return bytes(disk)


def make_program(beebasm, gma4, gma5, gma6, art, overlays, extra):
    """Pack everything into a single BASIC 65 program, which unpacks itself (see elite-m65-boot.asm)."""
    (p4, m4), (p5, m5), (pa, ma), (px, mx) = pack(gma4), pack(gma5), pack(art), pack(overlays)
    p6, m6 = pack(gma6, gma5, 0x6A00 - 0x1D00 - len(gma5))      # gma5 is already in memory by the time this is unpacked
    sizes = dict(SIZE4=len(p4), SIZE5=len(p5), SIZE6=len(p6), SIZEA=len(pa), TOP4=0x4000 + len(gma4) + m4,
                 TOP5=0x1D00 + len(gma5) + m5, TOP6=0x6A00 + len(gma6) + m6, TOPA=0x6A00 + len(art) + ma,
                 SIZEX=len(px), **extra, TOPX=0x6A00 + len(overlays) + mx,
                 END4=0x4000 + len(gma4), END5=0x1D00 + len(gma5), END6=0x6A00 + len(gma6), ENDA=0x6A00 + len(art),
                 ENDX=0x6A00 + len(overlays))
    with open(os.path.join(WORK, SRC, "elite-boot-sizes.asm"), "w") as f:
        f.write("".join(" %s = %d\n" % x for x in sizes.items()))
    with open(os.path.join(WORK, OUT, "packed.bin"), "wb") as f:
        f.write(p6 + p5 + pa + px + p4)
    for n in ("high", "boot"):
        run(beebasm, "-i", SRC + "elite-m65-%s.asm" % n)
    with open(os.path.join(WORK, OUT, "elite65.bin"), "rb") as f:
        return b"\x01\x20" + f.read()


def artwork():
    """The new artwork, and in between, the C64's dashboard with a gap after each character. The game draws on that one, and
    whatever changes shows through the new one"""
    with open(os.path.join(TOOLS, "art.bin"), "rb") as f:
        art = f.read()
    with open(os.path.join(WORK, "1-source-files/images/C.CODIALS.bin"), "rb") as f:
        old = bytearray((bytes(24) + f.read())[:2240])
    with open(os.path.join(TOOLS, "dials.txt")) as f:   # but without the things that the game draws
        for at, *new in (l.split() for l in f if not l.startswith("#")):
            old[int(at):int(at) + len(new)] = bytes(int(x, 16) for x in new)
    return art[:DIALS] + b"".join(old[i:i + 8] + bytes(8) for i in range(0, 2240, 8)) + art[DIALS:]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--original", help="where the original source is")
    ap.add_argument("--beebasm", help="where BeebAsm is")
    ap.add_argument("--max", action="store_true", help="start with a maxed-out commander")
    ap.add_argument("--art", action="store_true", help="redraw the dashboard with art.py")
    a = ap.parse_args()
    beebasm = find("beebasm", a.beebasm, [os.path.join(HERE, "beebasm.exe")])
    if a.art:
        subprocess.check_call([sys.executable, os.path.join(TOOLS, "art.py")])

    shutil.rmtree(WORK, ignore_errors=True)
    original = a.original or next((p for p in (os.path.join(HERE, ORIGINAL), os.path.join(HERE, "..", ORIGINAL)) if os.path.isdir(p)), None)
    if not original or not os.path.exists(os.path.join(original, SRC, "elite-source.asm")):
        sys.exit("Can't find the original source. Get it with this, or use --original to say where it is:\n"
                 "    git clone https://github.com/markmoxon/elite-source-code-commodore-64")
    os.makedirs(os.path.join(WORK, OUT))
    os.makedirs(os.path.join(WORK, SRC))
    for d in ("fonts", "images", "music"):
        shutil.copytree(os.path.join(original, "1-source-files", d), os.path.join(WORK, "1-source-files", d))
    shutil.copy(os.path.join(original, SRC, "elite-sprites.asm"), os.path.join(WORK, SRC))
    for f in glob.glob(os.path.join(HERE, "mega65", "elite-m65-*.asm")):
        shutil.copy(f, os.path.join(WORK, SRC))
    shutil.copy(os.path.join(HERE, "mega65", "planetgen.asm"), os.path.join(WORK, SRC, "elite-m65-planet.asm"))
    if subprocess.run([sys.executable, os.path.join(TOOLS, "convert.py"), original, WORK]).returncode:
        sys.exit(1)
    with open(os.path.join(WORK, SRC, "elite-build-options.asm"), "w") as f:
        f.write(OPTIONS % ("TRUE" if a.max else "FALSE"))

    rd = lambda n: open(os.path.join(WORK, OUT, n), "rb").read()
    run(beebasm, "-i", SRC + "elite-data.asm")
    run(beebasm, "-i", SRC + "elite-sprites.asm")
    shade.main(os.path.join(WORK, OUT, "SHIPS.bin"), os.path.join(WORK, SRC, "elite-m65-ships.asm"),
               os.path.join(WORK, OUT, "FACES.bin"), os.path.join(WORK, OUT, "FACES2.bin"))
    listing = run(beebasm, "-i", SRC + "elite-source.asm", "-v", "-dd", "-labels", "labels.txt")
    open(os.path.join(WORK, "compile.txt"), "w").write(listing)
    at = labels(os.path.join(WORK, "labels.txt"))
    with open(os.path.join(WORK, SRC, "elite-m65-addr.asm"), "w") as f:
        f.write(" OLDPALA = %d\n" % at["OLDPAL"])
    run(beebasm, "-i", SRC + "elite-loader.asm")

    lo = bytearray(b"".join(rd("ELT%s.bin" % c) for c in "ABC"))
    hi = b"".join(rd("ELT%s.bin" % c) for c in "DEFGHIJK")
    commander_checksums(lo, at["NA2%"] - 0x1D00)
    # The overlays, the lists of faces, and the textures with the code that expands them
    overlays = rd("OVL4.bin").ljust(0x700, b"\0") + rd("OVL5.bin").ljust(0xE00, b"\0")
    extra = dict(SIZES=len(overlays) - 0x700)
    for n in 6, 7, 8:
        overlays += rd("OVL%d.bin" % n).ljust(0x700, b"\0")
    extra["COMPACT"] = 0x6A00 + len(overlays)
    overlays += rd("FACES2.bin")
    overlays = overlays.ljust(-(-len(overlays) // 256) * 256, b"\0") + texture.make()
    extra["TEXGEN"] = 0x6A00 + len(overlays)
    assert extra["TEXGEN"] < 0xC400
    with open(os.path.join(WORK, SRC, "elite-boot-sizes.asm"), "w") as f:
        f.write("".join(" %s = %d\n" % x for x in extra.items()))
    run(beebasm, "-i", SRC + "elite-m65-texgen.asm")
    overlays += rd("texgen.bin")
    prg = make_program(beebasm, rd("COMLOD.unprot.bin"), bytes(lo), hi, artwork(), overlays, extra)
    with open(os.path.join(HERE, "elite65.prg"), "wb") as f:
        f.write(prg)
    with open(os.path.join(HERE, "elite65.d81"), "wb") as f:
        f.write(write_d81("elite 65", "65", [("autoboot.c65", prg), ("elite65", prg)]))
    saves = os.path.join(HERE, "commanders.d81")
    if not os.path.exists(saves):       # this one is for saving on, so never overwrite it
        with open(saves, "wb") as f:
            f.write(write_d81("commanders", "65", []))
    print("The converted source is in", os.path.join(WORK, SRC))
    print("Built elite65.prg and elite65.d81 in", HERE)


if __name__ == "__main__":
    main()
