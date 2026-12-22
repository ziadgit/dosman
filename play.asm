; play.asm — game logic at 20 fps, 8.8 fixed point (positions/velocities in
; 1/256 px). Ported from the browser prototype: at 1/3 the frame rate,
; velocities scale x3 and accelerations x9.

; ---- tunables (8.8 fixed) ----
P_ACC    equ 19                  ; run accel 1.2 (12.4 fixed)
P_MAX    equ 110                 ; max run 6.9
P_JUMP   equ -317                ; jump -19.8
P_GRAV   equ 55                  ; 3.42
P_GRAVH  equ 32                  ; 1.98 while rising + holding jump
P_MAXF   equ 288                 ; max fall 18
SPEED    equ 22                  ; slime 1.35
PL_STEP  equ 8                   ; platform phase step per frame
PL_AMPL  equ 28                  ; +/- px, horizontal plats
PLV_MID  equ 40                  ; vertical plat center above origin
PLV_AMPL equ 20

PW      equ 10
PH      equ 14
H       equ 200

; ---- game state ----
STATE    db 0                    ; 0 title 1 play 2 dying 3 clear 4 gameover 5 win
STATE_T  dw 0
LEVEL    db 0
SCORE    dw 0
LIVES    db 3
CGOT     dw 0
CALL_    dw 0
CAMX     dw 0                    ; camera x, pixels
CAPTURE  db 0                    ; "C" arg: run fixed frames, dump shadow, exit

; player
PX       dw 0
PY       dw 0
VX       dw 0
VY       dw 0
FACE     dw 1
ONGRD    db 0
COYOTE   db 0
JBUF     db 0
ANIM     dw 0
RESPX    dw 0
RESPY    dw 0

MV_DX    dw 0
MV_DY    dw 0

; map access
map_ptr  dw 0
map_rows dw 0
map_cols dw 0
cryst_p  dw 0
slime_p  dw 0
plath_p  dw 0
platv_p  dw 0
ckpt_p   dw 0
heart_p  dw 0
spawn_p  dw 0
flag_p   dw 0
cryst_n  dw 0
slime_n  dw 0
plath_n  dw 0
platv_n  dw 0
ckpt_n   dw 0
heart_n  dw 0

; runtime entities: slimes as 4 words (x, y, vx, anim), platforms 4 words
; (x, y, basex/basey?, phase). Counts copied per level.
E_SLIME  dw 48 dup (0)
E_PLAT   dw 24 dup (0)
E_SLIME_D db 8 dup (0)           ; dead flags
CKPT_ON  db 8 dup (0)
CRYST_G  db 48 dup (0)
HEART_G  db 8 dup (0)
slim_n   dw 0
plat_n   dw 0
cur_plat dw 0
cur_song dw 0                     ; -> song base (set by load_level)
plat_dx  dw 0
plat_dy  dw 0

; ------------------------------------------------------------- tile solidity
; IN: AX = tile X, DX = tile Y. OUT: AX = 1 solid / 0 open. Clobbers BX.
solid:
        push    si
        cmp     ax, 0
        jl      .yes
        cmp     dx, 0
        jl      .no
        cmp     ax, [map_cols]
        jge     .yes
        mov     bx, [map_rows]
        cmp     dx, bx
        jge     .yes                    ; below map = solid
        mov     bx, dx
        shl     bx, 7
        add     bx, ax
        mov     si, [map_ptr]
        cmp     byte [si+bx], 0
        je      .no
.yes:
        pop     si
        mov     ax, 1
        ret
.no:
        pop     si
        xor     ax, ax
        ret

; IN: AX = tile X, DX = tile Y. OUT: AX = 1 if spikes there.
spike_at:
        push    si
        cmp     ax, 0
        jl      .no
        cmp     dx, 0
        jl      .no
        cmp     ax, [map_cols]
        jge     .no
        mov     bx, [map_rows]
        cmp     dx, bx
        jge     .no
        mov     bx, dx
        shl     bx, 7
        add     bx, ax
        mov     si, [map_ptr]
        cmp     byte [si+bx], 4
        jne     .no
        pop     si
        mov     ax, 1
        ret
