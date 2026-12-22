; dosman.asm — DOSMAN: a Tandy 1000-era side-scrolling platformer.
; Pure 8086 assembly, .COM format, NASM syntax.
;
; Video: Tandy/PCjr mode 9h (320x200, 16 colors), frame composed in a
; 16 KB shadow buffer and pushed to B800 with one REP MOVSW.
; Sound: SN76489 at port C0h (three square voices + noise drums).
; Timing: poll the retrace bit at 3DAh; logic runs every 3rd retrace (~20 Hz).
; Input: INT 09h hook writes our own key bytes, then chains the original.
;
; Command line: "DOSMAN C" runs 400 logic frames in CAPTURE mode, dumps the
; shadow buffer to DOSCAP.RAW and exits — headless regression testing.
; Otherwise: ESC quits, M mutes, R restarts the level.

org 100h
        jmp     main            ; .COM entry point is the first byte!

%include "gen/tiles.inc"
%include "gen/sprites.inc"
%include "gen/music.inc"
%include "gen/maps.inc"
%include "video.asm"
%include "music.asm"
%include "play.asm"

SKYCOL  equ 9

; ---- input state ----
KEYL    db 0                    ; held
KEYR    db 0
KEYJ    db 0
KEYJ_P  db 0                    ; jump edge (one logic tick)
KEYE_P  db 0                    ; enter edge
KEYESC  db 0                    ; esc pressed
KEYM_P  db 0
KEYRST_P db 0
mute_on db 0
old09   dw 0, 0
RTICK   dw 0
CAPT_T  dw 0
TF      db 'TPROG.RAW', 0
TBUF    db 32 dup (0)
SBUF2   db 16 dup (42h)


main:
        cld
        xor     ax, ax
        mov     es, ax
        mov     ax, [es:9*4]
        mov     [old09], ax
        mov     ax, [es:9*4+2]
        mov     [old09+2], ax
        mov     ax, int9_hook
        cli
        mov     [es:9*4], ax
        mov     ax, cs
        mov     [es:9*4+2], ax
        sti
        cld                     ; BIOS int 10h may leave DF set
        call    vid_init
        mov     ax, cs
        mov     es, ax
        ; command line: "C" for capture mode
        mov     si, 80h
        mov     cl, [si]
        cmp     cl, 0
        je      .nocap
        mov     cl, [si+2]
        or      cl, 20h
        cmp     cl, 'c'
        jne     .nocap
        mov     byte [CAPTURE], 1
.nocap:
        mov     byte [STATE], 0         ; title
        mov     bx, SONG_TITLE
        call    music_play
; ---- CAPTURE mode: no timing dependency — run N logic ticks and dump
        cmp     byte [CAPTURE], 0
        je      .nocap2
.caplp:
        call    logic_tick
        inc     word [CAPT_T]
        test    word [CAPT_T], 7
        jnz     .capnob
        push    ax
        mov     ax, [CAPT_T]
        mov     [TBUF], ax
        mov     al, [STATE]
        mov     [TBUF+2], al
        mov     al, [ONGRD]
        mov     [TBUF+3], al
        mov     ax, [PX]
        sar     ax, 4
        mov     [TBUF+4], ax
        mov     ax, [PY]
        sar     ax, 4
        mov     [TBUF+6], ax
        mov     ax, [VY]
        sar     ax, 4
        mov     [TBUF+8], ax
        mov     ax, [PLOC+2]
        mov     [TBUF+10], ax           ; PLOC[0].ply
        mov     ax, [PLOC+10]
        mov     [TBUF+12], ax           ; PLOC[1].ply
        mov     ax, [E_PLAT+2]
        mov     [TBUF+14], ax           ; E_PLAT[0].oy
        mov     ax, [E_PLAT+10]
        mov     [TBUF+16], ax           ; E_PLAT[1].oy
        mov     ax, [plat_n]
        mov     [TBUF+18], ax
        mov     ax, [plath_n]
        mov     [TBUF+20], ax
        mov     ax, [map_ptr]
        mov     [TBUF+22], ax
        mov     si, [map_ptr]
        add     si, 9*128
        mov     di, TBUF+24
        mov     cx, 8
.mcp:
        mov     al, [si]
        mov     [di], al
        inc     si
        inc     di
        loop    .mcp
        mov     dx, TF
        mov     cx, 32
        mov     si, TBUF
        call    dump_file
        pop     ax
