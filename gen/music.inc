SONG_OVERWORLD:
  db 4,0    ; frames per 1/8 note @20fps, pad
  dw 80
  dw OVERWORLD_LEAD - SONG_OVERWORLD
  dw OVERWORLD_BASS - SONG_OVERWORLD
  dw OVERWORLD_ARP - SONG_OVERWORLD
  dw OVERWORLD_VOLS - SONG_OVERWORLD
OVERWORLD_LEAD:
  dw 0x0d6  ; C5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x0a0  ; F5
  dw 0x07f  ; A5
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0x0d6  ; C5
  dw 0x0be  ; D5
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x07f  ; A5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x0aa  ; E5
  dw 0x08f  ; G5
  dw 0x0a0  ; F5
  dw 0
  dw 0x0be  ; D5
  dw 0x0e2  ; B4
  dw 0x0d6  ; C5
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x0a0  ; F5
  dw 0x07f  ; A5
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0x0d6  ; C5
  dw 0x0be  ; D5
  dw 0
  dw 0x08f  ; G5
  dw 0x0a0  ; F5
  dw 0x0aa  ; E5
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0x0e2  ; B4
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0x0d6  ; C5
  dw 0x11d  ; G4
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
OVERWORLD_BASS:
  dw 0x357  ; C3
  dw 0
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0x23b  ; G3
  dw 0x281  ; F3
  dw 0
  dw 0x1ac  ; C4
  dw 0x281  ; F3
  dw 0
  dw 0x1ac  ; C4
  dw 0x281  ; F3
  dw 0x1ac  ; C4
  dw 0x23b  ; G3
  dw 0
  dw 0x17d  ; D4
  dw 0x23b  ; G3
  dw 0
  dw 0x17d  ; D4
  dw 0x23b  ; G3
  dw 0x17d  ; D4
  dw 0x2a7  ; E3
  dw 0
  dw 0x1c5  ; B3
  dw 0x2a7  ; E3
  dw 0
  dw 0x1c5  ; B3
  dw 0x2a7  ; E3
  dw 0x1c5  ; B3
  dw 0x357  ; C3
  dw 0
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0x23b  ; G3
  dw 0x281  ; F3
  dw 0
  dw 0x1ac  ; C4
  dw 0x281  ; F3
  dw 0
  dw 0x1ac  ; C4
  dw 0x281  ; F3
  dw 0x1ac  ; C4
  dw 0x23b  ; G3
  dw 0
  dw 0x17d  ; D4
  dw 0x23b  ; G3
  dw 0
  dw 0x17d  ; D4
  dw 0x23b  ; G3
  dw 0x17d  ; D4
  dw 0x357  ; C3
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0
  dw 0x23b  ; G3
  dw 0x357  ; C3
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
OVERWORLD_ARP:
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0x140  ; F4
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x17d  ; D4
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0x1c5  ; B3
  dw 0x17d  ; D4
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0x140  ; F4
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x1c5  ; B3
  dw 0x17d  ; D4
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
OVERWORLD_VOLS:
  ; volumes lead/bass/arp, then noise ctl,vol
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 11,15,15,0x4,8
  db 11,10,8,0x5,11
  db 15,10,8,0x80,15
  db 11,15,15,0x3,12
  db 11,10,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x5,11
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 11,15,15,0x4,8
  db 11,10,8,0x5,11
  db 15,10,8,0x80,15
  db 11,15,15,0x3,12
  db 11,10,15,0x5,11
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 11,15,15,0x4,8
  db 11,10,8,0x5,11
  db 15,10,8,0x80,15
  db 11,15,15,0x3,12
  db 11,10,15,0x5,11
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 11,15,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,10,8,0x4,8
  db 15,10,8,0x80,15
  db 11,10,15,0x3,12
  db 15,10,15,0x4,8
  db 11,10,8,0x5,11
  db 11,15,8,0x80,15
  db 11,10,15,0x3,12
  db 11,10,15,0x5,11
  db 11,15,8,0x4,8
  db 15,15,8,0x80,15
  db 15,15,15,0x3,12
  db 15,15,15,0x80,15
  db 15,15,15,0x4,8
  db 15,15,15,0x80,15
  db 15,15,15,0x5,11
  db 15,15,15,0x80,15
  db 15,15,15,0x4,8
  db 15,15,15,0x80,15
  db 15,15,15,0x3,12
  db 15,15,15,0x4,8
  db 15,15,15,0x5,11
  db 15,15,15,0x4,8
  db 15,15,15,0x3,12
  db 15,15,15,0x5,11
  db 15,15,15,0x4,8
  db 15,15,15,0x80,15