.no:
        pop     si
        xor     ax, ax
        ret

; ------------------------------------------------------------- move player
; IN: AX = dx (8.8), BX = dy (8.8). Axis-separated tile collision:
; tentative move, then if the leading edge column/row is solid, clamp to the
; crossed tile boundary and zero the velocity; landing sets ONGRD.
move_player:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     [MV_DX], ax
        mov     [MV_DY], bx
        add     [PX], ax                ; tentative X
        test    ax, ax
        jz      .vert
        mov     di, [PY]
        sar     di, 4                   ; y0 row
        mov     bp, [PY]
        add     bp, (PH-1)*16
        sar     bp, 4                   ; y1 row
        mov     ax, [PX]
        sar     ax, 4                   ; x int
        test    word [MV_DX], 8000h
        jnz     .left
        add     ax, PW-1
        shr     ax, 4                   ; leading column
        mov     si, ax                  ; SI = tx
        mov     dx, di
.hr:
        push    dx
        mov     ax, si
        call    solid
        pop     dx
        test    ax, ax
        jnz     .hclampr
        inc     dx
        cmp     dx, bp
        jbe     .hr
        jmp     .vert
.hclampr:
        mov     ax, [PX]
        sar     ax, 4
        add     ax, PW-1
        shr     ax, 4
        shl     ax, 4
        sub     ax, PW
        shl     ax, 4                   ; px = (tx*16 - PW) << 8
        mov     [PX], ax
        mov     word [VX], 0
        jmp     .vert
.left:
        shr     ax, 4                   ; leading column
        mov     si, ax
        mov     dx, di
.hl:
        push    dx
        mov     ax, si
        call    solid
        pop     dx
        test    ax, ax
        jnz     .hclampl
        inc     dx
        cmp     dx, bp
        jbe     .hl
        jmp     .vert
.hclampl:
        mov     ax, [PX]
        sar     ax, 4
        shr     ax, 4
        add     ax, 1
        shl     ax, 4
        shl     ax, 4                   ; px = ((tx+1)*16) << 8
        mov     [PX], ax
        mov     word [VX], 0
.vert:
        mov     ax, [MV_DY]
        add     [PY], ax                ; tentative Y
        mov     byte [ONGRD], 0
        test    ax, ax
        jz      .done
        mov     bp, ax
        test    bp, 8000h
        jnz     .up
        mov     ax, [PX]
        sar     ax, 4
        inc     ax
        mov     di, ax                  ; x0
        mov     ax, [PX]
        add     ax, (PW-2)*16
        sar     ax, 4
        mov     bp, ax                  ; x1
        mov     ax, [PY]
        add     ax, PH*16
        sar     ax, 4
        shr     ax, 4                   ; leading row
        mov     si, ax
        mov     dx, di
.vr:
        push    dx
        mov     ax, si
        call    solid
        pop     dx
        test    ax, ax
        jnz     .vland
        inc     dx
        cmp     dx, bp
        jbe     .vr
        jmp     .done
.vland:
        mov     ax, [PY]
        add     ax, PH*16
        sar     ax, 4
        shr     ax, 4
        shl     ax, 4
        sub     ax, PH
        shl     ax, 4                   ; py = (ty*16 - PH) << 8
        mov     [PY], ax
        mov     word [VY], 0
        mov     byte [ONGRD], 1
        jmp     .done
.up:
        mov     ax, [PX]
        sar     ax, 4
        inc     ax
        mov     di, ax
        mov     ax, [PX]
        add     ax, (PW-2)*16
        sar     ax, 4
        mov     bp, ax
        mov     ax, [PY]
        sar     ax, 4
        shr     ax, 4                   ; leading row
        mov     si, ax
        mov     dx, di
.vr2:
        push    dx
        mov     ax, si
        call    solid
        pop     dx
        test    ax, ax
        jnz     .vhead
        inc     dx
        cmp     dx, bp
        jbe     .vr2
        jmp     .done
