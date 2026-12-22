#!/usr/bin/env python3
# decaporaw: decode DOSCAP.RAW (Tandy mode 9h video dump: 160 bytes/line,
# even scanlines in the first 8KB bank, odd in the second) into a PNG.
import sys

def main():
    data = open('DOSCAP.RAW', 'rb').read()
    assert len(data) == 16384, len(data)
    W, H = 320, 200
    img = [[0] * W for _ in range(H)]
    for line in range(H):
        base = (line // 2) * 160 + (0x2000 if line % 2 else 0)
        for col in range(W):
            byte = data[base + (col >> 1)]
            nib = (byte >> 4) if col % 2 == 0 else (byte & 0xF)
            img[line][col] = nib
    # Tandy RGBI palette
    pal = [(0,0,0),(0,0,0xAA),(0,0xAA,0),(0,0xAA,0xAA),(0xAA,0,0),(0xAA,0,0xAA),(0xAA,0x55,0),(0xAA,0xAA,0xAA),
           (0x55,0x55,0x55),(0x55,0x55,0xFF),(0x55,0xFF,0x55),(0x55,0xFF,0xFF),(0xFF,0x55,0x55),(0xFF,0x55,0xFF),(0xFF,0xFF,0x55),(0xFF,0xFF,0xFF)]
    with open('DOSCAP.png', 'wb') as f:
        def chunk(tag, payload):
            f.write(len(payload).to_bytes(4, 'big') + tag + payload)
            f.write((sum(payload) & 0xFFFFFFFF).to_bytes(4, 'big'))
        f.write(b'\x89PNG\r\n\x1a\n')
        chunk(b'IHDR', W.to_bytes(4,'big') + H.to_bytes(4,'big') + bytes([3,0,0,0,0]))
        rows = b''
        for line in range(H):
            rows += b'\x00' + bytes(b for c in img[line] for b in pal[c])
        chunk(b'IDAT', __import__('zlib').compress(rows))
        chunk(b'IEND', b'')
    print('wrote DOSCAP.png')

main()