SONG_UNDERGROUND:
  db 5,0    ; frames per 1/8 note @20fps, pad
  dw 64
  dw UNDERGROUND_LEAD - SONG_UNDERGROUND
  dw UNDERGROUND_BASS - SONG_UNDERGROUND
  dw UNDERGROUND_ARP - SONG_UNDERGROUND
  dw UNDERGROUND_VOLS - SONG_UNDERGROUND
UNDERGROUND_LEAD:
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0x0e2  ; B4
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x11d  ; G4
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0x0e2  ; B4
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0x0d6  ; C5
  dw 0x0e2  ; B4
  dw 0
  dw 0
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
UNDERGROUND_BASS:
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x101  ; F2
  dw 0x101  ; F2
  dw 0
  dw 0x101  ; F2
  dw 0x101  ; F2
  dw 0x101  ; F2
  dw 0
  dw 0x101  ; F2
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0
  dw 0x14d  ; E2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0x3f9  ; A2
  dw 0
  dw 0x3f9  ; A2
  dw 0x075  ; G2
  dw 0x075  ; G2
  dw 0
  dw 0x075  ; G2
  dw 0x075  ; G2
  dw 0x075  ; G2
  dw 0
  dw 0x075  ; G2
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0x14d  ; E2
  dw 0
  dw 0x14d  ; E2
UNDERGROUND_ARP:
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0
  dw 0x0fe  ; A4
  dw 0
  dw 0
  dw 0
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0
  dw 0x17d  ; D4
  dw 0
  dw 0
  dw 0
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0
UNDERGROUND_VOLS:
  ; volumes lead/bass/arp, then noise ctl,vol
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x80,15
  db 15,10,15,0x4,8
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 15,15,8,0x4,8
  db 15,10,15,0x80,15
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x80,15
  db 15,10,15,0x4,8
  db 11,10,15,0x3,12
  db 15,10,15,0x4,8
  db 15,15,8,0x80,15
  db 15,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 15,15,8,0x4,8
  db 15,10,15,0x80,15
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x80,15
  db 15,10,15,0x4,8
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 11,10,15,0x80,15
  db 15,15,8,0x4,8
  db 11,10,15,0x80,15
  db 11,10,15,0x3,12
  db 15,10,15,0x80,15
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x80,15
  db 15,10,15,0x4,8
  db 15,10,15,0x3,12
  db 15,10,15,0x4,8
  db 15,15,8,0x80,15
  db 15,10,15,0x4,8
  db 15,10,15,0x5,11
  db 15,10,15,0x80,15
  db 15,15,8,0x4,8
  db 15,10,15,0x80,15

SONG_TITLE:
  db 5,0    ; frames per 1/8 note @20fps, pad
  dw 64
  dw TITLE_LEAD - SONG_TITLE
  dw TITLE_BASS - SONG_TITLE
  dw TITLE_ARP - SONG_TITLE
  dw TITLE_VOLS - SONG_TITLE
TITLE_LEAD:
  dw 0x11d  ; G4
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0
  dw 0
  dw 0x0e2  ; B4
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x07f  ; A5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x071  ; B5
  dw 0
  dw 0x07f  ; A5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0
  dw 0
  dw 0x0be  ; D5
  dw 0
  dw 0x0a0  ; F5
  dw 0
  dw 0x07f  ; A5
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0x08f  ; G5
  dw 0
  dw 0x0aa  ; E5
  dw 0
  dw 0x0d6  ; C5
  dw 0
  dw 0
  dw 0