.vhead:
        mov     ax, [PY]
        cmp     ax, 0
        jge     .vh2
        xor     ax, ax                  ; ceiling: never rise above the screen top
        mov     word [VY], 0
.vh2:
        shl     ax, 4
        mov     [PY], ax
        mov     word [VY], 0
.done:
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; body size for move_player (words); caller sets
PBW     dw PW
PBH     dw PH

; ------------------------------------------------------------- platforms
; E_PLAT entry: ox, oy, type (0 = H, 1 = V), phase. Computed positions go to
; PLOC: plx, ply, pdx, pdy (pdx for riding).
PLOC    dw 24 dup (0)
RIDECT  dw 0

plat_tick:
        mov     si, E_PLAT
        mov     di, PLOC
        mov     ax, [plat_n]
        mov     [RIDECT], ax
.pt:
        cmp     word [RIDECT], 0
        je      .ptd
        dec     word [RIDECT]
        mov     ax, [si+6]              ; phase
        add     ax, PL_STEP
        and     ax, 0FFh
        mov     [si+6], ax
        mov     bx, ax
        mov     al, [SIN256+bx]
        cbw                             ; AX = sin (-127..127)
        mov     bx, ax
        mov     ax, [si+4]              ; type
        or      ax, ax
        jnz     .vplat
        ; horizontal: nx = ox + (sin*28)>>8
        mov     ax, bx
        mov     dx, PL_AMPL
        imul    dx                      ; dx:ax = sin*28
        mov     ax, dx
        shl     ax, 4                   ; fixed
        mov     dx, ax                  ; dx
        mov     ax, [si]
        add     ax, dx
        mov     [di], ax                ; plx
        mov     ax, [si+2]
        mov     [di+2], ax              ; ply
        mov     [di+4], dx              ; pdx
        mov     word [di+6], 0
        jmp     .ptnext
.vplat:
        mov     ax, bx
        mov     dx, PLV_AMPL
        imul    dx
        mov     ax, dx
        shl     ax, 4
        mov     dx, ax
        mov     ax, [si+2]
        sub     ax, PLV_MID
        add     ax, dx
        mov     [di+2], ax              ; ply
        mov     [di+6], dx              ; pdy
        mov     ax, [si]
        mov     [di], ax
        mov     word [di+4], 0
.ptnext:
        add     si, 8
        add     di, 8
        jmp     .pt
.ptd:
        ret

; ------------------------------------------------------------- player tick
player_tick:
        cld
        ; horizontal input
        mov     ax, [VX]
        cmp     byte [KEYL], 0
        je      .noL
        sub     ax, P_ACC
        jmp     .chk
.noL:
        cmp     byte [KEYR], 0
        je      .fric
        add     ax, P_ACC
.chk:
        cmp     ax, -P_MAX
        jge     .chk2
        mov     ax, -P_MAX
        jmp     .face
.chk2:
        cmp     ax, P_MAX
        jle     .face
        mov     ax, P_MAX
.face:
        cmp     byte [KEYL], 0
        jne     .faceL
        cmp     byte [KEYR], 0
        jne     .faceR
        jmp     .stv
.faceL:
        mov     word [FACE], -1
        jmp     .stv
.faceR:
        mov     word [FACE], 1
        jmp     .stv
.stv:
        mov     [VX], ax
        jmp     .coy
.fric:
        mov     bx, 87                  ; 0.34 per logic frame
        imul    bx
        mov     [VX], ax
        cmp     word [VX], 0
        jne     .coy
        cmp     word [VX], -1
        jge     .coy
        mov     word [VX], 0
.coy:
        cmp     byte [ONGRD], 0
        je      .nocoy
        mov     byte [COYOTE], 3
        jmp     .jbuf
.nocoy:
        cmp     byte [COYOTE], 0
        je      .jbuf
        dec     byte [COYOTE]
.jbuf:
        cmp     byte [KEYJ_P], 0
        je      .nojbuf
        mov     byte [JBUF], 3
        jmp     .jtry
