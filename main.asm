; HISTORICA X · a Game Boy Color vertical shooter
; Game logic, display, input and audio are native SM83 assembly.
DEF rP1   EQU $00
DEF rIF   EQU $0F
DEF rNR21 EQU $16
DEF rNR22 EQU $17
DEF rNR23 EQU $18
DEF rNR24 EQU $19
DEF rNR41 EQU $20
DEF rNR42 EQU $21
DEF rNR43 EQU $22
DEF rNR44 EQU $23
DEF rNR50 EQU $24
DEF rNR51 EQU $25
DEF rNR52 EQU $26
DEF rLCDC EQU $40
DEF rSCY  EQU $42
DEF rSCX  EQU $43
DEF rLY   EQU $44
DEF rDMA  EQU $46
DEF rWY   EQU $4A
DEF rWX   EQU $4B
DEF rVBK  EQU $4F
DEF rBCPS EQU $68
DEF rBCPD EQU $69
DEF rOCPS EQU $6A
DEF rOCPD EQU $6B
DEF rIE   EQU $FF

DEF BTN_RIGHT EQU 0
DEF BTN_LEFT  EQU 1
DEF BTN_UP    EQU 2
DEF BTN_DOWN  EQU 3
DEF BTN_A     EQU 4
DEF BTN_B     EQU 5
DEF BTN_START EQU 7

DEF TITLE EQU 0
DEF PLAY  EQU 1
DEF PAUSE EQU 2
DEF LOST  EQU 3
DEF WON   EQU 4
DEF SECTOR_FRAMES EQU 660
DEF MENU_TOP EQU 48
DEF HUD_TOP EQU 128
DEF MENU_ROWS EQU 12
DEF NO_OBJECT EQU $FF
DEF HUD_SCORE EQU $9C00 + 5
DEF HUD_ZONE  EQU $9C00 + 14
DEF HUD_LIVES EQU $9C00 + 19
DEF HUD_METER EQU $9C20 + 6

SECTION "VBlank interrupt", ROM0[$0040]
    reti

SECTION "Cartridge entry", ROM0[$0100]
    nop
    jp Boot
    ds $0150 - @, 0

SECTION "Game engine", ROM0[$0150]
Boot:
    di
    ld sp, $DFFF
    xor a
    ldh [rIE], a
    ldh [rIF], a
.waitForBlank
    ldh a, [rLY]
    cp 144
    jr c, .waitForBlank
    xor a
    ldh [rLCDC], a
    ldh [rVBK], a

    ld hl, wState
    ld bc, wStateEnd - wState
    call ClearBytes
    ld hl, wShadowOAM
    ld bc, 160
    call ClearBytes
    ld hl, $FE00
    ld bc, 160
    call ClearBytes
    ld hl, Tiles
    ld de, $8000
    ld bc, TilesEnd - Tiles
    call CopyBytes
    ld hl, TerrainMap
    ld de, $9800
    ld bc, 1024
    call CopyBytes
    ld hl, $9C00
    ld bc, 1024
    call ClearBytes
    ld a, 1
    ldh [rVBK], a
    ld hl, TerrainAttributes
    ld de, $9800
    ld bc, 1024
    call CopyBytes
    ld hl, $9C00
    ld bc, 1024
    call ClearBytes
    xor a
    ldh [rVBK], a
    ld hl, DMATemplate
    ld de, hDMA
    ld bc, DMATemplateEnd - DMATemplate
    call CopyBytes

    call LoadBackgroundPalettes
    ld a, $80
    ldh [rOCPS], a
    ld hl, ObjectPalettes
    ld b, ObjectPalettesEnd - ObjectPalettes
    ld c, rOCPD
    call CopyToPort

    ld a, $80
    ldh [rNR52], a
    ld a, $77
    ldh [rNR50], a
    ld a, $AA
    ldh [rNR51], a
    ld a, 7
    ldh [rWX], a
    xor a
    ldh [rSCX], a
    ldh [rSCY], a
    ld a, 144
    ldh [rWY], a
    ld a, %11110011          ; LCD, window at $9C00, tiles at $8000, 8x8 sprites
    ldh [rLCDC], a
    ld a, 1
    ldh [rIE], a
    ei
    nop

