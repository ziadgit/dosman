; video.asm — Tandy 1000 16-color mode 9h renderer.
; 320x200, 4 bits/pixel, 160 bytes/scanline. Tandy memory interleave:
; even scanlines at B800:0000, odd scanlines at B800:2000 (8K per bank).
; The whole frame is composed into SHADOW (16384 bytes, same layout),
; then pushed to VRAM with one REP MOVSW.
;
; Convention: DS = CS = SS (one .COM segment). Blitters write SHADOW via DS;
; vid_flip switches ES to B800 itself and restores it.
;
; Sprites are emitted PRE-SHIFTED by genassets into two nibble alignments
; (label and label_O), masks pre-expanded to 0xF0/0x0F — so this blitter is a
; plain byte loop. Flipped copies (label_F/_FO) face left. Font glyphs are
; mask-only sprites drawn in a solid color.

SHADOW  equ 5000h
VIDSEG  equ 0B800h
PSGPORT equ 0C0h
SPR_T   equ 2000h               ; odd-bank offset inside shadow

; ---------------------------------------------------------------- init
; set Tandy/PCjr video mode 9h
vid_init:
        mov     ax, 0009h
        int     10h
        ret

; ---------------------------------------------------------------- line offset
; IN:  AX = scanline 0..199
; OUT: AX = byte offset of that line in SHADOW (bank interleave applied)
line_off:
        push    bx
        push    cx
        push    dx
        mov     bx, ax
        and     bx, 3                   ; Tandy 4-bank interleave
        shr     ax, 1
        shr     ax, 1
        mov     cx, 160
        mul     cx                      ; (line/4)*160
        mov     cl, 13
        shl     bx, cl                  ; bank * 2000h
        add     ax, bx
        pop     dx
        pop     cx
        pop     bx
        ret

; ---------------------------------------------------------------- clear
; AL = sky color (0-15): fills every nibble of the shadow
vid_clear:
        push    es
        push    di
        push    cx
        push    ax
        mov     ax, cs
        mov     es, ax
        pop     ax
        mov     cl, al                  ; doubled nibble: (c<<4)|c
        shl     al, 1
        shl     al, 1
        shl     al, 1
        shl     al, 1
        or      al, cl
        mov     ah, al
        mov     di, SHADOW
        mov     cx, 16384
        rep     stosw
        pop     cx
        pop     di
        pop     es
        ret

; ---------------------------------------------------------------- flip
vid_flip:
        push    es
        push    di
        push    si
        push    cx
        mov     ax, VIDSEG
        mov     es, ax
        mov     si, SHADOW
        xor     di, di
        mov     cx, 16384
        rep     movsw
        pop     cx
        pop     si
        pop     di
        pop     es
        ret

; ---------------------------------------------------------------- blit tile
; BX = tile bitmap (interleaved: 8 rows for even lines, then 8 rows for odd
;      lines, 16 bytes per row). CX = tile column. DX = tile row.
; A tile's top always lands on an even scanline (ty*16), so even bitmap rows
; map to bank 0 and odd rows to bank 1 — exactly how genassets lays them out.
; ---------------------------------------------------------------- blit tile
; BX = tile bitmap (16 rows x 16 bytes, sequential), CX = tile column,
; DX = tile row. Destination scanline for tile row i is ty*16+i, which lands
; in Tandy bank (line and 3) at (line/4)*160 — line_off handles the mapping.
bt_col8 dw 0
bt_ty   dw 0
blit_tile:
        push    bp
        push    di
        push    si
        push    cx
        push    dx
        push    bx
        mov     ax, cx
        shl     ax, 1
        shl     ax, 1
        shl     ax, 1
        mov     [bt_col8], ax           ; col*8 bytes
        mov     [bt_ty], dx
        mov     si, bx
        mov     cx, 16                  ; 16 tile rows
.tloop:
        push    cx
        mov     ax, [bt_ty]
        shl     ax, 4
        mov     dx, 16
        sub     dx, cx
        add     ax, dx                  ; line = ty*16 + row
        call    line_off
        add     ax, SHADOW
        add     ax, [bt_col8]
        mov     di, ax
        mov     cx, 8
        rep     movsw                   ; 16 bytes -> scanline
        pop     cx
        loop    .tloop
        pop     bx
        pop     dx
        pop     cx
        pop     si
        pop     di
        pop     bp
        ret

; ---------------------------------------------------------------- blit sprite
; IN: BX = sprite (dw stride, dw height, rows: stride color + stride mask
;     bytes, mask pre-expanded 0xF0/0x0F)
;     CX = X>>1 (byte offset; caller picks label vs label_O by X&1)
;     DX = Y (pixels)
;     AL = 0FFh: per-pixel colors from sprite; any other: solid fill color
; Clips at the right edge and at scanlines 0..199. Caller guarantees X>=0.
vs_str   dw 0
vs_color db 0
vs_cexp  db 0
vs_y     dw 0
vs_r     dw 0
vs_base  dw 0
vs_h     dw 0
vs_bx0   dw 0
vs_count dw 0