.capnob:
        cmp     word [CAPT_T], 400
        jb      .caplp
        call    render_frame
        call    dump_capture
        call    restore_int9
        mov     ax, 4C00h
        int     21h
.nocap2:
.loop:
.v1:    in      al, dx
        test    al, 8
        jnz     .v1                     ; wait retrace to end
.v2:    in      al, dx
        test    al, 8
        jz      .v2                     ; wait retrace to start
        inc     word [RTICK]
        cmp     word [RTICK], 3
        jb      .render
        mov     word [RTICK], 0
        call    logic_tick
.render:
        call    render_frame
        cmp     byte [CAPTURE], 0
        je      .go
        inc     word [CAPT_T]
        cmp     word [CAPT_T], 400
        jb      .go
        call    dump_capture
        call    restore_int9
        mov     ax, 4C00h
        int     21h
.go:
        jmp     .loop

restore_int9:
        xor     ax, ax
        mov     es, ax
        cli
        mov     ax, [old09]
        mov     [es:9*4], ax
        mov     ax, [old09+2]
        mov     [es:9*4+2], ax
        sti
        ret

; ---- INT 09h: keyboard IRQ. Make codes set our bytes, breaks clear them;
; chain to the original handler (which keeps the BIOS keyboard buffer).
int9_hook:
        push    ax
        in      al, 60h
        cmp     al, 4Bh                 ; left make
        jne     .n1
        mov     byte [KEYL], 1
.n1:    cmp     al, 0CBh                ; left break
        jne     .n2
        mov     byte [KEYL], 0
.n2:    cmp     al, 4Dh                 ; right make
        jne     .n3
        mov     byte [KEYR], 1
.n3:    cmp     al, 0CDh
        jne     .n4
        mov     byte [KEYR], 0
.n4:    cmp     al, 48h                 ; up make
        jne     .n5
        mov     byte [KEYJ], 1
        cmp     byte [KEYJ_P], 0
        jne     .n5
        mov     byte [KEYJ_P], 1
.n5:    cmp     al, 0C8h                ; up break
        jne     .n6
        mov     byte [KEYJ], 0
.n6:    cmp     al, 39h                 ; space make
        jne     .n7
        mov     byte [KEYJ], 1
        cmp     byte [KEYJ_P], 0
        jne     .n7
        mov     byte [KEYJ_P], 1
.n7:    cmp     al, 0B9h                ; space break
        jne     .n8
        mov     byte [KEYJ], 0
.n8:    cmp     al, 1Ch                 ; enter make
        jne     .n9
        cmp     byte [KEYE_P], 0
        jne     .n9
        mov     byte [KEYE_P], 1
.n9:    cmp     al, 1                   ; esc make
        jne     .n10
        mov     byte [KEYESC], 1
.n10:   cmp     al, 32h                 ; M make
        jne     .n11
        cmp     byte [KEYM_P], 0
        jne     .n11
        mov     byte [KEYM_P], 1
.n11:   cmp     al, 13h                 ; R make
        jne     .n12
        cmp     byte [KEYRST_P], 0
        jne     .n12
        mov     byte [KEYRST_P], 1
.n12:
        pop     ax
        jmp     far [old09]

; ---------------------------------------------------------------- logic

; dbg: write AL to the Bochs E9h debug console (staging logs it)
dbg_out:
        push    ax
        push    dx
        mov     dx, 0E9h
        out     dx, al
        pop     dx
        pop     ax
        ret
logic_tick:
        cld                     ; defensive: DF may be set by BIOS/DOS
        push    ax
        mov     ax, cs
        mov     es, ax
        pop     ax
        mov     al, 'T'
        call    dbg_out
        call    sfx_tick
        mov     al, 't'
        call    dbg_out
        cmp     byte [STATE], 0
        je      .title
        cmp     byte [STATE], 1
        je      .play
        cmp     byte [STATE], 2
        je      .dying
        cmp     byte [STATE], 3
        je      .clear
        cmp     byte [STATE], 4
        je      .over
        cmp     byte [STATE], 5
        je      .win
        jmp     .common
.title:
        cmp     byte [CAPTURE], 0
        je      .t0
        cmp     word [CAPT_T], 40
        jb      .t0
        jmp     .tstart
.t0:
        cmp     byte [KEYE_P], 0
        je      .t1