.nojbuf:
        cmp     byte [JBUF], 0
        je      .jtry
        dec     byte [JBUF]
.jtry:
        cmp     byte [JBUF], 0
        je      .nojump
        cmp     byte [COYOTE], 0
        je      .nojump
        mov     word [VY], P_JUMP
        mov     byte [JBUF], 0
        mov     byte [COYOTE], 0
        mov     al, 1
        mov     cl, 1
        call    sfx_event
.nojump:
        cmp     byte [KEYJ], 0
        jne     .grav
        cmp     word [VY], -96
        jge     .grav
        mov     word [VY], -0x600
.grav:
        cmp     byte [KEYJ], 0
        je      .g1
        cmp     word [VY], 0
        jge     .g1
        mov     ax, P_GRAVH
        jmp     .g2
.g1:
        mov     ax, P_GRAV
.g2:
        add     [VY], ax
        cmp     word [VY], P_MAXF
        jle     .g3
        mov     ax, P_MAXF
        mov     [VY], ax
.g3:
        mov     ax, [VX]
        mov     bx, [VY]
        call    move_player
        ; ride platforms (falling only)
        mov     si, PLOC
        mov     ax, [plat_n]
        mov     [RIDECT], ax
.rp:
        cmp     word [RIDECT], 0
        je      .ridone
        dec     word [RIDECT]
        mov     ax, [VY]
        test    ax, 8000h
        js      .rpnext
        mov     bx, [PX]
        sar     bx, 4
        cmp     bx, [si]
        jl      .rpnext
        mov     ax, [si]
        add     ax, 48
        cmp     bx, ax
        jg      .rpnext
        mov     bx, [PY]
        sar     bx, 4
        add     bx, PH
        mov     ax, [si+2]              ; ply
        sub     bx, ax
        cmp     bx, 0
        jl      .rpnext
        cmp     bx, 20
        jg      .rpnext
        mov     ax, [si+2]
        sub     ax, PH
        shl     ax, 4
        mov     [PY], ax
        mov     word [VY], 0
        mov     byte [ONGRD], 1
        mov     ax, [si+4]
        add     [PX], ax
.rpnext:
        add     si, 8
        jmp     .rp
.ridone:
        ; camera never leaves the player behind (left edge)
        mov     ax, [CAMX]
        shl     ax, 4
        cmp     [PX], ax
        jge     .noedge
        mov     [PX], ax
        cmp     word [VX], 0
        jge     .noedge
        mov     word [VX], 0
.noedge:
        ; spike overlap -> death (body box x+2..x+PW-3, y+6..y+PH-1)
        mov     ax, [PY]
        sar     ax, 4
        add     ax, 6
        shr     ax, 4
        mov     dx, ax                  ; ty0
        mov     ax, [PY]
        add     ax, (PH-1)*16
        sar     ax, 4
        shr     ax, 4
        mov     si, ax                  ; ty1
        mov     ax, [PX]
        add     ax, (PW-3)*16
        sar     ax, 4
        shr     ax, 4
        mov     bp, ax                  ; tx1
.sprow:
        mov     di, [PX]
        sar     di, 4
        add     di, 2
        shr     di, 4                   ; tx0
.spcol:
        mov     ax, di
        call    spike_at
        or      ax, ax
        jnz     .die
        inc     di
        cmp     di, bp
        jbe     .spcol
        inc     dx
        cmp     dx, si
        jbe     .sprow
        ; fell off the world
        cmp     word [PY], (H+40)*16
        jl      .ok
        jmp     .die
.ok:
        ; camera follow
        call    camera_follow
        ret
.die:
        mov     byte [STATE], 2
        mov     word [STATE_T], 0
        mov     al, 11
        mov     cl, 1
        call    sfx_event               ; death jingle
        mov     al, 12
        mov     cl, 4
        call    sfx_event
        mov     al, 13
        mov     cl, 8
        call    sfx_event
        mov     al, 14
        mov     cl, 12
        call    sfx_event
        mov     al, 15
        mov     cl, 22
        call    sfx_event
        ret

