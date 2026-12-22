; music.asm — SN76489 driver, sequencer and SFX.
; The PSG lives at I/O port C0h (Tandy 1000/PCjr). Register write protocol:
; a byte with bit7=1 latches register CCC (bits 6-4): 0/2/4 = tone 1-3,
; 6 = noise control, 1/3/5/7 = attenuators; a byte with bit7=0 then loads
; data. Tone period is 10 bits: a fine data write loads bits 0-3, a coarse
; data write bits 4-9. Frequency = 3579545 / (32 * period).
;
; Sequencer: genassets emits, per song, a header — frames-per-step byte,
; steps count, then relative offsets to the LEAD/BASS/ARP tone tables
; (dw per step, 0 = rest) and the VOLS block (5 bytes per step: lead, bass,
; arp attenuator, noise control, noise attenuator).
; Header layout: 0:frames 1:pad 2:steps 4:LEAD 6:BASS 8:ARP 10:VOLS.
; SFX run through a tiny event queue; codes touching voice 2 set DUCK so
; the sequencer quiets the arp — the asm version of the web channel steal.

; ---------------------------------------------------------------- PSG writes
; IN: AX = period, CX = channel 0..2. All caller registers preserved.
psg_tone:
        push    ax
        push    bx
        push    cx
        push    dx
        mov     dx, PSGPORT
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1                   ; ch*32 = CCC
        mov     al, 80h
        or      al, cl                  ; latch tone register
        out     dx, al
        mov     bx, ax
        and     bx, 03FFh               ; period is 10 bits — clamp garbage
        mov     al, bl
        and     al, 0Fh                 ; fine data
        out     dx, al
        mov     al, 80h
        or      al, cl                  ; re-latch
        out     dx, al
        mov     al, bl
        shr     al, 1
        shr     al, 1
        shr     al, 1
        shr     al, 1
        and     al, 3Fh                 ; coarse data
        out     dx, al
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; IN: AL = attenuation 0(loud)..15(silent), CX = channel 0..2 or 3=noise
psg_vol:
        push    ax
        push    cx
        push    dx
        mov     dx, PSGPORT
        push    ax
        mov     al, 0F0h                ; noise volume latch (CCC=7)
        cmp     cx, 3
        je      .have
        mov     al, 090h
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        shl     cx, 1
        or      al, cl                  ; CCC = 1,3,5
.have:
        out     dx, al
        pop     ax
        and     al, 0Fh
        out     dx, al
        pop     dx
        pop     cx
        pop     ax
        ret

; IN: AL = control (bit2 white/periodic, bits0-1 rate)
psg_noise:
        push    ax
        push    dx
        mov     dx, PSGPORT
        mov     ah, al
        mov     al, 0E0h
        out     dx, al
        mov     al, ah
        and     al, 07h
        out     dx, al
        pop     dx
        pop     ax
        ret

; ---------------------------------------------------------------- sequencer
song_ptr   dw 0
mus_step   dw 0
mus_ctr    dw 0
duck       dw 0                 ; frames left to keep the arp quiet

music_play:                     ; BX = song base
        mov     [song_ptr], bx
        mov     word [mus_step], 0
        mov     ax, [bx]
        mov     [mus_ctr], ax
        ret
music_stop:
        mov     word [song_ptr], 0
        ret

music_tick:
        cmp     word [song_ptr], 0
        je      .out
        cmp     word [duck], 0
        je      .noduck
        dec     word [duck]
        mov     ax, 15
        mov     cx, 2
        call    psg_vol                 ; arp silent this frame
.noduck:
        dec     word [mus_ctr]
        jnz     .out
        mov     bx, [song_ptr]
        mov     ax, [bx]
        mov     [mus_ctr], ax
        mov     cx, 0                   ; voice
.vloop:
        mov     si, [bx+4]
        add     si, bx
        mov     ax, [mus_step]
        add     ax, ax
        add     si, ax
        mov     ax, [si]
        or      ax, ax
        jz      .vtone
        call    psg_tone                ; AX = period, CX = voice
.vtone:
        mov     si, [bx+10]
        add     si, bx
        mov     ax, [mus_step]
        mov     di, 5
        mul     di
        add     si, ax
        add     si, cx
        mov     ax, [si]
        cmp     cx, 2
        je      .v2
        call    psg_vol
        inc     cx
        cmp     cx, 3
        jb      .vloop
        jmp     .drums