.tstart:
        mov     byte [KEYE_P], 0
        mov     word [SCORE], 0
        mov     byte [LIVES], 3
        mov     byte [LEVEL], 0
        mov     byte [STATE], 1
        call    load_level
        jmp     .common
.t1:
        jmp     .common
.play:
        mov     al, 'P'
        call    dbg_out
        call    plat_tick
        mov     al, 'p'
        call    dbg_out
        call    player_tick
        mov     al, 'q'
        call    dbg_out
        cmp     byte [STATE], 1
        jne     .common
        call    slime_tick
        mov     si, E_SLIME
        mov     di, E_SLIME_D
        mov     ax, [slim_n]
        mov     [RIDECT], ax
.sh:
        cmp     word [RIDECT], 0
        je      .shd
        dec     word [RIDECT]
        call    slime_hit
        cmp     byte [STATE], 1
        jne     .common
        add     si, 8
        inc     di
        jmp     .sh
.shd:
        call    pick_tick
        jmp     .common
.dying:
        call    death_tick
        jmp     .common
.clear:
        call    clear_tick
        jmp     .common
.over:
        cmp     byte [KEYE_P], 0
        je      .common
        mov     byte [KEYE_P], 0
        mov     byte [STATE], 0
        call    music_stop
        mov     bx, SONG_TITLE
        call    music_play
        jmp     .common
.win:
        cmp     byte [KEYE_P], 0
        je      .common
        mov     byte [KEYE_P], 0
        mov     byte [STATE], 0
        call    music_stop
        mov     bx, SONG_TITLE
        call    music_play
        jmp     .common
.common:
        mov     al, 'M'
        call    dbg_out
        call    music_tick
        mov     al, 'm'
        call    dbg_out
        cmp     byte [KEYESC], 0
        je      .k1
        call    restore_int9
        mov     ax, 4C00h
        int     21h
.k1:
        cmp     byte [KEYM_P], 0
        je      .k2
        mov     byte [KEYM_P], 0
        xor     byte [mute_on], 1
.k2:
        cmp     byte [KEYRST_P], 0
        je      .k3
        mov     byte [KEYRST_P], 0
        cmp     byte [STATE], 1
        jne     .k3
        mov     byte [STATE], 2
        mov     word [STATE_T], 0
        dec     byte [LIVES]
        mov     al, 11
        mov     cl, 1
        call    sfx_event
.k3:
        mov     byte [KEYJ_P], 0
        ret

; ---------------------------------------------------------------- render
render_frame:
        cld
        push    ax
        mov     ax, cs
        mov     es, ax
        pop     ax
        cmp     byte [STATE], 0
        je      .rtitle
        cmp     byte [STATE], 4
        je      .rover
        cmp     byte [STATE], 5
        je      .rwin
        cmp     byte [LEVEL], 0
        je      .rsky1
        mov     al, 0
        jmp     .rclr
.rsky1:
        mov     al, SKYCOL
.rclr:
        call    vid_clear
        call    draw_tiles
        call    draw_entities
        call    draw_entities_2
        call    draw_player
        call    draw_hud
        cmp     byte [STATE], 3
        jne     .rflip
        mov     cl, 100
        mov     dx, 84
        mov     si, 120
        mov     bp, 26
        mov     al, 4
        call    draw_rect
        mov     si, banner_clear
        mov     cl, 112
        mov     dx, 92
        mov     al, 15
        call    draw_text
.rflip:
        call    vid_flip
        ret
.rtitle:
        call    draw_title
        call    vid_flip
        ret
.rover:
        call    vid_clear
        mov     si, banner_over
        mov     cl, 88
        mov     dx, 92
        mov     al, 12
        call    draw_text
        call    vid_flip
        ret
.rwin:
        call    vid_clear
        mov     si, banner_win
        mov     cl, 56
        mov     dx, 80
        mov     al, 11
        call    draw_text
        call    vid_flip
        ret

banner_clear db 'LEVEL CLEAR!', 0
banner_over  db 'GAME OVER  PRESS ENTER', 0
banner_win   db 'YOU ESCAPED THE CAVERNS!', 0

; ---- title screen ----
title_blink db 0
draw_title:
        mov     al, 0
        call    vid_clear
        mov     si, t_dosman
        mov     cl, 132
        mov     dx, 60
        mov     al, 12
        call    draw_text
        mov     si, t_sub
        mov     cl, 104
        mov     dx, 80
        mov     al, 11
        call    draw_text
        inc     byte [title_blink]
        cmp     byte [title_blink], 64
        jb      .tb
        mov     byte [title_blink], 0
