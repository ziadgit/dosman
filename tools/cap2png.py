#!/usr/bin/env python3
# cap2png: decode DOSCAP.RAW (Tandy mode 9h: 4 banks x 8KB, line n -> bank
# n&3 at (n/4)*160, 160 bytes/line, 4bpp) into a PNG.
import sys, zlib, struct

def main():
    data = open('DOSCAP.RAW', 'rb').read()
    assert len(data) >= 32576, len(data)
    W, H = 320, 200
    pal = [(0,0,0),(0,0,170),(0,170,0),(0,170,170),(170,0,0),(170,0,170),(170,85,0),(170,170,170),
           (85,85,85),(85,85,255),(85,255,85),(85,255,255),(255,85,85),(255,85,255),(255,255,85),(255,255,255)]
    px = bytearray()
    for line in range(H):
        base = (line // 4) * 160 + (line % 4) * 0x2000
        row = bytearray()
        for col in range(W):
            b = data[base + (col >> 1)]
            nib = (b >> 4) if col % 2 == 0 else (b & 0xF)
            row += bytes(pal[nib])
        px += b'\x00' + bytes(row)
    raw = zlib.compress(bytes(px), 6)

    def chunk(tag, payload):
        c = tag + payload
        return struct.pack('>I', len(payload)) + c + struct.pack('>I', zlib.crc32(c) & 0xFFFFFFFF)

    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0))
    png += chunk(b'IDAT', raw)
    png += chunk(b'IEND', b'')
    open('DOSCAP.png', 'wb').write(png)
    print('wrote DOSCAP.png')

main()