Frame:
    halt
    nop
    call hDMA
    ld a, [wScroll]
    ldh [rSCY], a
    ld a, [wPaletteDirty]
    and a
    jr z, .paletteReady
    xor a
    ld [wPaletteDirty], a
    call LoadBackgroundPalettes
.paletteReady
    call PresentWindow
    call ReadControls
    call UpdateGame
    call RenderObjects
    jr Frame

; The CPU only fetches from HRAM while OAM DMA owns the main bus.
DMATemplate:
    ld a, HIGH(wShadowOAM)
    ldh [rDMA], a
    ld a, 40
.wait
    dec a
    jr nz, .wait
    ret
DMATemplateEnd:

ClearBytes:
    xor a
.loop
    ld [hli], a
    dec bc
    ld a, b
    or c
    ret z
    xor a
    jr .loop

CopyBytes:
    ld a, [hli]
    ld [de], a
    inc de
    dec bc
    ld a, b
    or c
    jr nz, CopyBytes
    ret

CopyToPort:
    ld a, [hli]
    ldh [c], a
    dec b
    jr nz, CopyToPort
    ret

ReadControls:
    ld a, $20
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and $0F
    ld b, a
    ld a, $10
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and $0F
    swap a
    or b
    ld b, a
    ld a, $30
    ldh [rP1], a
    ld a, [wHeld]
    cpl
    and b
    ld [wPressed], a
    ld a, b
    ld [wHeld], a
    ret

; A is the new scene. The window stays hidden while its rows are replaced.
SetMode:
    ld [wMode], a
    xor a
    ld [wWindowRow], a
    ret

StartRun:
    ld hl, wRun
    ld bc, wRunEnd - wRun
    call ClearBytes
    ld a, NO_OBJECT
    ld [wAir1 + 1], a
    ld [wAir2 + 1], a
    ld [wShot1 + 1], a
    ld [wShot2 + 1], a
    ld [wHostile1 + 1], a
    ld [wHostile2 + 1], a
    ld [wTurret + 1], a
    ld a, 3
    ld [wLives], a
    ld a, 1
    ld [wSector], a
    ld [wPaletteDirty], a
    ld a, 38
    ld [wInvulnerable], a
    call ResetPilot
    call ResetSectorClock
    ld a, PLAY
    jp SetMode

ResetPilot:
    ld a, 72
    ld [wPilotX], a
    ld a, 105
    ld [wPilotY], a
    ret

ResetSectorClock:
    ld a, LOW(SECTOR_FRAMES)
    ld [wSectorClock], a
    ld a, HIGH(SECTOR_FRAMES)
    ld [wSectorClock + 1], a
    ret

UpdateGame:
    ld a, [wMode]
    cp PLAY
    jr z, .flight
    and a
    jr nz, .menuInput
    ld hl, wAttract
    inc [hl]
    bit 0, [hl]
    jr nz, .menuInput
    ld hl, wScroll
    dec [hl]
.menuInput
    ld a, [wPressed]
    bit BTN_START, a
    ret z
    ld a, [wMode]
    cp PAUSE
    jp nz, StartRun
    ld a, PLAY
    jp SetMode
.flight
    ld a, [wPressed]
    bit BTN_START, a
    jr z, .advance
    ld a, PAUSE
    jp SetMode
.advance
    ld hl, wFrame
    inc [hl]
    bit 0, [hl]
    jr nz, .noScroll
    ld hl, wScroll
    dec [hl]
.noScroll
    ld hl, wInvulnerable
    ld a, [hl]
    and a
    jr z, .move
    dec [hl]
.move
    call MovePilot
    call UpdateWeapons
    call UpdateSector
    ld a, [wBossHP]
    and a
    jr z, .patrol
    call UpdateBoss
    jr .bullets
.patrol
    call UpdatePatrol
.bullets
    ld hl, wHostile1
    call MoveHostile
    ld hl, wHostile2
    call MoveHostile
    ld hl, wShot1
    call MoveShot
    ld a, [wMode]
    cp PLAY
    ret nz
    ld hl, wShot2
    call MoveShot
    ld a, [wMode]
    cp PLAY
    ret nz
    jp CheckPilotCollision

MovePilot:
    ld a, [wHeld]
    ld b, a
    ld hl, wPilotX
    bit BTN_LEFT, b
    jr z, .right
    bit BTN_RIGHT, b
    jr nz, .vertical
    ld a, [hl]
    sub 2
    cp 2
    jr nc, .setX
    ld a, 2
    jr .setX