blit_sprite:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     [vs_bx0], cx
        mov     [vs_color], al
        mov     cx, [bx]                ; stride
        mov     ax, dx
        add     ax, [bx+2]              ; bottom line
        cmp     ax, 200
        jg      .done                   ; fully below screen
        mov     [vs_str], cx
        mov     [vs_y], dx
        cmp     al, 0FFh
        je      .nopp
        mov     cl, al
        mov     ch, cl
        shl     ch, 1
        shl     ch, 1
        shl     ch, 1
        shl     ch, 1
        or      cl, ch
        mov     [vs_cexp], cl
.nopp:
        mov     cx, [vs_str]
        mov     ax, 160
        sub     ax, [vs_bx0]
        cmp     cx, ax
        jle     .clipok
        mov     cx, ax
.clipok:
        mov     [vs_count], cx
        cmp     cx, 0
        jle     .done
        mov     ax, [bx+2]
        mov     [vs_h], ax
        add     bx, 4
        mov     [vs_base], bx
        mov     word [vs_r], 0
.srow:
        mov     ax, [vs_r]
        cmp     ax, [vs_h]
        jge     .sdone
        mov     ax, [vs_y]
        add     ax, [vs_r]
        cmp     ax, 200
        jge     .sdone
        cmp     ax, 0
        jl      .snext
        push    ax
        call    line_off
        add     ax, SHADOW
        add     ax, [vs_bx0]
        mov     di, ax                  ; DI -> dst row
        pop     ax
        mov     ax, [vs_r]
        shl     ax, 1
        mov     cx, [vs_str]
        mul     cx                      ; ax = r * 2*stride
        mov     si, [vs_base]
        add     si, ax                  ; SI -> color row
        mov     bp, si
        add     bp, cx                  ; BP -> mask row (SS-segment default: same seg)
        push    cx
        mov     cx, [vs_count]
.sbyte:
        mov     ah, [bp]
        or      ah, ah
        jz      .skip
        mov     al, [si]
        cmp     byte [vs_color], 0FFh
        je      .pp
        mov     al, [vs_cexp]
.pp:
        mov     dh, [di]
        mov     dl, ah
        not     dl
        and     dh, dl                  ; dst & ~mask
        and     al, ah                  ; color & mask
        or      al, dh
        mov     [di], al
.skip:
        inc     si
        inc     bp
        inc     di
        loop    .sbyte
        pop     cx
.snext:
        inc     word [vs_r]
        jmp     .srow
.sdone:
.done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; ---------------------------------------------------------------- pixel/rect
; put one nibble: AX = line, BX = x, CL = color
put_nib:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        mov     ch, [rc_col]            ; color comes from memory (CL is busy)
        call    line_off
        add     ax, SHADOW
        mov     di, ax
        test    bx, 1
        jnz     .lo
        mov     al, ch
        mov     cl, 4
        shl     al, cl
        mov     dx, 0F0h
        jmp     .set
.lo:
        mov     al, ch
        mov     dx, 0Fh
.set:
        mov     ah, [di]
        not     dx
        and     ah, dl
        not     dx
        and     al, dl
        or      al, ah
        mov     [di], al
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; CX = x, DX = y, SI = width px, BP = height px, AL = color
rc_col  db 0
draw_rect:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     [rc_col], al
        mov     di, dx                  ; row
.dr_row:
        cmp     di, 200
        jge     .done
        cmp     bp, 0
        jle     .done
        mov     bx, cx
        mov     dx, si                  ; width left
.dr_col:
        cmp     bx, 320
        jge     .next_row
        cmp     bx, 0
        jl      .skc
        mov     ax, di
        push    di
        call    put_nib
        pop     di
.skc:
        inc     bx
        dec     dx
        jnz     .dr_col
.next_row:
        inc     di
        dec     bp
        jnz     .dr_row
.done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

tx_color db 0

draw_text:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    bp
        mov     [tx_color], al
        mov     bp, cx                  ; running X
.dt_char:
        mov     al, [si]
        test    al, al
        jz      .dt_done
        inc     si
        cmp     al, 32
        jb      .dt_adv
        cmp     al, 95
        ja      .dt_adv
        mov     bl, al
        xor     bh, bh
        sub     bx, 32                  ; (c-32)
        push    cx
        mov     ax, bx
        shl     ax, 1                   ; *2
        mov     cx, bx
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1                   ; *16
        add     ax, cx                  ; *18 total
        add     ax, FONTSPR
        mov     bx, ax
        pop     cx
        mov     al, [tx_color]
        mov     cx, bp
        shr     cx, 1                   ; blit_sprite takes the byte offset
        call    blit_sprite
.dt_adv:
        add     bp, 4                   ; X += 4 (font is 4 wide)
        jmp     .dt_char
.dt_done:
        pop     bp
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret