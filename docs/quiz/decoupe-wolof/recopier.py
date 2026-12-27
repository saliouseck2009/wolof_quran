#!/usr/bin/env python3
"""Cut an mp3 at an exact sample without encoding it again.

Model for the app, to be rewritten in Dart: tried on 26 December 2026, see the
proposal PROPOSITION-WOLOF-SEUL.md. The files of audio/ are only read.

The frames of the wanted part are copied as they are. In front of them:
 1. an info frame, whose "encoder delay" tells the player how many samples to skip
    (Apple can drop too much when it is two frames or more, so it stays below when
    it can);
 2. the frame before, repacked with the bytes it borrows from the past. Without them
    a player stays silent for up to 0.1 s.

Not done here: the 8 verses whose Wolof is in several passages.

    recopier.py check [STEP]     cut one verse out of STEP and compare it with the original
    recopier.py cut SSS VVV OUT  write one verse

Needs only Python 3, and ffmpeg for check.
"""
import json
import struct
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent

BR1 = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
BR2 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]
SR = {3: [44100, 48000, 32000], 2: [22050, 24000, 16000], 0: [11025, 12000, 8000]}
DECODER = 529  # samples every decoder adds in front

class Frame:
    __slots__ = 'pos size ver br sri pad mode crc side n head'.split()

def header(b, p):
    if p + 4 > len(b) or b[p] != 0xFF or b[p + 1] & 0xE0 != 0xE0: return None
    f = Frame(); f.ver = b[p + 1] >> 3 & 3; layer = b[p + 1] >> 1 & 3
    bi, f.sri = b[p + 2] >> 4, b[p + 2] >> 2 & 3
    if f.ver == 1 or layer != 1 or bi in (0, 15) or f.sri == 3: return None
    f.pad = b[p + 2] >> 1 & 1; f.mode = b[p + 3] >> 6; f.crc = 0 if b[p + 1] & 1 else 2
    f.br = (BR1 if f.ver == 3 else BR2)[bi]; f.n = 1152 if f.ver == 3 else 576
    f.size = (144 if f.ver == 3 else 72) * f.br * 1000 // SR[f.ver][f.sri] + f.pad
    mono = f.mode == 3; f.side = (17 if mono else 32) if f.ver == 3 else (9 if mono else 17)
    f.pos = p; f.head = b[p:p + 4]
    return f

def parse(b):
    p = 0
    if b[:3] == b'ID3': p = 10 + (b[6] << 21 | b[7] << 14 | b[8] << 7 | b[9])
    out = []
    while p < len(b) - 4:
        f = header(b, p)
        if not f:
            if out: break
            p += 1; continue
        if p + f.size > len(b): break
        out.append(f); p += f.size
    # The info frame is not sound; it may give the encoder delay.
    delay = padding = None; first = out[0]; t = first.pos + 4 + first.crc + first.side
    if b[t:t + 4] in (b'Xing', b'Info'):
        flags = struct.unpack('>I', b[t + 4:t + 8])[0]
        q = t + 8 + 4 * (flags & 1) + 4 * (flags >> 1 & 1) + 100 * (flags >> 2 & 1) + 4 * (flags >> 3 & 1)
        if b[q:q + 4] in (b'LAME', b'Lavf', b'Lavc'):
            v = int.from_bytes(b[q + 21:q + 24], 'big'); delay, padding = v >> 12, v & 4095
        out = out[1:]
    return out, delay, padding

def borrowed(b, f):
    s = f.pos + 4 + f.crc
    return (b[s] << 1 | b[s + 1] >> 7) if f.ver == 3 else b[s]

def main(b, f): return b[f.pos + 4 + f.crc + f.side:f.pos + f.size]

def used(b, f):
    """Bytes of sound data in a frame; the rest is stuffing."""
    s = f.pos + 4 + f.crc; bits = int.from_bytes(b[s:s + f.side], 'big'); total = f.side * 8
    ch = 1 if f.mode == 3 else 2
    if f.ver == 3: at, step, parts = 9 + (5 if ch == 1 else 3) + 4 * ch, 59, 2 * ch
    else: at, step, parts = 8 + ch, 63, ch
    return (sum(bits >> (total - at - 12 - i * step) & 4095 for i in range(parts)) + 7) // 8

def blank(like, room, bitrates):
    """A silent frame with at least `room` bytes for the main data."""
    for i in range(1, 15):
        size = (144 if like.ver == 3 else 72) * bitrates[i] * 1000 // SR[like.ver][like.sri]
        if size - 4 - like.side >= room:
            h = bytes([0xFF, like.head[1] | 1, i << 4 | like.sri << 2 | like.head[2] & 1, like.head[3]])
            return bytearray(h + bytes(size - 4))
    raise ValueError('too much borrowed data')

def cut(b, start_ms):
    fs, delay, padding = parse(b); f0 = fs[0]; rate = SR[f0.ver][f0.sri]; bitrates = BR1 if f0.ver == 3 else BR2
    shift = delay + DECODER if delay is not None else 0
    target = round(start_ms * rate / 1000) + shift       # in samples out of the decoder
    at = target // f0.n
    # What comes out is right 1057 samples after the first decoded frame begins.
    before = 1 if target - (at - 1) * f0.n >= 576 + 481 else 2
    for extra in range(4):                                  # one frame earlier when it does not fit
        k = max(0, at - before - extra); kept = fs[k + 1:]
        past = b''; need = borrowed(b, fs[k]); i = k
        while len(past) < need and i > 0: i -= 1; past = main(b, fs[i]) + past
        data = (past[-need:].rjust(need, b'\0') if need else b'') + main(b, fs[k])
        tail = borrowed(b, kept[0])                         # where the next frame's data begins
        own = data[:min(used(b, fs[k]), len(data) - tail)]
        try: carrier = blank(fs[k], len(own) + tail, bitrates); break
        except ValueError:
            if extra == 3: raise
    s = fs[k].pos + 4 + fs[k].crc; side = bytearray(b[s:s + fs[k].side])
    side[0] = 0                                             # borrows nothing any more
    if fs[k].ver == 3: side[1] &= 0x7F
    m = 4 + fs[k].side
    carrier[4:m] = side; carrier[m:m + len(own)] = own
    if tail: carrier[-tail:] = data[-tail:]
    skip = target - k * f0.n - DECODER
    assert 0 <= skip <= 4095, skip
    body = bytes(carrier) + b[kept[0].pos:kept[-1].pos + kept[-1].size]
    sizes = [len(carrier)] + [f.size for f in kept]; count = len(sizes)
    info = blank(kept[0], 156, bitrates); total = len(info) + len(body)
    marks, acc = [], len(info)
    for s in sizes: marks.append(acc); acc += s
    toc = bytes(min(255, marks[min(count - 1, j * count // 100)] * 256 // total) for j in range(100))
    t = 4 + kept[0].side
    tag = b'Xing' + struct.pack('>III', 7, count, total) + toc + b'LAME3.100' + bytes(12) + (skip << 12 | (padding or 0)).to_bytes(3, 'big') + bytes(12)
    info[t:t + len(tag)] = tag
    return bytes(info) + body


def source(surah, verse): return HERE / f"audio/{surah:03d}/{surah:03d}-{verse:03d}.mp3"

def starts():
    data = json.load(open(HERE / "debuts-wolof.json"))["sourates"]
    return [(int(s), int(v), x["wolof"][0][0]) for s, y in data.items() for v, x in y["versets"].items()]

def compare(job):
    """True when the copy decodes to the very same samples as the original."""
    surah, verse, start = job
    raw = source(surah, verse).read_bytes()
    f = parse(raw)[0][0]
    def decode(data):
        return subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-f", "f32le", "-"], input=data, capture_output=True).stdout
    skip = round(start * SR[f.ver][f.sri] / 1000) * 4 * (1 if f.mode == 3 else 2)
    return surah, verse, decode(cut(raw, start)) == decode(raw)[skip:]

def check(step):
    with ProcessPoolExecutor(6) as pool: done = list(pool.map(compare, starts()[::step], chunksize=20))
    bad = [f"{s}:{v}" for s, v, same in done if not same]
    print(len(done), "verses compared;", len(bad), "different", *bad[:20])

if __name__ == "__main__":
    if sys.argv[1:2] == ["check"]: check(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
    elif sys.argv[1:2] == ["cut"] and len(sys.argv) == 5:
        surah, verse = int(sys.argv[2]), int(sys.argv[3])
        start = next(a for s, v, a in starts() if (s, v) == (surah, verse))
        Path(sys.argv[4]).write_bytes(cut(source(surah, verse).read_bytes(), start))
    else: sys.exit(__doc__)