; ------------------------------------------------------------- camera
camera_follow:
        mov     ax, [PX]
        sar     ax, 4
        add     ax, 5
        sub     ax, 140                 ; target
        cmp     ax, 0
        jge     .c1
        xor     ax, ax
.c1:
        mov     bx, [map_cols]
        shl     bx, 4
        sub     bx, 320
        cmp     ax, bx
        jle     .c2
        mov     ax, bx
.c2:
        sub     ax, [CAMX]              ; diff
        mov     bx, ax
        sar     bx, 1                   ; half-step smoothing
        add     [CAMX], bx
        mov     ax, [CAMX]
        cmp     ax, 0
        jge     .c3
        xor     ax, ax
        mov     [CAMX], ax
.c3:
        mov     bx, [map_cols]
        shl     bx, 4
        sub     bx, 320
        cmp     ax, bx
        jle     .c4
        mov     [CAMX], bx
.c4:
        ret

; ------------------------------------------------------------- slimes
; E_SLIME entry: x, y (8.8), vx, anim (words) + E_SLIME_D dead flag.
; Slimes spawn on platforms: walk sideways, flip when the way ahead is a
; wall or there is no floor to step on. No vertical physics in v1.
slime_tick:
        mov     si, E_SLIME
        mov     di, E_SLIME_D
        mov     ax, [slim_n]
        mov     [RIDECT], ax
.st:
        cmp     word [RIDECT], 0
        je      .std
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .stnext
        inc     word [si+6]             ; anim
        ; wall ahead at mid-body height?
        mov     dx, [si+2]
        sar     dx, 4
        add     dx, 5
        sar     dx, 4                   ; ty
        mov     ax, [si]
        sar     ax, 4
        mov     cx, [si+4]
        cmp     cx, 0
        jl      .swl
        add     ax, 13
        jmp     .sw2
.swl:
        sub     ax, 1
.sw2:
        sar     ax, 4                   ; tx
        call    solid
        or      ax, ax
        jnz     .sflip
        ; no floor ahead? (one tile below mid height)
        mov     dx, [si+2]
        sar     dx, 4
        add     dx, 16
        sar     dx, 4
        mov     ax, [si]
        sar     ax, 4
        mov     cx, [si+4]
        cmp     cx, 0
        jl      .fwl
        add     ax, 13
        jmp     .fw2
.fwl:
        sub     ax, 1
.fw2:
        sar     ax, 4
        call    solid
        or      ax, ax
        jz      .sflip
        ; walk
        mov     ax, [si]
        add     ax, cx
        mov     [si], ax
        jmp     .stnext
.sflip:
        neg     word [si+4]
.stnext:
        add     si, 8
        inc     di
        jmp     .st
.std:
        ret

; ------------------------------------------------- player vs slime hits
; IN: SI = slime entry, DI = dead flag. Reads player globals only.
slime_hit:
        cmp     byte [cs:CAPTURE], 0
        jne     .ret
        cmp     byte [di], 0
        jne     .ret
        ; horizontal overlap
        mov     ax, [PX]
        sar     ax, 4                   ; player left
        mov     bx, ax
        add     bx, PW                  ; player right
        mov     cx, [si]
        sar     cx, 4                   ; slime left
        cmp     bx, cx
        jle     .ret
        mov     dx, cx
        add     dx, 12                  ; slime right
        cmp     ax, dx
        jge     .ret
        ; vertical overlap
        mov     bx, [PY]
        sar     bx, 4
        add     bx, PH                  ; player bottom
        mov     cx, [si+2]
        sar     cx, 4                   ; slime top
        cmp     bx, cx
        jle     .ret
        mov     dx, cx
        add     dx, 10                  ; slime bottom
        mov     ax, [PY]
        sar     ax, 4                   ; player top
        cmp     ax, dx
        jge     .ret
        ; stomp? falling fast and feet near the slime top
        mov     ax, [VY]
        cmp     ax, 48
        jl      .hurt
        mov     ax, [PY]
        sar     ax, 4
        add     ax, PH
        sub     ax, cx
        cmp     ax, 8
        jg      .hurt
        mov     byte [di], 1
        mov     word [VY], -0x0D20
        add     word [SCORE], 200
        mov     al, 4
        mov     cl, 1
        call    sfx_event
        mov     al, 5
        mov     cl, 4
        call    sfx_event
        ret