.v2:
        cmp     word [duck], 0
        je      .v2go
        mov     ax, 15
.v2go:
        call    psg_vol
        inc     cx
        cmp     cx, 3
        jb      .vloop
.drums:
        mov     si, [bx+10]
        add     si, bx
        mov     ax, [mus_step]
        mov     di, 5
        mul     di
        add     si, ax
        add     si, 3
        mov     al, [si]
        mov     ah, al
        test    al, 80h
        jz      .dhit
        mov     ax, 15                  ; silent step
        mov     cx, 3
        call    psg_vol
        jmp     .dnext
.dhit:
        mov     al, ah
        and     al, 07h
        call    psg_noise
        mov     al, [si+1]
        mov     cx, 3
        call    psg_vol
.dnext:
        mov     ax, [mus_step]
        inc     ax
        mov     dx, [bx+2]
        cmp     ax, dx
        jb      .wrap
        xor     ax, ax
.wrap:
        mov     [mus_step], ax
.out:
        ret

; ---------------------------------------------------------------- SFX
; Event queue: 8 entries of (delay frames, code). Drop when full.
EVQ:    db 0,0, 0,0, 0,0, 0,0, 0,0, 0,0, 0,0, 0,0

; Sweep entries (words): 0:frames-left 2:from 4:to 6:channel 8:total-frames
;                        10:tick 12:attenuator
SWP1:   dw 0, 0,0, 0, 0,0, 0
SWP2:   dw 0, 0,0, 0, 0,0, 0

; IN: AL = code, CL = delay frames
sfx_event:
        push    si
        push    cx
        mov     si, EVQ
.find:
        cmp     byte [si], 0
        je      .slot
        add     si, 2
        cmp     si, EVQ + 16
        jb      .find
        pop     cx
        pop     si
        ret
.slot:
        mov     [si], cl
        mov     [si+1], al
        pop     cx
        pop     si
        ret

; sweep entry step: SI -> entry (preserves BX, CX except per case)
swp_entry:
        mov     cx, [si]
        or      cx, cx
        jz      .off
        mov     ax, [si+4]              ; to
        sub     ax, [si+2]              ; - from
        mov     dx, [si+10]             ; tick
        mul     dx
        mov     dx, [si+8]              ; total frames
        or      dx, dx
        jz      .nodiv
        div     dx
        jmp     .divdone
.nodiv:
        mov     ax, [si+2]              ; f was zero: fall back to 'from'
.divdone:        add     ax, [si+2]              ; current period
        mov     cx, [si+6]              ; channel
        call    psg_tone
        mov     ax, [si+12]             ; attenuator
        mov     cx, [si+6]
        call    psg_vol
        inc     word [si+10]
        dec     word [si]
        jnz     .out
        mov     ax, 15                  ; expired: silence
        mov     cx, [si+6]
        call    psg_vol
        mov     word [si], 0
.out:
        ret
.off:
        ret

sweep_tick:
        push    si
        mov     si, SWP1
        call    swp_entry
        mov     si, SWP2
        call    swp_entry
        pop     si
        ret

; IN: BX = entry, AX = from, CX = to, DX = frames, AH = attenuator
; Channel must already be stored at [BX+6] by the caller.
sweep_start:
        mov     [bx+2], ax
        mov     ax, cx
        mov     [bx+4], ax
        mov     [bx+8], dx
        mov     word [bx+10], 0
        mov     [bx+12], ah
        mov     ax, dx
        inc     ax
        mov     [bx], ax
        ret

sfx_tick:
        push    ax
        push    cx
        push    si
        call    sweep_tick
        mov     si, EVQ
.evl:
        cmp     si, EVQ + 16
        jae     .evdone
        mov     al, [si]
        or      al, al
        jz      .evnext
        dec     byte [si]
        jnz     .evnext
        mov     al, [si+1]
        mov     byte [si], 0
        call    sfx_code
.evnext:
        add     si, 2
        jmp     .evl
.evdone:
        pop     si
        pop     cx
        pop     ax
        ret

; IN: AL = code
sfx_code:
        cmp     al, 1                   ; jump: rising sweep on voice 2
        jne     .c2
        mov     word [SWP1+6], 2
        mov     bx, SWP1
        mov     ax, P220
        mov     cx, P660
        mov     dx, 4
        mov     ah, 11
        call    sweep_start
        mov     word [duck], 8
        ret