TITLE_BASS:
  dw 0x357  ; C3
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x357  ; C3
  dw 0
  dw 0x281  ; F3
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0
  dw 0
  dw 0x281  ; F3
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x17d  ; D4
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0x1ac  ; C4
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0
  dw 0x357  ; C3
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x357  ; C3
  dw 0
  dw 0x281  ; F3
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0
  dw 0
  dw 0x281  ; F3
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0x1ac  ; C4
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0
TITLE_ARP:
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x1ac  ; C4
  dw 0x153  ; E4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0x1c5  ; B3
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x17d  ; D4
  dw 0x140  ; F4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x1c5  ; B3
  dw 0x17d  ; D4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x23b  ; G3
  dw 0x1ac  ; C4
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0
  dw 0x153  ; E4
  dw 0x11d  ; G4
  dw 0
  dw 0
TITLE_VOLS:
  ; volumes lead/bass/arp, then noise ctl,vol
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,15,15,0x4,8
  db 15,10,15,0x80,15
  db 11,15,8,0x5,11
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,15,15,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x4,8
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x3,12
  db 15,15,8,0x80,15
  db 15,10,15,0x4,8
  db 15,15,15,0x5,11
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,15,15,0x4,8
  db 15,10,15,0x80,15
  db 11,15,8,0x5,11
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,15,15,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x4,8
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x3,12
  db 15,15,8,0x5,11
  db 15,10,15,0x4,8
  db 15,15,15,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,15,15,0x4,8
  db 15,10,15,0x80,15
  db 11,15,8,0x5,11
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,15,15,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x4,8
  db 11,15,15,0x5,11
  db 15,10,15,0x80,15
  db 11,15,8,0x3,12
  db 15,15,8,0x80,15
  db 15,10,15,0x4,8
  db 15,15,15,0x5,11
  db 11,10,15,0x3,12
  db 15,15,15,0x80,15
  db 11,15,15,0x4,8
  db 15,10,15,0x80,15
  db 11,15,8,0x5,11
  db 15,15,8,0x80,15
  db 11,10,15,0x4,8
  db 15,15,15,0x80,15
  db 11,10,15,0x3,12
  db 15,15,15,0x4,8
  db 11,15,15,0x5,11
  db 15,10,15,0x4,8
  db 11,15,8,0x3,12
  db 15,15,8,0x5,11
  db 15,10,15,0x4,8
  db 15,15,15,0x80,15

P220 dw 0x1fc  ; 220 Hz
P660 dw 0xa9  ; 660 Hz
P160 dw 0x2bb  ; 160 Hz
P60 dw 0x348  ; 60 Hz
P400 dw 0x118  ; 400 Hz
P300 dw 0x175  ; 300 Hz
P45 dw 0x1b6  ; 45 Hz
P_B5 dw 0x71  ; 988 Hz
P_E6 dw 0x55  ; 1319 Hz
P_G5 dw 0x8f  ; 784 Hz
P_C6 dw 0x6b  ; 1047 Hz
P_E5 dw 0xaa  ; 659 Hz
P_A5 dw 0x7f  ; 880 Hz
P_C5 dw 0xd6  ; 523 Hz
P_A4 dw 0xfe  ; 440 Hz
P_G6 dw 0x47  ; 1568 Hz
P_C7 dw 0x35  ; 2093 Hz
P2_C5 dw 0x1ac  ; 262 Hz
P2_E5 dw 0x153  ; 330 Hz
P2_G5 dw 0x11d  ; 392 Hz
P2_C6 dw 0xd6  ; 523 Hz
P2_E6 dw 0xaa  ; 659 Hz
P2_G6 dw 0x8f  ; 784 Hz
P2_C7 dw 0x6b  ; 1047 Hz