.hurt:
        cmp     byte [cs:CAPTURE], 0
        jne     .ret                    ; capture mode: no interaction at all
        mov     byte [STATE], 2
        mov     word [STATE_T], 0
        mov     al, 11
        mov     cl, 1
        call    sfx_event
.ret:
        ret

; ------------------------------------------------------------- pickups
; Crystals, hearts, checkpoints and the flag: overlap tests against the
; player box, collected items flagged in CRYST_G/HEART_G/CKPT_ON.
pick_tick:
        ; crystals
        mov     si, [cryst_p]
        mov     di, CRYST_G
        mov     ax, [cryst_n]
        mov     [RIDECT], ax
.ct:
        cmp     word [RIDECT], 0
        je      .ht
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .ctnext
        mov     ax, [si]                ; crystal x
        mov     bx, [PX]
        sar     bx, 4
        add     bx, 5
        sub     ax, bx
        jns     .ct1
        neg     ax
.ct1:
        cmp     ax, 9
        jg      .ctnext
        mov     ax, [si+2]
        add     ax, 3
        mov     bx, [PY]
        sar     bx, 4
        add     bx, 7
        sub     ax, bx
        jns     .ct2
        neg     ax
.ct2:
        cmp     ax, 11
        jg      .ctnext
        mov     byte [di], 1
        inc     word [CGOT]
        add     word [SCORE], 100
        mov     al, 2
        mov     cl, 1
        call    sfx_event
        mov     al, 3
        mov     cl, 4
        call    sfx_event
.ctnext:
        add     si, 4
        inc     di
        jmp     .ct
.ht:
        ; hearts
        mov     si, [heart_p]
        mov     di, HEART_G
        mov     ax, [heart_n]
        mov     [RIDECT], ax
        or      ax, ax
        jz      .kt
.hloop:
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .hnext
        mov     ax, [si]
        mov     bx, [PX]
        sar     bx, 4
        add     bx, 5
        sub     ax, bx
        jns     .h1
        neg     ax
.h1:
        cmp     ax, 10
        jg      .hnext
        mov     ax, [si+2]
        add     ax, 4
        mov     bx, [PY]
        sar     bx, 4
        add     bx, 7
        sub     ax, bx
        jns     .h2
        neg     ax
.h2:
        cmp     ax, 12
        jg      .hnext
        mov     byte [di], 1
        inc     byte [LIVES]
        add     word [SCORE], 500
        mov     al, 8
        mov     cl, 1
        call    sfx_event
        mov     al, 9
        mov     cl, 4
        call    sfx_event
        mov     al, 10
        mov     cl, 8
        call    sfx_event
.hnext:
        add     si, 4
        inc     di
        cmp     word [RIDECT], 0
        jne     .hloop
.kt:
        ; checkpoints: activate on touch
        mov     si, [ckpt_p]
        mov     di, CKPT_ON
        mov     ax, [ckpt_n]
        mov     [RIDECT], ax
        or      ax, ax
        jz      .ft
.kloop:
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .knext
        mov     ax, [si]
        mov     bx, [PX]
        sar     bx, 4
        sub     ax, bx
        jns     .k1
        neg     ax
.k1:
        cmp     ax, 14
        jg      .knext
        mov     ax, [si+2]
        mov     bx, [PY]
        sar     bx, 4
        sub     ax, bx
        jns     .k2
        neg     ax
.k2:
        cmp     ax, 24
        jg      .knext
        mov     byte [di], 1
        mov     ax, [si]
        add     ax, 3
        mov     [RESPX], ax
        mov     ax, [si+2]
        add     ax, 1
        mov     [RESPY], ax
        add     word [SCORE], 50
        mov     al, 6
        mov     cl, 1
        call    sfx_event
        mov     al, 7
        mov     cl, 5
        call    sfx_event