.c2:    cmp     al, 2                   ; coin low: B5 on voice 2
        jne     .c3
        mov     ax, P_B5
        mov     cx, 2
        call    psg_tone
        mov     ax, 11
        mov     cx, 2
        call    psg_vol
        mov     word [duck], 8
        ret
.c3:    cmp     al, 3                   ; coin high: E6
        jne     .c4
        mov     ax, P_E6
        mov     cx, 2
        call    psg_tone
        mov     ax, 11
        mov     cx, 2
        call    psg_vol
        mov     word [duck], 8
        ret
.c4:    cmp     al, 4                   ; stomp: white burst + falling sweep
        jne     .c5
        mov     ax, 05h
        call    psg_noise
        mov     ax, 11
        mov     cx, 3
        call    psg_vol
        mov     word [SWP2+6], 1
        mov     bx, SWP2
        mov     ax, P160
        mov     cx, P60
        mov     dx, 3
        mov     ah, 7
        call    sweep_start
        ret
.c5:    cmp     al, 5                   ; stomp end: noise off
        jne     .c6
        mov     ax, 15
        mov     cx, 3
        call    psg_vol
        ret
.c6:    cmp     al, 6                   ; checkpoint: G5
        jne     .c7
        mov     ax, P_G5
        mov     cx, 2
        call    psg_tone
        mov     ax, 11
        mov     cx, 2
        call    psg_vol
        mov     word [duck], 6
        ret
.c7:    cmp     al, 7                   ; checkpoint: C6
        jne     .c8
        mov     ax, P_C6
        mov     cx, 2
        call    psg_tone
        mov     ax, 11
        mov     cx, 2
        call    psg_vol
        mov     word [duck], 6
        ret
.c8:    cmp     al, 8                   ; heart: E5
        jne     .c9
        mov     ax, P_E5
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c9:    cmp     al, 9                   ; heart: A5
        jne     .c10
        mov     ax, P_A5
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c10:   cmp     al, 10                  ; heart: C6
        jne     .c11
        mov     ax, P_C6
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c11:   cmp     al, 11                  ; death 1: E5, music stops
        jne     .c12
        call    music_stop
        mov     ax, P_E5
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c12:   cmp     al, 12                  ; death 2: C5
        jne     .c13
        mov     ax, P_C5
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c13:   cmp     al, 13                  ; death 3: A4
        jne     .c14
        mov     ax, P_A4
        xor     cx, cx
        call    psg_tone
        mov     ax, 11
        xor     cx, cx
        call    psg_vol
        ret
.c14:   cmp     al, 14                  ; death 4: falling sweeps + white noise
        jne     .c15
        mov     word [SWP1+6], 0
        mov     bx, SWP1
        mov     ax, P400
        mov     cx, P60
        mov     dx, 9
        mov     ah, 10
        call    sweep_start
        mov     word [SWP2+6], 1
        mov     bx, SWP2
        mov     ax, P300
        mov     cx, P45
        mov     dx, 9
        mov     ah, 10
        call    sweep_start
        mov     ax, 02h
        call    psg_noise
        mov     ax, 8
        mov     cx, 3
        call    psg_vol
        ret
.c15:   cmp     al, 15                  ; death end: noise off
        jne     .c16
        mov     ax, 15
        mov     cx, 3
        call    psg_vol
        ret
.c16:   cmp     al, 16                  ; codes 16-22: victory arp on voice 0,
        jb      .ret                    ; voice 1 an octave below (double period)
        cmp     al, 22
        ja      .ret
        sub     al, 16
        xor     ah, ah
        add     ax, ax
        mov     si, ax
        add     si, varp
        mov     ax, [si]
        xor     cx, cx
        call    psg_tone
        sub     al, 16
        xor     ah, ah
        add     ax, ax
        mov     si, ax
        add     si, varp2
        mov     ax, [si]
        mov     cx, 1
        call    psg_tone
.ret:
        ret

varp:   dw P_C5, P_E5, P_G5, P_C6, P_E6, P_G6, P_C7
varp2:  dw P2_C5, P2_E5, P2_G5, P2_C6, P2_E6, P2_G6, P2_C7

