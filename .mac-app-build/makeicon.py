#!/usr/bin/env python3
"""Draw a simple deck icon and write a PNG. Stdlib only."""
import struct
import sys
import zlib

W = H = 1024


def clamp(v):
    return 0 if v < 0 else 255 if v > 255 else int(v)


def rounded_mask(w, h, radius):
    r = radius
    mask = bytearray(w * h)
    r2 = r * r
    for y in range(h):
        row = y * w
        for x in range(w):
            cx = x
            cy = y
            if x < r and y < r:
                dx, dy = r - 1 - x, r - 1 - y
                inside = dx * dx + dy * dy <= r2
            elif x >= w - r and y < r:
                dx, dy = x - (w - r), r - 1 - y
                inside = dx * dx + dy * dy <= r2
            elif x < r and y >= h - r:
                dx, dy = r - 1 - x, y - (h - r)
                inside = dx * dx + dy * dy <= r2
            elif x >= w - r and y >= h - r:
                dx, dy = x - (w - r), y - (h - r)
                inside = dx * dx + dy * dy <= r2
            else:
                inside = True
            mask[row + x] = 255 if inside else 0
    return mask


def blit(buf, ox, oy, w, h, color, mask, alpha=255):
    cr, cg, cb = color
    for y in range(h):
        dy = oy + y
        if dy < 0 or dy >= H:
            continue
        row = dy * W
        mrow = y * w
        for x in range(w):
            dx = ox + x
            if dx < 0 or dx >= W:
                continue
            m = mask[mrow + x]
            if m == 0:
                continue
            a = m * alpha // 255
            i = (row + dx) * 4
            if a >= 255:
                buf[i : i + 4] = bytes((cr, cg, cb, 255))
            else:
                dr, dg, db, da = buf[i : i + 4]
                inv = 255 - a
                buf[i] = clamp((cr * a + dr * inv) // 255)
                buf[i + 1] = clamp((cg * a + dg * inv) // 255)
                buf[i + 2] = clamp((cb * a + db * inv) // 255)
                buf[i + 3] = clamp(a + da * inv // 255)


def fill_gradient_round(buf, ox, oy, w, h, radius, top, bottom):
    mask = rounded_mask(w, h, radius)
    tr, tg, tb = top
    br, bg, bb = bottom
    for y in range(h):
        t = y / (h - 1)
        color = (
            int(tr + (br - tr) * t),
            int(tg + (bg - tg) * t),
            int(tb + (bb - tb) * t),
        )
        row_mask = mask[y * w : (y + 1) * w]
        # reuse blit per scanline via a 1-row mask
        blit(buf, ox, oy + y, w, 1, color, row_mask)


def write_png(path, buf):
    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    raw = bytearray()
    stride = W * 4
    for y in range(H):
        raw.append(0)
        raw.extend(buf[y * stride : (y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(png)


def main():
    buf = bytearray(W * H * 4)
    # Squircle-like tile with margin so the Dock mask has room.
    fill_gradient_round(
        buf, 88, 88, 848, 848, 190, (74, 115, 219), (26, 41, 87)
    )
    card = rounded_mask(548, 352, 36)
    blit(buf, 280, 250, 548, 352, (255, 255, 255), card, alpha=50)
    blit(buf, 258, 300, 548, 352, (255, 255, 255), card, alpha=110)
    blit(buf, 238, 350, 548, 352, (255, 255, 255), card, alpha=255)
    bar = rounded_mask(168, 22, 11)
    blit(buf, 290, 400, 168, 22, (74, 122, 242), bar)
    line = rounded_mask(440, 16, 8)
    short = rounded_mask(300, 16, 8)
    blit(buf, 290, 470, 440, 16, (219, 227, 237), line)
    blit(buf, 290, 518, 440, 16, (219, 227, 237), line)
    blit(buf, 290, 566, 300, 16, (219, 227, 237), short)
    write_png(sys.argv[1], buf)


if __name__ == "__main__":
    main()