.knext:
        add     si, 4
        inc     di
        cmp     word [RIDECT], 0
        jne     .kloop
.ft:
        ; flag
        mov     si, [flag_p]
        cmp     word [si], -1
        je      .fdone
        mov     ax, [si]
        mov     bx, [PX]
        sar     bx, 4
        add     bx, PW
        sub     ax, bx
        cmp     ax, 4
        jg      .fdone
        mov     ax, [si]
        mov     bx, [PX]
        sar     bx, 4
        sub     ax, bx
        cmp     ax, -12
        jl      .fdone
        mov     ax, [si+2]
        mov     bx, [PY]
        sar     bx, 4
        add     bx, PH
        sub     ax, bx
        cmp     ax, 0
        jl      .fdone
        ; level clear
        mov     byte [STATE], 3
        mov     word [STATE_T], 0
        add     word [SCORE], 1000
        mov     al, 16
        mov     cl, 1
        call    sfx_event
        mov     al, 17
        mov     cl, 4
        call    sfx_event
        mov     al, 18
        mov     cl, 7
        call    sfx_event
        mov     al, 19
        mov     cl, 10
        call    sfx_event
        mov     al, 20
        mov     cl, 13
        call    sfx_event
        mov     al, 21
        mov     cl, 16
        call    sfx_event
        mov     al, 22
        mov     cl, 19
        call    sfx_event
.fdone:
        ret

; ------------------------------------------------------------- death tick
death_tick:                     ; STATE 2
        inc     word [STATE_T]
        mov     ax, 43              ; fall away 2.7
        add     [VY], ax
        cmp     word [VY], 336
        jle     .d1
        mov     word [VY], 336
.d1:
        add     [PY], ax
        cmp     word [STATE_T], 27
        jb      .dd
        mov     word [STATE_T], 0
        dec     byte [LIVES]
        jz      .go
        ; respawn
        mov     byte [STATE], 1
        mov     ax, [RESPX]
        shl     ax, 4
        mov     [PX], ax
        mov     ax, [RESPY]
        shl     ax, 4
        mov     [PY], ax
        mov     word [VX], 0
        mov     word [VY], 0
        call    reset_slimes
        call    camera_follow
        ret
.go:
        mov     byte [STATE], 4         ; game over
.dd:
        ret

; ------------------------------------------------------------- clear tick
clear_tick:                     ; STATE 3
        inc     word [STATE_T]
        cmp     word [STATE_T], 50
        jb      .cd
        mov     word [STATE_T], 0
        cmp     byte [LEVEL], 0
        je      .next
        mov     byte [STATE], 5         ; won the game
        ret
.next:
        inc     byte [LEVEL]
        mov     byte [STATE], 1
        call    load_level
.cd:
        ret

; ------------------------------------------------------------- load level
load_level:
        cld
        push    ax
        mov     ax, cs
        mov     es, ax
        pop     ax
        cmp     byte [LEVEL], 0
        je      .one
        ; level 2
        mov     word [map_ptr], MAP2 + 3
        mov     ax, [MAP2+1]
        mov     [map_cols], ax
        mov     byte [map_rows], 12
        mov     ax, [CRYST_C2]
        mov     [cryst_n], ax
        mov     word [cryst_p], CRYST2
        mov     ax, [SLIME_C2]
        mov     [slime_n], ax
        mov     word [slime_p], SLIME2
        mov     ax, [PLATH_C2]
        mov     [plath_n], ax
        mov     word [plath_p], PLATH2
        mov     ax, [PLATV_C2]
        mov     [platv_n], ax
        mov     word [platv_p], PLATV2
        mov     ax, [CKPT_C2]
        mov     [ckpt_n], ax
        mov     word [ckpt_p], CKPT2
        mov     ax, [HEART_C2]
        mov     [heart_n], ax
        mov     word [heart_p], HEART2
        mov     ax, [SPAWN2]
        mov     [RESPX], ax
        mov     ax, [SPAWN2+2]
        mov     [RESPY], ax
        mov     word [flag_p], FLAG2
        mov     ax, [MUSIC2]
        mov     [cur_song], ax
        jmp     .common
