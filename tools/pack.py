"""Pack blocks of memory so that they can be unpacked in place by the loader (elite-m65-high.asm).

The data is turned into literals and matches (a copy of something earlier on), and then each decision that makes those
up is coded as a fraction of a bit, depending on how likely it is: the packer and unpacker both keep two tables of
probabilities, and change them as they go along, one quickly and one slowly. They use the average of the two. The sums are the same as in the Amiga's Shrinkler, more or less.

    flag        0 = literal, 1 = match. The probability depends on whether the last thing was a match (0) or not (1)
    literal     the eight bits, from the top. The probability depends on the bits before it
    match       after a literal, 1 = the same offset as last time, 0 = a new one. Then the offset (the high part as an
                Elias gamma code, and then seven bits) and the length (another gamma code)
"""
import math

# Where each thing's probabilities are. The first 256 are for literals
FLAG, REPEAT, LENGTH, RLENGTH, HIGH, LOW, COUNT = 256, 258, 260, 276, 292, 308, 332
FAR = 32512
FAST, SLOW = 3, 8


def pack(d, before=b'', gap=0, passes=5):
    """Pack d. If there is something that we know will be in memory when it's unpacked, ending gap bytes before it, then
    matches can use that as well. Returns the packed data, and how far past the end of the unpacked data it has to
    finish."""
    n, z = len(d), len(before) + gap
    a = [*before, *range(-gap, 0), *d]
    found = matches(a, z)
    best, cost = None, [[1.0, 1.0] for _ in range(COUNT)]
    for _ in range(passes):
        steps = parse(d, a, z, found, cost)
        c = Coder()
        for i, k, q, rep, s in steps:
            emit(c, d, i, k, q, rep, s, z)
            c.trail.append((i + (k or 1), c.bits))
        if not best or c.bits < best.bits:
            best = c
        cost = [[-math.log2((x + .4) / (x + y + .8)), -math.log2((y + .4) / (x + y + .8))] for x, y in c.count]
    out = best.finish()
    size = len(out)
    return out, max(max(o - n + size - b // 8 for o, b in best.trail) + 2, 0)


class Coder:
    def __init__(self):
        self.p, self.count, self.trail = [0x8000] * COUNT, [[0, 0] for _ in range(COUNT)], []
        self.low, self.interval, self.bits = 0, 1, 0
        self.slow = [0x8000] * COUNT
        self.done, self.flushed = [], 0

    def bit(self, c, b):
        while self.interval < 0x8000:
            self.interval *= 2
            self.low *= 2
            self.bits += 1
        p, q = self.p[c], self.slow[c]
        t = self.interval * (p + q >> 1) >> 16
        if b:
            self.interval = t
            self.p[c] += 0xFFFF - p >> FAST
            self.slow[c] += 0xFFFF - q >> SLOW
        else:
            self.low += t
            self.interval -= t
            self.p[c] -= p >> FAST
            self.slow[c] -= q >> SLOW
        self.count[c][b] += 1
        if self.low >> 1024:                             # keep the numbers small, leaving room for a carry
            self.flush()

    def flush(self):
        w = self.bits - self.flushed - 256
        self.done.append((self.low >> 256, w))
        self.low &= (1 << 256) - 1
        self.flushed += w

    def finish(self):
        total = 0
        for v, w in self.done:                           # v can have an extra bit, if there was a carry
            total = (total << w) + v
        total = (total << self.bits - self.flushed) + self.low
        n = self.bits + 8 - self.bits % 8 if self.bits % 8 else self.bits
        return (total << n - self.bits).to_bytes(n // 8, 'big')


def gamma(v):
    """The bits of v as (probability, bit): 1 -> 1, 2 -> 0 0 1, 3 -> 0 1 1, 4 -> 0 0 0 0 1..."""
    out, w = [], v.bit_length() - 1
    for i in range(w):
        out += [(2 * i, 0), (2 * i + 1, v >> w - 1 - i & 1)]
    return out + [(2 * w, 1)]


def tree(v, w, near=256):
    """The bits of v, from the top. Bits past the first few depend on where they are, rather than the ones before."""
    out, m = [], 1
    for j in range(w - 1, -1, -1):
        b = v >> j & 1
        out.append((m if m < near else near + j, b))
        m = m * 2 + b
    return out


GAMMA = [None] + [gamma(v) for v in range(1, 256)]
LITERAL = [tree(v, 8) for v in range(256)]
LOWER = [tree(v, 7, 16) for v in range(128)]


def emit(c, d, i, k, q, rep, s, z):
    def put(base, bits):
        for x, b in bits:
            c.bit(base + x, b)
    c.bit(FLAG + s, 1 if k else 0)
    if not k:
        put(0, LITERAL[d[i]])
        return
    if s:
        c.bit(REPEAT, rep)
    if rep:
        put(RLENGTH, GAMMA[k])
    else:
        put(HIGH, GAMMA[(q - 1 >> 7) + 1])
        put(LOW, LOWER[q - 1 & 127])
        put(LENGTH, GAMMA[k - 1])


def matches(d, z=0):
    """For each position from z on, the longest match at each useful offset, nearest first."""
    last, prev, found = {}, [0] * len(d), []
    for i in range(len(d)):
        k = tuple(d[i:i + 2])
        c, best, l = last.get(k, -1), 1, []
        for _ in range(400 if i >= z else 0):
            if c < 0 or i - c > FAR:
                break
            if i + best < len(d) and d[c + best] == d[i + best]:
                n = 0
                while i + n < len(d) and n < 255 and d[c + n] == d[i + n]:
                    n += 1
                if n > best:
                    best = n
                    l.append((n, i - c))
                    if n == 255:
                        break
            c = prev[c]
        prev[i], last[k] = last.get(k, -1), i
        found.append(l)
    return found[z:]


def parse(d, a, z, found, cost):
    """The cheapest way of making d, as a list of (position, length or 0, offset, repeat, state)."""
    def add(base, bits):
        return sum(cost[base + x][b] for x, b in bits)
    n, inf = len(d), 1e18
    lit = [add(0, x) for x in LITERAL]
    ln = [0] + [add(LENGTH, x) for x in GAMMA[1:]]
    lr = [0] + [add(RLENGTH, x) for x in GAMMA[1:]]
    hi = [0] + [add(HIGH, x) for x in GAMMA[1:]]
    lo = [add(LOW, x) for x in LOWER]
    f = cost[FLAG:FLAG + 2]
    new, same = cost[REPEAT]
    # State 0 = just had a match, 1 = just had a literal (or the start)
    best = [[inf] * (n + 1), [inf] * (n + 1)]
    off = [[0] * (n + 1), [0] * (n + 1)]
    how = [[None] * (n + 1), [None] * (n + 1)]
    best[1][0] = 0
    b0, b1, o0, o1, h0, h1 = *best, *off, *how
    for i in range(n):
        for s in (0, 1):
            c = best[s][i]
            if c >= inf:
                continue
            o = off[s][i]
            t = c + f[s][0] + lit[d[i]]
            if t < b1[i + 1]:
                b1[i + 1], o1[i + 1], h1[i + 1] = t, o, (0, 0, 0, s)
            m = c + f[s][1]
            if s:
                if o:
                    r, k = m + same, 0
                    while i + k < n and k < 255 and a[z + i + k] == a[z + i + k - o]:
                        k += 1
                        t = r + lr[k]
                        if t < b0[i + k]:
                            b0[i + k], o0[i + k], h0[i + k] = t, o, (k, o, 1, s)
                m += new
            low = 2
            for far, q in found[i]:
                t0 = m + hi[(q - 1 >> 7) + 1] + lo[q - 1 & 127]
                for k in range(low, far + 1):
                    t = t0 + ln[k - 1]
                    if t < b0[i + k]:
                        b0[i + k], o0[i + k], h0[i + k] = t, q, (k, q, 0, s)
                low = far + 1
    s, i, steps = 0 if b0[n] < b1[n] else 1, n, []
    while i:
        k, q, rep, t = how[s][i]
        i -= k or 1
        steps.append((i, k, q, rep, t))
        s = t
    return steps[::-1]


def unpack(data, n, before=b'', gap=0):
    """What the loader does, for checking."""
    out, at = bytearray(before) + bytearray(gap), 0
    p, slow, start = [0x8000] * COUNT, [0x8000] * COUNT, len(out)
    interval, value, pos, q, s = 1, 0, 0, 0, 1

    def bit(c):
        nonlocal interval, value, pos
        while interval < 0x8000:
            interval *= 2
            value = value * 2 + (data[pos >> 3] >> 7 - (pos & 7) & 1)
            pos += 1
        t = interval * (p[c] + slow[c] >> 1) >> 16
        if value < t:
            interval = t
            p[c] += 0xFFFF - p[c] >> FAST
            slow[c] += 0xFFFF - slow[c] >> SLOW
            return 1
        value -= t
        interval -= t
        p[c] -= p[c] >> FAST
        slow[c] -= slow[c] >> SLOW
        return 0

    def number(base):
        v, i = 1, 0
        while not bit(base + i):
            v = v * 2 + bit(base + i + 1)
            i += 2
        return v

    while len(out) < start + n:
        if not bit(FLAG + s):
            m = 1
            while m < 256:
                m = m * 2 + bit(m)
            out.append(m & 255)
            s = 1
            continue
        if s and bit(REPEAT):
            k = number(RLENGTH)
        else:
            h, m = number(HIGH) - 1, 1
            for j in range(6, -1, -1):
                m = m * 2 + bit(LOW + (m if m < 16 else 16 + j))
            q = h * 128 + (m & 127) + 1
            k = number(LENGTH) + 1
        for _ in range(k):
            out.append(out[-q])
        s = 0
    return bytes(out[start:])