.right
    bit BTN_RIGHT, b
    jr z, .vertical
    ld a, [hl]
    add 2
    cp 143
    jr c, .setX
    ld a, 142
.setX
    ld [hl], a
.vertical
    inc hl
    bit BTN_UP, b
    jr z, .down
    bit BTN_DOWN, b
    ret nz
    ld a, [hl]
    sub 2
    cp 26
    jr nc, .setY
    ld a, 26
    jr .setY
.down
    bit BTN_DOWN, b
    ret z
    ld a, [hl]
    add 2
    cp 112
    jr c, .setY
    ld a, 111
.setY
    ld [hl], a
    ret

UpdateWeapons:
    ld hl, wFireDelay
    ld a, [hl]
    and a
    jr z, .tryFire
    dec [hl]
    jr .bomb
.tryFire
    ld a, [wHeld]
    bit BTN_A, a
    jr z, .bomb
    ld hl, wShot1 + 1
    ld a, [hl]
    inc a
    jr z, .fire
    ld hl, wShot2 + 1
    ld a, [hl]
    inc a
    jr nz, .bomb
.fire
    ld a, [wPilotY]
    sub 4
    ld [hld], a
    ld a, [wPilotX]
    add 4
    ld [hl], a
    ld a, 10
    ld [wFireDelay], a
    call SoundShot
.bomb
    ld hl, wBombTimer
    ld a, [hl]
    and a
    jr z, .tryBomb
    dec [hl]
    ld a, [wFrame]
    rra
    jr c, .impact
    ld hl, wBombY
    inc [hl]
.impact
    ld a, [wBombTimer]
    cp 9
    ret nz
    call SoundBlast
    ld a, [wTurret + 1]
    cp NO_OBJECT
    ret z
    ld c, a
    ld a, [wTurret]
    ld b, a
    ld a, [wBombX]
    ld d, a
    ld a, [wBombY]
    ld e, a
    call NearBlast
    ret nc
    ld a, NO_OBJECT
    ld [wTurret + 1], a
    ld a, $25
    ld b, 0
    jp AddScore
.tryBomb
    ld a, [wPressed]
    bit BTN_B, a
    ret z
    ld [hl], 25
    call ReadReticle
    ld a, d
    ld [wBombX], a
    ld a, e
    ld [wBombY], a
    jp SoundDrop

; Convert the pilot origin to the targeting marker's upper-left corner.
ReadReticle:
    ld a, [wPilotX]
    add 4
    ld d, a
    ld a, [wPilotY]
    sub 22
    ld e, a
    ret

UpdateSector:
    ld a, [wSector]
    cp 4
    ret z
    ld hl, wSectorClock
    ld a, [hl]
    sub 1
    ld [hli], a
    ld b, a
    ld a, [hl]
    sbc 0
    ld [hl], a
    or b
    ret nz
    ld hl, wSector
    inc [hl]
    ld a, 1
    ld [wPaletteDirty], a
    call ResetSectorClock
    ld a, [wSector]
    cp 4
    ret nz
    ld a, NO_OBJECT
    ld [wAir1 + 1], a
    ld [wAir2 + 1], a
    ld [wTurret + 1], a
    ld a, 67
    ld [wBossX], a
    ld a, 1
    ld [wBossY], a
    ld [wBossVX], a
    ld a, 16
    ld [wBossHP], a
    jp SoundBlast

UpdatePatrol:
    ld a, [wFrame]
    and $3F
    jr nz, .move
    ld hl, wAir1
    call SpawnAir
    ld hl, wAir2
    call SpawnAir
.move
    ld hl, wAir1
    call MoveAir
    ld hl, wAir2
    call MoveAir
    call MoveTurret
    ld a, [wFrame]
    and $3F
    cp 31
    jr z, .groundFire
    cp 14
    ret nz
    ld a, [wFrame]
    bit 6, a
    ld hl, wAir1
    jr z, .airFire
    ld hl, wAir2
.airFire
    ld a, [hli]
    ld d, a
    ld a, [hl]
    cp NO_OBJECT
    ret z
    cp 108
    ret nc
    add 4
    ld e, a
    jp LaunchHostile
.groundFire
    ld a, [wSector]
    cp 2
    ret c
    ld a, [wTurret + 1]
    cp NO_OBJECT
    ret z
    cp 109
    ret nc
    ld e, a
    ld a, [wTurret]
    ld d, a
    jp LaunchHostile

SpawnAir:
    push hl
    inc hl
    ld a, [hl]
    cp NO_OBJECT
    jr nz, .occupied
    ld hl, wWave
    inc [hl]
    ld a, [hl]
    and 7
    ld c, a
    ld b, 0
    ld hl, FlightLanes
    add hl, bc
    ld d, [hl]
    pop hl
    ld [hl], d
    inc hl
    xor a
    ld [hli], a
    ld [hl], c
    ret
.occupied
    pop hl
    ret

FlightLanes:
    db 72, 32, 112, 59, 121, 48, 91, 19

MoveAir:
    inc hl
    ld a, [hl]
    cp NO_OBJECT
    ret z
    ld b, a
    ld a, [wSector]
    cp 3
    jr z, .fast
    ld a, [wFrame]
    bit 0, a
    jr nz, .sway
.fast
    inc b
    ld a, b
    cp 124
    jr nc, .remove
    ld [hl], b
.sway
    ld a, [wFrame]
    bit 0, a
    ret nz
    inc hl
    ld a, [hl]
    add a, a
    add a, a
    add b
    dec hl
    dec hl
    bit 4, a
    jr nz, .left
    inc [hl]
    ret
.left
    dec [hl]
    ret
.remove
    ld [hl], NO_OBJECT
    ret

MoveTurret:
    ld hl, wTurret + 1
    ld a, [hl]
    cp NO_OBJECT
    jr z, .spawn
    ld a, [wFrame]
    bit 0, a
    ret nz
    inc [hl]
    ld a, [hl]
    cp 124
    ret c
    ld [hl], NO_OBJECT
    ret
.spawn
    ld a, [wFrame]
    and $7F
    cp 24
    ret nz
    xor a
    ld [hld], a
    push hl
    ld hl, wGroundWave
    inc [hl]
    ld a, [hl]
    and 3
    ld c, a
    ld b, 0
    ld hl, TurretLanes
    add hl, bc
    ld a, [hl]
    pop hl
    ld [hl], a
    ret

TurretLanes:
    db 53, 93, 31, 113

UpdateBoss:
    ld hl, wBossFlash
    ld a, [hl]
    and a
    jr z, .position
    dec [hl]
.position
    ld hl, wBossY
    ld a, [hl]
    cp 27
    jr nc, .sway
    ld a, [wFrame]
    bit 0, a
    ret nz
    inc [hl]
    ret
.sway
    ld hl, wBossX
    ld a, [wBossVX]
    add [hl]
    ld [hl], a
    cp 12
    jr z, .turn
    cp 124
    jr nz, .fire
.turn
    ld hl, wBossVX
    ld a, [hl]
    cpl
    inc a
    ld [hl], a
.fire
    ld a, [wFrame]
    and $1F
    cp 12
    jr z, .rightMuzzle
    cp 25
    ret nz
    ld a, [wBossX]
    add 3
    jr .launch
.rightMuzzle
    ld a, [wBossX]
    add 13
.launch
    ld d, a
    ld a, [wBossY]
    add 14
    ld e, a
    ; Fall through.

LaunchHostile:
    ld hl, wHostile1 + 1
    ld a, [hl]
    inc a
    jr z, .slot
    ld hl, wHostile2 + 1
    ld a, [hl]
    inc a
    ret nz
.slot
    ld [hl], e
    dec hl
    ld [hl], d
    inc hl
    inc hl
    ld a, [wPilotX]
    add 4
    sub d
    add 8
    cp 17
    jr c, .straight
    rla
    sbc a, a
    or 1                     ; signed horizontal velocity: -1 or +1
    ld [hl], a
    ret
.straight
    ld [hl], 0
    ret

MoveHostile:
    inc hl
    ld a, [hl]
    cp NO_OBJECT
    ret z
    inc a
    cp 124
    jr nc, .remove
    ld [hli], a
    ; Step sideways every other frame to preserve the firing angle.
    ld a, [wFrame]
    bit 0, a
    ret nz
    ld b, [hl]
    dec hl
    dec hl
    ld a, [hl]
    add b
    cp 153
    jr nc, .offSide
    ld [hl], a
    ret
.offSide
    inc hl