.one:
        mov     word [map_ptr], MAP1 + 3
        mov     ax, [MAP1+1]
        mov     [map_cols], ax
        mov     byte [map_rows], 12
        mov     ax, [CRYST_C1]
        mov     [cryst_n], ax
        mov     word [cryst_p], CRYST1
        mov     ax, [SLIME_C1]
        mov     [slime_n], ax
        mov     word [slime_p], SLIME1
        mov     ax, [PLATH_C1]
        mov     [plath_n], ax
        mov     word [plath_p], PLATH1
        mov     ax, [PLATV_C1]
        mov     [platv_n], ax
        mov     word [platv_p], PLATV1
        mov     ax, [CKPT_C1]
        mov     [ckpt_n], ax
        mov     word [ckpt_p], CKPT1
        mov     ax, [HEART_C1]
        mov     [heart_n], ax
        mov     word [heart_p], HEART1
        mov     ax, [SPAWN1]
        mov     [RESPX], ax
        mov     ax, [SPAWN1+2]
        mov     [RESPY], ax
        mov     word [flag_p], FLAG1
        mov     ax, [MUSIC1]
        mov     [cur_song], ax
.common:
        ; clear flags
        mov     di, CRYST_G
        mov     cx, 48
        xor     al, al
        rep     stosb
        mov     di, HEART_G
        mov     cx, 8
        rep     stosb
        mov     di, CKPT_ON
        mov     cx, 8
        rep     stosb
        mov     di, E_SLIME_D
        mov     cx, 8
        rep     stosb
        mov     word [CGOT], 0
        ; copy slimes into runtime records
        mov     si, [slime_p]
        mov     di, E_SLIME
        mov     cx, [slime_n]
        shl     cx, 2                   ; 4 words each
        mov     cx, [slime_n]
        shl     cx, 2
        jcxz    .nos
        rep     movsw
.nos:
        ; platforms into E_PLAT with phase 0
        mov     di, E_PLAT
        mov     si, [plath_p]
        mov     cx, [plath_n]
        shl     cx, 2
        jcxz    .noh
        rep     movsw
.noh:
        mov     si, [platv_p]
        mov     cx, [platv_n]
        shl     cx, 2
        jcxz    .nov
        rep     movsw
.nov:
        mov     di, E_PLAT
        mov     cx, [plath_n]
        add     cx, [platv_n]
.phz:
        jcxz    .phzd
        mov     word [di+6], 0          ; phase
        add     di, 8
        dec     cx
        jmp     .phz
.phzd:
        ; total platforms
        mov     ax, [plath_n]
        add     ax, [platv_n]
        mov     [plat_n], ax
        ; player at spawn
        mov     ax, [RESPX]
        shl     ax, 4
        mov     [PX], ax
        mov     ax, [RESPY]
        shl     ax, 4
        mov     [PY], ax
        mov     word [VX], 0
        mov     word [VY], 0
        mov     word [CAMX], 0
        call    camera_follow
        ; start the level music
        cmp     word [cur_song], 0
        je      .nomusic
        mov     bx, [cur_song]
        call    music_play
.nomusic:
        ret

; revive all slimes at their current positions (respawn)
reset_slimes:
        mov     di, E_SLIME_D
        mov     cx, 8
        xor     al, al
        rep     stosb
        ret

SGF     db 'SG.RAW', 0
SHF     db 'SH.RAW', 0
SVALF   db 'SVAL.RAW', 0
SH0F    db 'SH0.RAW', 0
SH1F    db 'SH1.RAW', 0
SH2F    db 'SH2.RAW', 0
SJF     db 'SJ.RAW', 0
SKF     db 'SK.RAW', 0
SLF     db 'SL.RAW', 0