.tb:
        cmp     byte [title_blink], 32
        jae     .tb2
        mov     si, t_press
        mov     cl, 112
        mov     dx, 110
        mov     al, 14
        call    draw_text
.tb2:
        mov     si, t_help
        mov     cl, 92
        mov     dx, 140
        mov     al, 15
        call    draw_text
        mov     si, t_copy
        mov     cl, 88
        mov     dx, 170
        mov     al, 7
        call    draw_text
        ; marching slime
        mov     ax, [CAPT_T]
        add     ax, [RTICK]
        mov     bx, 3
        mul     bx
        xor     dx, dx
        mov     cx, 340
        div     cx
        mov     cx, dx
        mov     dx, 156
        mov     ax, 0FFh
        call    blit_sprite
        ret

t_dosman db 'D O S M A N', 0
t_sub    db 'A TANDY 1000 ADVENTURE', 0
t_press  db 'PRESS ENTER TO START', 0
t_help   db 'ARROWS RUN   SPACE JUMP', 0
t_copy   db '(C) 1987 DOSMAN SOFTWARE', 0

; ---- tiles ----
CAMX16  dw 0
EPTR    dw 0
C0      dw 0
TROW    dw 0
TCOL    dw 0
draw_tiles:
        mov     ax, [CAMX]
        and     ax, 0FFF0h              ; whole-tile camera
        mov     [CAMX16], ax
        shr     ax, 4
        mov     [C0], ax
        mov     word [TROW], 0
.tr:
        cmp     word [TROW], 12
        jge     .trd
        mov     ax, [C0]
        mov     [TCOL], ax
        mov     di, 21                  ; visible tile count
.tcl:
        cmp     di, 0
        je      .trnext
        mov     ax, [TROW]
        mov     bx, ax
        shl     bx, 7
        add     bx, [TCOL]
        sub     bx, [C0]
        mov     si, [map_ptr]
        mov     al, [si+bx]
        cmp     al, 0
        je      .tclnext
        xor     ah, ah
        shl     ax, 1
        mov     si, ax
        add     si, TILE_TABLE
        mov     bx, [si]
        mov     cx, [TCOL]
        sub     cx, [C0]
        mov     dx, [TROW]
        call    blit_tile
.tclnext:
        inc     word [TCOL]
        dec     di
        jmp     .tcl
.trnext:
        inc     word [TROW]
        jmp     .tr
.trd:
        ret

; ---- entities: platforms, crystals, hearts, checkpoints, flag, slimes ----
draw_entities:
        mov     si, PLOC
        mov     ax, [plat_n]
        mov     [RIDECT], ax
.pe:
        cmp     word [RIDECT], 0
        je      .pe2
        dec     word [RIDECT]
        mov     [EPTR], si
        mov     ax, [si]
        sub     ax, [CAMX16]
        cmp     ax, -48
        jl      .penext
        cmp     ax, 320
        jge     .penext
        mov     cx, ax
        mov     dx, [si+2]
        mov     si, 48
        mov     bp, 8
        mov     al, 8
        call    draw_rect
        mov     si, [EPTR]
.penext:
        add     si, 8
        jmp     .pe
.pe2:
        mov     si, [cryst_p]
        mov     di, CRYST_G
        mov     ax, [cryst_n]
        mov     [RIDECT], ax
.ce:
        cmp     word [RIDECT], 0
        je      .ce2
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .cenext
        mov     ax, [si]
        sub     ax, [CAMX16]
        cmp     ax, -8
        jl      .cenext
        cmp     ax, 320
        jge     .cenext
        mov     bx, ax
        and     bx, 1
        mov     cx, ax
        cmp     bx, 0
        je      .ceok
        dec     cx
.ceok:
        shr     cx, 1
        mov     dx, [si+2]
        add     dx, 6
        mov     ax, 0FFh
        add     bx, 5*4                 ; SPR_CRYST block
        mov     ax, 0FFh
        call    blitn
.cenext:
        add     si, 4
        inc     di
        jmp     .ce
.ce2:
        ret

; ---- blit named sprite: BX = SPR_TABLE word-index (name*4 + face*2 + parity),
; CX = byte x offset, DX = y, AL = 0FFh for per-pixel color
blitn:
        push    bx
        add     bx, bx
        add     bx, SPR_TABLE
        mov     bx, [bx]
        call    blit_sprite
        pop     bx
        ret

; hearts (pickups)
draw_entities_2:
        mov     si, [heart_p]
        mov     di, HEART_G
        mov     ax, [heart_n]
        mov     [RIDECT], ax
.he:
        cmp     word [RIDECT], 0
        je      .he2
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .henext
        mov     ax, [si]
        sub     ax, [CAMX16]
        cmp     ax, -8
        jl      .henext
        cmp     ax, 320
        jge     .henext
        mov     bx, ax
        and     bx, 1
        mov     cx, ax
        cmp     bx, 0
        je      .heok
        dec     cx
.heok:
        shr     cx, 1
        mov     dx, [si+2]
        add     dx, 6
        add     bx, 6*4                 ; SPR_HEART block
        mov     ax, 0FFh
        call    blitn
.henext:
        add     si, 4
        inc     di
        jmp     .he
.he2:
        ; checkpoints: gray pole, green flag when on
        mov     si, [ckpt_p]
        mov     di, CKPT_ON
        mov     ax, [ckpt_n]
        mov     [RIDECT], ax
.ke:
        cmp     word [RIDECT], 0
        je      .ke2
        dec     word [RIDECT]
        mov     [EPTR], si
        mov     ax, [si]
        sub     ax, [CAMX16]
        add     ax, 7
        cmp     ax, -4
        jl      .kenext
        cmp     ax, 320
        jge     .kenext
        mov     cx, ax
        mov     dx, [si+2]
        mov     bp, 16
        mov     si, 2
        mov     al, 15
        call    draw_rect
        mov     si, [EPTR]
        mov     ax, [si]
        sub     ax, [CAMX16]
        add     ax, 9
        mov     cx, ax
        mov     dx, [si+2]
        add     dx, 1
        mov     si, 6
        mov     bp, 4
        mov     al, 8
        cmp     byte [di], 0
        je      .kego
        mov     al, 10
.kego:
        call    draw_rect
.kenext:
        add     si, 4
        inc     di
        jmp     .ke
.ke2:
        ; flag (goal)
        mov     si, [flag_p]
        cmp     word [si], -1
        je      .fl2
        mov     [EPTR], si
        mov     ax, [si]
        sub     ax, [CAMX16]
        add     ax, 7
        cmp     ax, -12
        jl      .fl2
        cmp     ax, 320
        jge     .fl2
        mov     cx, ax
        mov     dx, [si+2]
        sub     dx, 24
        mov     bp, 40
        mov     si, 2
        mov     al, 15
        call    draw_rect
        mov     si, [EPTR]
        mov     ax, [si]
        sub     ax, [CAMX16]
        add     ax, 9
        mov     cx, ax
        mov     dx, [si+2]
        sub     dx, 22
        mov     si, 8
        mov     bp, 7
        mov     al, 12
        call    draw_rect
        add     cx, 3
        add     dx, 2
        mov     si, 2
        mov     bp, 2
        mov     al, 15
        call    draw_rect
.fl2:
.sestart:
        mov     si, E_SLIME
        mov     di, E_SLIME_D
        mov     ax, [slim_n]
        mov     [RIDECT], ax
.se:
        cmp     word [RIDECT], 0
        je      .sedone
        dec     word [RIDECT]
        cmp     byte [di], 0
        jne     .senext
        mov     ax, [si]
        sar     ax, 4
        sub     ax, [CAMX16]
        cmp     ax, -16
        jl      .senext
        cmp     ax, 320
        jge     .senext
        mov     bx, ax
        and     bx, 1
        mov     cx, ax
        cmp     bx, 0
        je      .seok
        dec     cx
.seok:
        shr     cx, 1
        mov     dx, [si+2]
        sar     dx, 4
        add     dx, 4
        mov     ax, [si+6]
        and     ax, 20h
        jz      .se1
        add     bx, 4*4                 ; SPR_SLIME2 block
        jmp     .sego
.se1:
        add     bx, 3*4                 ; SPR_SLIME1 block
.sego:
        mov     ax, 0FFh
        call    blitn
.senext:
        add     si, 8
        inc     di
        jmp     .se
.sedone:
        ret

; ---- player ----
draw_player:
        cmp     byte [STATE], 2
        jne     .pn1
        mov     ax, [STATE_T]
        test    ax, 2
        jz      .pn1
        ret                             ; death blink
.pn1:
        mov     ax, [PX]
        sar     ax, 4
        sub     ax, [CAMX16]
        cmp     ax, -16
        jl      .pd
        cmp     ax, 320
        jge     .pd
        mov     bx, ax
        and     bx, 1
        mov     cx, ax
        cmp     bx, 0
        je      .pok
        dec     cx
.pok:
        shr     cx, 1
        mov     dx, [PY]
        sar     dx, 4
        cmp     byte [ONGRD], 0
        jne     .pgr
        mov     ax, 2*4                 ; SPR_JUMP block
        jmp     .psel
.pgr:
        mov     ax, [ANIM]
        shr     ax, 2
        and     ax, 1
        jz      .p1
        mov     ax, 1*4                 ; SPR_RUN2
        jmp     .psel
.p1:
        xor     ax, ax                  ; SPR_RUN1
.psel:
        cmp     word [FACE], -1
        jne     .pf1
        add     ax, 2
.pf1:
        add     bx, ax
        mov     ax, 0FFh
        call    blitn
        ret
.pd:
        ret

; ---- HUD ----
DEC6BUF db 6 dup (0), 0
dec6:                           ; AX -> "000000" ascii in DEC6BUF
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        mov     di, DEC6BUF + 5
        mov     bx, 10
        mov     cx, 6
.dl:
        xor     dx, dx
        div     bx
        add     dl, '0'
        mov     [di], dl
        dec     di
        loop    .dl
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

draw_hud:
        ; score
        mov     ax, [SCORE]
        call    dec6
        mov     si, hud_score
        mov     cl, 4
        mov     dx, 2
        mov     al, 15
        call    draw_text
        mov     si, DEC6BUF
        mov     cl, 44
        mov     dx, 2
        mov     al, 15
        call    draw_text
        ; crystals
        mov     si, hud_crys
        mov     cl, 128
        mov     dx, 2
        mov     al, 11
        call    draw_text
        mov     ax, [CGOT]
        call    dec6
        mov     si, DEC6BUF
        mov     cl, 176
        mov     dx, 2
        mov     al, 11
        call    draw_text
        mov     ax, [cryst_n]
        call    dec6
        mov     si, DEC6BUF
        mov     cl, 200
        mov     dx, 2
        mov     al, 11
        call    draw_text
        ; lives as hearts
        mov     ax, 0
.hlb:
        cmp     al, [LIVES]
        jge     .hle
        cmp     al, 5
        jge     .hle
        push    ax
        mov     cx, 256
        add     cx, ax
        mov     cx, ax
        shl     cx, 1
        add     cx, 240
        mov     dx, 2
        xor     bx, bx
        mov     ax, 0FFh
        call    blitn
        pop     ax
        inc     al
        jmp     .hlb
.hle:
        ; level number
        mov     si, hud_lvl
        mov     cx, 288
        mov     dx, 2
        mov     al, 14
        call    draw_text
        mov     al, [LEVEL]
        add     al, '1'
        mov     [hud_dig], al
        mov     si, hud_dig
        mov     cx, 300
        mov     dx, 2
        mov     al, 14
        call    draw_text
        ; level name bottom-left
        cmp     byte [LEVEL], 0
        je      .nm1
        mov     si, NAME2
        jmp     .nm2
.nm1:
        mov     si, NAME1
.nm2:
        mov     cl, 4
        mov     dx, 186
        mov     al, 15
        call    draw_text
        ret

hud_score db 'SCORE', 0
hud_crys  db 'CRYSTALS', 0
hud_lvl   db 'L', 0
hud_dig   db '1', 0

; ---- capture dump ----
; DX = filename ptr, CX = byte count, SI = buffer ptr
DFL     dw 0
dump_file:
        cld
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        mov     [DFL], cx
        xor     cx, cx                  ; attributes = normal
        mov     ah, 3Ch
        int     21h                     ; create: DX = name
        jc      .df
        mov     bx, ax                  ; handle
        mov     dx, si
        mov     cx, [DFL]
        mov     ah, 40h
        int     21h
        mov     ah, 3Eh
        int     21h
.df:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
CAPF    db 'DOSCAP.RAW', 0
dump_capture:
        mov     dx, CAPF
        mov     cx, 32768
        mov     si, SHADOW
        call    dump_file
        ret