.remove
    ld [hl], NO_OBJECT
    ret

MoveShot:
    inc hl
    ld a, [hl]
    cp NO_OBJECT
    ret z
    sub 5
    jr c, .spent
    ld [hld], a
    ld e, a
    ld d, [hl]
    push hl
    call ShotHits
    pop hl
    ret nc
    inc hl
.spent
    ld [hl], NO_OBJECT
    ret

ShotHits:
    ld a, [wBossHP]
    and a
    jr z, .fighters
    ld a, [wBossX]
    add 8
    ld b, a
    ld a, [wBossY]
    add 4
    ld c, a
    call NearBlast
    ret nc
    ld hl, wBossHP
    dec [hl]
    jr z, .clear
    ld a, 6
    ld [wBossFlash], a
    call SoundHit
    scf
    ret
.clear
    ld a, $00
    ld b, $01
    call AddScore
    call SoundBlast
    ld a, WON
    call SetMode
    scf
    ret
.fighters
    ld hl, wAir1
    call ShotHitsFighter
    ret c
    ld hl, wAir2
ShotHitsFighter:
    ld a, [hli]
    ld b, a
    ld a, [hl]
    cp NO_OBJECT
    jr z, .miss
    ld c, a
    call NearAir
    ret nc
    ld [hl], NO_OBJECT
    ld a, $10
    ld b, 0
    call AddScore
    call SoundHit
    scf
    ret
.miss
    and a
    ret

CheckPilotCollision:
    ld a, [wInvulnerable]
    and a
    ret nz
    ld a, [wPilotX]
    add 4
    ld d, a
    ld a, [wPilotY]
    ld e, a
    ld hl, wHostile1
    call PilotNearObject
    jr c, .damage
    ld hl, wHostile2
    call PilotNearObject
    jr c, .damage
    ld hl, wAir1
    call PilotNearObject
    jr c, .damage
    ld hl, wAir2
    call PilotNearObject
    jr c, .damage
    ld a, [wBossHP]
    and a
    ret z
    ld a, [wBossX]
    add 8
    ld b, a
    ld a, [wBossY]
    add 4
    ld c, a
    call NearBlast
    ret nc
.damage
    call SoundBlast
    ld a, NO_OBJECT          ; clear incoming fire at the respawn point
    ld [wHostile1 + 1], a
    ld [wHostile2 + 1], a
    ld hl, wLives
    dec [hl]
    jr z, .lost
    ld a, 100
    ld [wInvulnerable], a
    jp ResetPilot
.lost
    ld a, LOST
    jp SetMode

PilotNearObject:
    ld a, [hli]
    ld b, a
    ld a, [hl]
    cp NO_OBJECT
    jr nz, .active
    and a
    ret
.active
    ld c, a
    ; Fall through.

; Carry means the displacement is inside both dimensions. No signed compare
; is needed because translating each interval puts the lower bound at zero.
NearAir:
    ld a, d
    sub b
    add 6
    cp 13
    jr nc, .miss
    ld a, e
    sub c
    add 6
    cp 13
.miss
    ret

NearBlast:
    ld a, d
    sub b
    add 12
    cp 25
    jr nc, .miss
    ld a, e
    sub c
    add 9
    cp 19
.miss
    ret

; The two packed BCD bytes store score / 10. A and B are the packed increment.
AddScore:
    ld hl, wScore
    add [hl]
    daa
    ld [hli], a
    ld a, b
    adc [hl]
    daa
    ld [hl], a
    ret

SoundShot:
    ld a, $80
    ldh [rNR21], a
    ld a, $52
    ldh [rNR22], a
    ld a, $9C
    ldh [rNR23], a
    ld a, $87
    ldh [rNR24], a
    ret

SoundDrop:
    ld a, $40
    ldh [rNR21], a
    ld a, $63
    ldh [rNR22], a
    ld a, $1F
    ldh [rNR23], a
    ld a, $86
    ldh [rNR24], a
    ret

SoundHit:
    ld a, $63
    ld b, $24
    jr PlayNoise

SoundBlast:
    ld a, $A3
    ld b, $45
PlayNoise:
    ldh [rNR42], a
    ld a, b
    ldh [rNR43], a
    ld a, $80
    ldh [rNR44], a
    ret

; All VRAM writes during play go through this VBlank presentation path.
PresentWindow:
    ld a, [wMode]
    cp PLAY
    jp z, DrawHUD
    ld a, [wWindowRow]
    cp MENU_ROWS
    jr z, .show
    ld a, 144
    ldh [rWY], a
    ld a, [wMode]
    ld hl, TitleScreen
    cp PAUSE
    jr nz, .notPaused
    ld hl, PauseScreen
.notPaused
    cp LOST
    jr nz, .notLost
    ld hl, FailureScreen
.notLost
    cp WON
    jr nz, .source
    ld hl, ClearScreen
.source
    ld a, [wWindowRow]
    ld b, a
    ld de, 20
    and a
    jr z, .destination
.row
    add hl, de
    dec b
    jr nz, .row
.destination
    push hl
    ld a, [wWindowRow]
    ld l, a
    ld h, 0
    REPT 5
        add hl, hl
    ENDR
    ld de, $9C00
    add hl, de
    ld d, h
    ld e, l
    pop hl
    call CopyWindowLine
    ld hl, wWindowRow
    inc [hl]
    ret
.show
    ld a, [wMode]
    cp LOST
    jr c, .moveWindow
    ld hl, $9C00 + 7 * 32 + 10
    call WriteScore
.moveWindow
    ld a, MENU_TOP
    ldh [rWY], a
    ret

DrawHUD:
    ld hl, HUDLine
    ld de, $9C00
    call CopyWindowLine
    ld a, [wSector]
    cp 4
    ld hl, BossLine
    jr z, .lowerLine
    ld hl, SectorOneLine
    cp 1
    jr z, .lowerLine
    ld hl, SectorTwoLine
    cp 2
    jr z, .lowerLine
    ld hl, SectorThreeLine
.lowerLine
    ld de, $9C20
    call CopyWindowLine
    ld hl, HUD_SCORE
    call WriteScore
    ld a, [wSector]
    add GLYPH_ZERO
    ld [HUD_ZONE], a
    ld a, [wLives]
    add GLYPH_ZERO
    ld [HUD_LIVES], a
    ld a, [wSector]
    cp 4
    jr nz, .show
    ld a, [wBossHP]
    inc a
    srl a
    jr z, .show
    ld hl, HUD_METER
    ld b, a
    ld a, GLYPH_BLOCK
.meter
    ld [hli], a
    dec b
    jr nz, .meter
.show
    ld a, HUD_TOP
    ldh [rWY], a
    ret

WriteScore:
    ld a, [wScore + 1]
    call WriteDigits
    ld a, [wScore]
    call WriteDigits
    ld [hl], GLYPH_ZERO
    ret

WriteDigits:
    ld b, a
    swap a
    and $0F
    add GLYPH_ZERO
    ld [hli], a
    ld a, b
    and $0F
    add GLYPH_ZERO
    ld [hli], a
    ret

CopyWindowLine:
    REPT 20
        ld a, [hli]
        ld [de], a
        inc de
    ENDR
    ret

LoadBackgroundPalettes:
    ld a, $80
    ldh [rBCPS], a
    ld hl, ForestPalettes
    ld a, [wSector]
    cp 2
    jr c, .send
    ld hl, DeltaPalettes
    jr z, .send
    ld hl, DuskPalettes
    cp 3
    jr z, .send
    ld hl, SiegePalettes
.send
    ld c, rBCPD
    ld b, 32
    jp CopyToPort

RenderObjects:
    ld hl, wShadowOAM
    ld bc, 160
    call ClearBytes
    ld a, [wMode]
    cp PLAY
    ret nz
    ld hl, wShadowOAM
    call DrawPilot
    call DrawTarget
    ld de, wShot1
    ld c, T_SHOT
    ld b, 1
    call DrawSlot
    ld de, wShot2
    ld c, T_SHOT
    ld b, 1
    call DrawSlot
    ld de, wHostile1
    ld c, T_HOSTILE
    ld b, 2
    call DrawSlot
    ld de, wHostile2
    ld c, T_HOSTILE
    ld b, 2
    call DrawSlot
    ld a, [wBossHP]
    and a
    jp nz, DrawBoss
    ld de, wAir1
    call DrawFighter
    ld de, wAir2
    call DrawFighter
    ld de, wTurret
    ld c, T_TURRET
    ld b, 4
    jp DrawSlot

DrawPilot:
    ld a, [wInvulnerable]
    and a
    jr z, .visible
    bit 2, a
    ret nz
.visible
    ld a, [wPilotX]
    ld d, a
    ld a, [wPilotY]
    ld e, a
    ld b, 0
    ld a, [wFrame]
    and 8
    jr z, .cruise
    ld a, T_PILOT_LEFT_THRUST
    call DrawObject
    ld a, d
    add 8
    ld d, a
    ld a, T_PILOT_RIGHT_THRUST
    jp DrawObject
.cruise
    ld a, T_PILOT_LEFT
    call DrawObject
    ld a, d
    add 8
    ld d, a
    ld a, T_PILOT_RIGHT
    jp DrawObject

DrawTarget:
    ld a, [wBombTimer]
    or a
    jr z, .reticle
    ld c, a
    ld a, [wBombX]
    ld d, a
    ld a, [wBombY]
    ld e, a
    ld b, 5
    ld a, c
    cp 10
    jr nc, .dropping
    cp 5
    ld a, T_BLAST_A
    jr nc, .draw
    ld a, T_BLAST_B
    jr .draw
.dropping
    ld a, T_BOMB
    jr .draw
.reticle
    call ReadReticle
    ld b, 1
    ld a, T_RETICLE
.draw
    jp DrawObject

DrawFighter:
    inc de
    inc de
    ld a, [de]
    dec de
    dec de
    ld b, 3
    and 1
    ld c, T_FIGHTER
    jr z, DrawSlot
    ld c, T_INTERCEPTOR

; DE points to an {x, y} slot; C is the tile and B the CGB palette.
DrawSlot:
    ld a, [de]
    push af
    inc de
    ld a, [de]
    ld e, a
    pop af
    ld d, a
    ld a, e
    cp NO_OBJECT
    ret z
    ld a, c
    ; Fall through.

; A = tile, B = palette, D/E = screen X/Y. HL is the output cursor.
DrawObject:
    ld c, a
    ld a, e
    add 16
    ld [hli], a
    ld a, d
    add 8
    ld [hli], a
    ld a, c
    ld [hli], a
    ld a, b
    ld [hli], a
    ret

DrawBoss:
    ld a, [wBossY]
    ld e, a
    ld a, [wBossX]
    ld d, a
    ld b, 6
    ld a, [wBossFlash]
    and a
    jr z, .plates
    ld b, 7
.plates
    ld a, T_BOSS_A
    call DrawObject
    ld a, d
    add 8
    ld d, a
    ld a, T_BOSS_B
    call DrawObject
    ld a, d
    add 8
    ld d, a
    ld a, T_BOSS_C
    call DrawObject
    ld a, e
    add 8
    ld e, a
    ld a, T_BOSS_F
    call DrawObject
    ld a, d
    sub 8
    ld d, a
    ld a, T_BOSS_E
    call DrawObject
    ld a, d
    sub 8
    ld d, a
    ld a, T_BOSS_D
    jp DrawObject

SECTION "Game state", WRAM0[$C000]
wState:
wMode:          ds 1
wHeld:          ds 1
wPressed:       ds 1
wWindowRow:     ds 1
wAttract:       ds 1
wPaletteDirty:  ds 1
wRun:
wFrame:         ds 1
wScroll:        ds 1
wSector:        ds 1
wSectorClock:   ds 2
wLives:         ds 1
wScore:         ds 2
wPilotX:        ds 1
wPilotY:        ds 1
wInvulnerable:  ds 1
wFireDelay:     ds 1
wBombX:         ds 1
wBombY:         ds 1
wBombTimer:     ds 1
wWave:          ds 1
wGroundWave:    ds 1
wAir1:          ds 3      ; x, y, formation index
wAir2:          ds 3
wShot1:         ds 2      ; x, y
wShot2:         ds 2
wHostile1:      ds 3      ; x, y, signed horizontal velocity
wHostile2:      ds 3
wTurret:        ds 2      ; x, y
wBossX:         ds 1
wBossY:         ds 1
wBossVX:        ds 1
wBossHP:        ds 1
wBossFlash:     ds 1
wRunEnd:
wStateEnd:

SECTION "OAM staging page", WRAM0[$C100]
wShadowOAM: ds 160

SECTION "HRAM DMA routine", HRAM
hDMA: ds DMATemplateEnd - DMATemplate

INCLUDE "art.asm"
