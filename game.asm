; ============================================================
; SUPER MARIO ENGINE - EL2003 COAL Semester Project
; Build : nasm -f bin mario.asm -o MARIO.COM
; Part 1 of 2: Modules 1 to 10
; ============================================================

        org     100h

; ============================================================
; MODULE 1: Program skeleton, constants, macros and entry/exit
; Description:
;   Defines display/map sizes, VGA colour indices, sprite flags,
;   tile codes, keyboard scan codes, game limits, 8.8 fixed-point
;   physics constants, helper macros, and game state IDs.
;   Also contains the main entry point (`start`) and clean
;   teardown (`Shutdown`) that restores timer, keyboard, and
;   video mode in reverse startup order.
; ============================================================

SCREEN_W            equ 320
SCREEN_H            equ 200
VIDEO_SEG           equ 0A000h
FRAME_WORDS         equ SCREEN_W * SCREEN_H / 2
FRAME_PARAGRAPHS    equ SCREEN_W * SCREEN_H / 16
PROGRAM_PARAGRAPHS  equ 1000h
TILE_SIZE           equ 16
VISIBLE_COLS        equ 20
VISIBLE_ROWS        equ 12
HUD_HEIGHT          equ 16
MAP_COLS            equ 60
MAP_ROWS            equ 12
LEVEL_W_PIXELS      equ MAP_COLS * TILE_SIZE
CAMERA_MAX          equ LEVEL_W_PIXELS - SCREEN_W
CAMERA_FOLLOW_X     equ 160
PIT_Y               equ 192

COLOR_HUD           equ 0
COLOR_SKY           equ 9
COLOR_GROUND        equ 6
COLOR_GRASS         equ 2
COLOR_BRICK         equ 4
COLOR_PIPE          equ 10
COLOR_HERO          equ 12
COLOR_ENEMY         equ 5
COLOR_COIN          equ 14
COLOR_TEXT          equ 15
COLOR_EMPTY         equ 8
COLOR_STAIR         equ 7

PIT_DIVISOR         equ 39773
TICKS_PER_SECOND    equ 30
BRAKE_ACCEL         equ 0040h
HERO_START_X        equ 32
HERO_START_Y        equ 160
POSE_STAND          equ 0
POSE_RUN            equ 1
POSE_JUMP           equ 2
HITBOX_LEFT         equ 2
HITBOX_RIGHT        equ 13
SCAN_SOLID          equ 1
SCAN_FLAG           equ 2

EN_TYPE             equ 0
EN_STATE            equ 1
EN_X                equ 2
EN_XF               equ 4
EN_DIR              equ 5
EN_Y                equ 6
EN_YF               equ 8
EN_VY               equ 9
EN_TIMER            equ 11
ENEMY_NONE          equ 0
ENEMY_GOOMBA        equ 1
ENEMY_KOOPA         equ 2
ES_WAIT             equ 0
ES_WALK             equ 1
ES_FLAT             equ 2
ES_SHELL            equ 3
ES_SLIDE            equ 4
ES_DEAD             equ 5
ENEMY_START_COUNT   equ 6
ENEMY_START_Y       equ 160
STOMP_BOUNCE_HELD   equ 0FB80h

MU_ACTIVE           equ 0
MU_X                equ 1
MU_XF               equ 3
MU_DIR              equ 4
MU_Y                equ 5
MU_YF               equ 7
MU_VY               equ 8
MUSHROOM_SIZE       equ 10
MAX_MUSHROOMS       equ 4

PO_TIMER            equ 0
PO_X                equ 1
PO_Y                equ 3
POP_SIZE            equ 5
MAX_POPS            equ 4
POP_FRAMES          equ 20

KEY_C               equ 2Eh
KEY_T               equ 14h
KEY_M               equ 32h
DEATH_FRAMES        equ 45
LIFE_LOST_FRAMES    equ 60
WIN_WALK_FRAMES     equ 30
FLAG_SNAP_X         equ 890
FLAG_BASE_Y         equ 144
DEATH_HOP           equ 0FB00h
FONT_CHARS          equ 59
TRANSPARENT         equ 0

SPRITE_MIRROR       equ 1
SPRITE_HALF         equ 2

TILE_SKY            equ 0
TILE_GROUND         equ 1
TILE_BRICK          equ 2
TILE_Q_COIN         equ 3
TILE_Q_MUSHROOM     equ 4
TILE_EMPTY          equ 5
TILE_PIPE_TL        equ 6
TILE_PIPE_TR        equ 7
TILE_PIPE_BL        equ 8
TILE_PIPE_BR        equ 9
TILE_STAIR          equ 10
TILE_COIN           equ 11
TILE_FLAG           equ 12

KEY_ESC             equ 01h
KEY_ENTER           equ 1Ch
KEY_P               equ 19h
KEY_LSHIFT          equ 2Ah
KEY_SPACE           equ 39h
KEY_LEFT            equ 4Bh
KEY_RIGHT           equ 4Dh
KEY_UP              equ 48h
KEY_DOWN            equ 50h

START_LIVES         equ 3
MAX_LIVES           equ 99
LEVEL_TIME          equ 300
MAX_ENEMIES         equ 8
ENEMY_SIZE          equ 12
MAX_COINS           equ 100
MAX_SCORE_HI        equ 000Fh
MAX_SCORE_LO        equ 423Fh
INVULN_FRAMES       equ 60
FLAT_FRAMES         equ 30
KICK_GRACE          equ 8

WALK_ACCEL          equ 0020h
FRICTION            equ 0010h
MAX_WALK_SPEED      equ 0180h
MAX_RUN_SPEED       equ 0280h
GRAVITY             equ 0040h
JUMP_START          equ 0FA80h
JUMP_CUTOFF         equ 0FE00h
MAX_FALL_SPEED      equ 0400h
STOMP_BOUNCE        equ 0FD00h
GOOMBA_SPEED        equ 0080h
KOOPA_SPEED         equ 00C0h
SHELL_SPEED         equ 0300h
MUSHROOM_SPEED      equ 0100h

%macro DRAW_TEXT 5
        mov     ax, %1
        push    ax
        mov     ax, %2
        push    ax
        mov     ax, %3
        push    ax
        mov     ax, %4
        push    ax
        mov     ax, %5
        push    ax
        call    DrawText
%endmacro

%macro SET_STATE 1
        mov     ax, %1
        push    ax
        call    EnterState
%endmacro

%macro FILL_RECT 5
        mov     ax, %1
        push    ax
        mov     ax, %2
        push    ax
        mov     ax, %3
        push    ax
        mov     ax, %4
        push    ax
        mov     ax, %5
        push    ax
        call    FillRect
%endmacro

%macro DRAW_VALUE 7
        mov     ax, %1
        push    ax
        mov     ax, %2
        push    ax
        mov     ax, %3
        push    ax
        mov     ax, %4
        push    ax
        mov     ax, %5
        push    ax
        mov     ax, %6
        push    ax
        mov     ax, %7
        push    ax
        call    DrawValue
%endmacro

%macro DRAW_SPRITE 4
        mov     ax, %1
        push    ax
        mov     ax, %2
        push    ax
        mov     ax, %3
        push    ax
        mov     ax, %4
        push    ax
        call    DrawSprite
%endmacro

STATE_TITLE         equ 0
STATE_PLAYING       equ 1
STATE_PAUSED        equ 2
STATE_DYING         equ 3
STATE_LIFE_LOST     equ 4
STATE_WIN           equ 5
STATE_COMPLETE      equ 6
STATE_GAME_OVER     equ 7
STATE_EXIT          equ 8

start:
        call    AllocFrameBuffer
        jc      .no_memory

        call    InstallKeyboard
        call    InstallTimer
        call    SetVideoMode13
        call    RunGame

        call    Shutdown
        mov     ax, 4C00h
        int     21h

.no_memory:
        mov     dx, msg_no_memory
        mov     ah, 09h
        int     21h
        mov     ax, 4C01h
        int     21h

Shutdown:
        push    ax
        call    RestoreTimer
        call    RestoreKeyboard
        call    RestoreTextMode
        mov     ax, 0C00h
        int     21h
        pop     ax
        ret

; ============================================================
; MODULE 2: Off-screen frame buffer and block transfers
; Description:
;   Shrinks the .COM memory block via DOS INT 21h AH=4Ah,
;   allocates a 64,000-byte off-screen frame buffer via AH=48h,
;   clears it with `REP STOSW`, and copies finished frames to
;   VGA memory (`0A000h`) with `REP MOVSW`.
; ============================================================

AllocFrameBuffer:
        push    ax
        push    bx
        push    es

        push    cs
        pop     es
        mov     bx, PROGRAM_PARAGRAPHS
        mov     ah, 4Ah
        int     21h
        jc      .done

        mov     bx, FRAME_PARAGRAPHS
        mov     ah, 48h
        int     21h
        jc      .done

        mov     [draw_seg], ax
        clc
.done:
        pop     es
        pop     bx
        pop     ax
        ret

ClearFrameBuffer:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    di
        push    es

        mov     es, [draw_seg]
        mov     al, [bp+4]
        mov     ah, al
        xor     di, di
        mov     cx, FRAME_WORDS
        cld
        rep stosw

        pop     es
        pop     di
        pop     cx
        pop     ax
        pop     bp
        ret     2

CopyFrameToScreen:
        push    ax
        push    cx
        push    si
        push    di
        push    ds
        push    es

        mov     ax, [draw_seg]
        mov     ds, ax
        mov     ax, VIDEO_SEG
        mov     es, ax
        xor     si, si
        xor     di, di
        mov     cx, FRAME_WORDS
        cld
        rep movsw

        pop     es
        pop     ds
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret

; ============================================================
; MODULE 3: Tile map lookup, rendering, backdrop and reset
; Description:
;   Converts world pixel coordinates into 60x12 map indices
;   (`GetTile`), renders individual tiles (`DrawTile`), draws
;   scrolling background scenery (clouds, bushes, castle) in
;   `DrawBackdrop`, renders visible map columns in `DrawMap`,
;   and restores `level_map` from `level_map_orig` in `ResetMap`.
; ============================================================

GetTile:
        push    bp
        mov     bp, sp
        push    bx
        push    cx
        push    si

        mov     ax, [bp+6]
        mov     bx, [bp+4]
        cmp     ax, LEVEL_W_PIXELS
        jae     .outside
        cmp     bx, MAP_ROWS * TILE_SIZE
        jae     .outside

        shr     ax, 4
        shr     bx, 4
        mov     cx, bx
        shl     bx, 6
        shl     cx, 2
        sub     bx, cx
        add     bx, ax
        mov     si, level_map
        mov     al, [bx+si]
        xor     ah, ah
        jmp     .done
.outside:
        mov     ax, TILE_SKY
.done:
        pop     si
        pop     cx
        pop     bx
        pop     bp
        ret     4

DrawTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     bx, [bp+4]
        cmp     bx, TILE_SKY
        je      .done

        cmp     bx, TILE_FLAG
        jne     .lookup
        cmp     word [bp+6], 32
        jne     .shaft
        mov     si, spr_tile_flag_top
        jmp     .draw
.shaft:
        mov     si, spr_tile_flag
        jmp     .draw

.lookup:
        shl     bx, 1
        mov     si, [tile_sprites + bx]
        test    si, si
        jz      .done

.draw:
        push    word [bp+8]
        push    word [bp+6]
        push    si
        xor     ax, ax
        push    ax
        call    DrawSprite

.done:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

DrawBackdrop:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     si, backdrop_clouds
        mov     cx, 5
.cloud_loop:
        push    cx
        lodsw
        mov     bx, ax
        sub     bx, [camera_x]
        lodsw

        cmp     bx, -48
        jle     .skip_cloud
        cmp     bx, SCREEN_W
        jge     .skip_cloud

        push    bx
        push    ax
        push    spr_cloud_left
        xor     dx, dx
        push    dx
        call    DrawSprite

        add     bx, 16
        push    bx
        push    ax
        push    spr_cloud_mid
        xor     dx, dx
        push    dx
        call    DrawSprite

        add     bx, 16
        push    bx
        push    ax
        push    spr_cloud_right
        xor     dx, dx
        push    dx
        call    DrawSprite

.skip_cloud:
        pop     cx
        loop    .cloud_loop

        mov     si, backdrop_bushes
        mov     cx, 4
.bush_loop:
        push    cx
        lodsw
        mov     bx, ax
        sub     bx, [camera_x]
        cmp     bx, -48
        jle     .skip_bush
        cmp     bx, SCREEN_W
        jge     .skip_bush

        mov     ax, 144

        push    bx
        push    ax
        push    spr_bush_left
        xor     dx, dx
        push    dx
        call    DrawSprite

        add     bx, 16
        push    bx
        push    ax
        push    spr_bush_mid
        xor     dx, dx
        push    dx
        call    DrawSprite

        add     bx, 16
        push    bx
        push    ax
        push    spr_bush_right
        xor     dx, dx
        push    dx
        call    DrawSprite

.skip_bush:
        pop     cx
        loop    .bush_loop

        mov     ax, 912
        sub     ax, [camera_x]
        mov     bx, ax
        cmp     bx, -48
        jle     .done_castle
        cmp     bx, SCREEN_W
        jge     .done_castle

        mov     si, castle_tiles
        mov     cx, 112
.castle_row:
        push    cx
        xor     di, di
.castle_col:
        mov     ax, bx
        add     ax, di
        push    ax
        push    cx
        lodsw
        push    ax
        xor     ax, ax
        push    ax
        call    DrawSprite

        add     di, 16
        cmp     di, 48
        jb      .castle_col

        pop     cx
        add     cx, 16
        cmp     cx, 160
        jb      .castle_row

.done_castle:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

DrawMap:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     ax, [camera_x]
        mov     bx, ax
        and     bx, 15
        shr     ax, 4
        xor     dx, dx
.row:
        mov     si, dx
        shl     si, 6
        mov     di, dx
        shl     di, 2
        sub     si, di
        add     si, ax
        xor     cx, cx
.col:
        mov     di, ax
        add     di, cx
        cmp     di, MAP_COLS
        jae     .next_row

        mov     di, cx
        shl     di, 4
        sub     di, bx
        push    di
        mov     di, dx
        shl     di, 4
        push    di
        mov     di, cx
        add     di, si
        push    ax
        mov     al, [level_map + di]
        xor     ah, ah
        mov     di, ax
        pop     ax
        push    di
        call    DrawTile

        inc     cx
        cmp     cx, VISIBLE_COLS + 1
        jb      .col
.next_row:
        inc     dx
        cmp     dx, MAP_ROWS
        jb      .row

        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

ResetMap:
        push    cx
        push    si
        push    di
        push    es

        push    ds
        pop     es
        mov     si, level_map_orig
        mov     di, level_map
        mov     cx, MAP_COLS * MAP_ROWS
        cld
        rep movsb

        pop     es
        pop     di
        pop     si
        pop     cx
        ret

; ============================================================
; MODULE 4: VGA video mode and low-level drawing primitives
; Description:
;   Switches between VGA Mode 13h (320x200x256) and 80x25 text
;   mode, and provides clipped pixel (`PutPixel`), filled
;   rectangle (`FillRect`), and sprite blitter (`DrawSprite`)
;   routines supporting transparency, horizontal mirroring, and
;   checkerboard half-pixel rendering.
; ============================================================

SetVideoMode13:
        push    ax
        mov     ax, 0013h
        int     10h
        pop     ax
        ret

RestoreTextMode:
        push    ax
        mov     ax, 0003h
        int     10h
        pop     ax
        ret

PutPixel:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    di
        push    es

        mov     ax, [bp+8]
        cmp     ax, SCREEN_W
        jae     .done
        mov     bx, [bp+6]
        cmp     bx, SCREEN_H
        jae     .done

        mov     di, bx
        shl     di, 8
        shl     bx, 6
        add     di, bx
        add     di, ax

        mov     es, [draw_seg]
        mov     al, [bp+4]
        mov     [es:di], al
.done:
        pop     es
        pop     di
        pop     bx
        pop     ax
        pop     bp
        ret     6

FillRect:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es

        mov     ax, [bp+12]
        mov     cx, [bp+8]
        cmp     ax, 0
        jge     .x_inside
        add     cx, ax
        jle     .done
        xor     ax, ax
.x_inside:
        cmp     ax, SCREEN_W
        jae     .done
        mov     bx, [bp+10]
        mov     si, [bp+6]
        cmp     bx, 0
        jge     .y_inside
        add     si, bx
        jle     .done
        xor     bx, bx
.y_inside:
        cmp     bx, SCREEN_H
        jae     .done

        mov     dx, SCREEN_W
        sub     dx, ax
        cmp     cx, dx
        jbe     .width_ok
        mov     cx, dx
.width_ok:
        mov     dx, si
        mov     si, SCREEN_H
        sub     si, bx
        cmp     dx, si
        jbe     .height_ok
        mov     dx, si
.height_ok:
        cmp     dx, 0
        je      .done

        mov     di, bx
        shl     di, 8
        shl     bx, 6
        add     di, bx
        add     di, ax

        mov     es, [draw_seg]
        mov     al, [bp+4]
        cld
.row:
        push    cx
        push    di
        rep stosb
        pop     di
        pop     cx
        add     di, SCREEN_W
        dec     dx
        jnz     .row
.done:
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

DrawSprite:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es

        mov     es, [draw_seg]
        xor     dx, dx
.row:
        mov     bx, [bp+6]
        mov     al, [bx+1]
        xor     ah, ah
        cmp     dx, ax
        jae     .done

        mov     ax, [bp+8]
        add     ax, dx
        cmp     ax, SCREEN_H
        jae     .next_row
        mov     di, ax
        shl     di, 8
        shl     ax, 6
        add     di, ax

        mov     al, [bx]
        mul     dl
        add     ax, bx
        add     ax, 2
        mov     si, ax

        xor     cx, cx
.col:
        mov     bx, [bp+6]
        mov     al, [bx]
        xor     ah, ah
        cmp     cx, ax
        jae     .next_row

        mov     bx, [bp+10]
        add     bx, cx
        cmp     bx, SCREEN_W
        jae     .next_col

        test    byte [bp+4], SPRITE_MIRROR
        jz      .straight
        dec     ax
        sub     ax, cx
        jmp     .fetch
.straight:
        mov     ax, cx
.fetch:
        push    bx
        mov     bx, ax
        mov     al, [bx+si]
        pop     bx
        cmp     al, TRANSPARENT
        je      .next_col

        test    byte [bp+4], SPRITE_HALF
        jz      .write
        push    ax
        mov     ax, [bp+8]
        add     ax, dx
        add     ax, bx
        test    al, 1
        pop     ax
        jnz     .next_col
.write:
        mov     [es:bx+di], al
.next_col:
        inc     cx
        jmp     .col
.next_row:
        inc     dx
        jmp     .row
.done:
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     8

; ============================================================
; MODULE 5: Custom INT 09h keyboard interrupt driver
; Description:
;   Hooks INT 09h (`KeyboardISR`) to read raw scan codes from
;   port `60h`, ignore `E0h`/`E1h` prefixes, track held keys in
;   `key_state[0..127]`, and provides safe install/restore
;   routines (`InstallKeyboard`, `RestoreKeyboard`).
; ============================================================

KeyboardISR:
        push    ax
        push    bx
        push    ds

        mov     ax, cs
        mov     ds, ax
        in      al, 60h
        cmp     al, 0E0h
        je      .eoi
        cmp     al, 0E1h
        je      .eoi

        mov     bl, al
        and     bl, 7Fh
        xor     bh, bh
        test    al, 80h
        jnz     .released
        mov     byte [key_state + bx], 1
        jmp     .eoi
.released:
        mov     byte [key_state + bx], 0
.eoi:
        mov     al, 20h
        out     20h, al

        pop     ds
        pop     bx
        pop     ax
        iret

InstallKeyboard:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es

        push    ds
        pop     es
        mov     di, key_state
        mov     cx, 128
        xor     al, al
        cld
        rep stosb

        mov     ax, 3509h
        int     21h
        mov     [old_kbd_off], bx
        mov     [old_kbd_seg], es

        mov     dx, KeyboardISR
        mov     ax, 2509h
        int     21h
        mov     byte [kbd_installed], 1

        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

RestoreKeyboard:
        cmp     byte [kbd_installed], 0
        je      .done
        push    ax
        push    dx
        push    ds

        mov     dx, [old_kbd_off]
        mov     ax, [old_kbd_seg]
        mov     ds, ax
        mov     ax, 2509h
        int     21h

        pop     ds
        pop     dx
        pop     ax
        mov     byte [kbd_installed], 0
.done:
        ret

; ============================================================
; MODULE 6: PIT timer interrupt (30 Hz) and level clock
; Description:
;   Reprograms PIT channel 0 to `PIT_DIVISOR` (30 Hz) and hooks
;   INT 08h (`TimerISR`) while chaining the original 18.2 Hz
;   BIOS timer handler via `bios_acc`. Includes `WaitTick` for
;   frame pacing plus `ResetClock` and `UpdateClock` for the
;   countdown timer.
; ============================================================

TimerISR:
        push    ax
        push    ds
        mov     ax, cs
        mov     ds, ax

        inc     word [tick_count]
        add     word [bios_acc], PIT_DIVISOR
        jc      .chain

        mov     al, 20h
        out     20h, al
        pop     ds
        pop     ax
        iret
.chain:
        pop     ds
        pop     ax
        jmp     far [cs:old_timer_off]

InstallTimer:
        push    ax
        push    bx
        push    dx
        push    es

        mov     ax, 3508h
        int     21h
        mov     [old_timer_off], bx
        mov     [old_timer_seg], es

        mov     word [tick_count], 0
        mov     word [last_tick], 0
        mov     word [bios_acc], 0
        mov     dx, TimerISR
        mov     ax, 2508h
        int     21h

        cli
        mov     al, 36h
        out     43h, al
        mov     ax, PIT_DIVISOR
        out     40h, al
        mov     al, ah
        out     40h, al
        sti
        mov     byte [timer_installed], 1

        pop     es
        pop     dx
        pop     bx
        pop     ax
        ret

RestoreTimer:
        cmp     byte [timer_installed], 0
        je      .done
        push    ax
        push    dx
        push    ds

        cli
        mov     al, 36h
        out     43h, al
        xor     al, al
        out     40h, al
        out     40h, al

        mov     dx, [old_timer_off]
        mov     ax, [old_timer_seg]
        mov     ds, ax
        mov     ax, 2508h
        int     21h
        sti

        pop     ds
        pop     dx
        pop     ax
        mov     byte [timer_installed], 0
.done:
        ret

WaitTick:
        push    ax
        mov     ax, [last_tick]
.wait:
        cmp     ax, [tick_count]
        je      .wait
        mov     ax, [tick_count]
        mov     [last_tick], ax
        pop     ax
        ret

ResetClock:
        push    ax
        mov     word [time_left], LEVEL_TIME
        mov     word [clock_acc], 0
        mov     ax, [tick_count]
        mov     [clock_last_tick], ax
        pop     ax
        ret

UpdateClock:
        push    ax
        push    bx

        mov     bx, [tick_count]
        mov     ax, bx
        sub     ax, [clock_last_tick]
        mov     [clock_last_tick], bx
        cmp     byte [clock_frozen], 0
        jne     .done

        add     [clock_acc], ax
.seconds:
        cmp     word [clock_acc], TICKS_PER_SECOND
        jb      .done
        sub     word [clock_acc], TICKS_PER_SECOND
        cmp     word [time_left], 0
        je      .seconds
        dec     word [time_left]
        jmp     .seconds
.done:
        pop     bx
        pop     ax
        ret

; ============================================================
; MODULE 7: Hero state initialization, physics and rendering
; Description:
;   Resets Mario's 16.8 fixed-point coordinates, velocity, form,
;   health, and flags (`InitHero`); updates horizontal walk/run/
;   brake physics, gravity, variable-height jump, wall/floor/
;   ceiling tile collisions, pit check, flag contact, and pose
;   (`UpdateHero`); and draws Mario (`DrawHero`) with invulnerability
;   blinking and foot-anchored Small/Super height (`HeroHeight`).
; ============================================================

InitHero:
        push    ax
        mov     word [hero_x], HERO_START_X
        mov     byte [hero_x_frac], 0
        mov     word [hero_y], HERO_START_Y
        mov     byte [hero_y_frac], 0
        mov     word [hero_vx], 0
        mov     word [hero_vy], 0
        mov     byte [hero_facing], 1
        mov     byte [on_ground], 1
        mov     byte [form], 0
        mov     byte [hp], 1
        mov     word [invuln_timer], 0
        mov     byte [stomp_chain], 0
        mov     byte [hero_pose], POSE_STAND
        mov     word [hero_prev_y], HERO_START_Y
        mov     word [camera_x], 0
        mov     byte [head_hit], 0
        mov     byte [hero_flag_hit], 0
        mov     byte [hero_pit], 0
        mov     byte [hero_dead], 0
        mov     al, [key_state + KEY_SPACE]
        mov     [jump_prev], al
        pop     ax
        ret

UpdateHero:
        push    ax
        push    bx
        push    dx

        mov     ax, [hero_y]
        mov     [hero_prev_y], ax
        mov     byte [head_hit], 0
        mov     byte [hero_flag_hit], 0

        xor     dx, dx
        cmp     byte [key_state + KEY_RIGHT], 0
        je      .no_right
        inc     dx
.no_right:
        cmp     byte [key_state + KEY_LEFT], 0
        je      .no_left
        dec     dx
.no_left:
        cmp     dx, 0
        jne     .steer

        mov     ax, [hero_vx]
        cmp     ax, 0
        jg      .friction_right
        jl      .friction_left
        jmp     .store_vx
.friction_right:
        sub     ax, FRICTION
        jge     .store_vx
        xor     ax, ax
        jmp     .store_vx
.friction_left:
        add     ax, FRICTION
        jle     .store_vx
        xor     ax, ax
        jmp     .store_vx

.steer:
        mov     byte [hero_facing], 1
        cmp     dx, 0
        jg      .facing_set
        mov     byte [hero_facing], 0
.facing_set:
        mov     bx, MAX_WALK_SPEED
        cmp     byte [key_state + KEY_LSHIFT], 0
        je      .limit_set
        mov     bx, MAX_RUN_SPEED
.limit_set:
        mov     ax, [hero_vx]
        cmp     dx, 0
        jg      .accelerate
        neg     ax
.accelerate:
        cmp     ax, 0
        jl      .brake
        cmp     ax, bx
        jg      .over_limit
        add     ax, WALK_ACCEL
        cmp     ax, bx
        jle     .accel_done
        mov     ax, bx
        jmp     .accel_done
.over_limit:
        sub     ax, FRICTION
        cmp     ax, bx
        jge     .accel_done
        mov     ax, bx
        jmp     .accel_done
.brake:
        add     ax, BRAKE_ACCEL
.accel_done:
        cmp     dx, 0
        jg      .store_vx
        neg     ax
.store_vx:
        mov     [hero_vx], ax

        mov     ax, [hero_vy]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL_SPEED
        jle     .gravity_ok
        mov     ax, MAX_FALL_SPEED
.gravity_ok:
        mov     [hero_vy], ax

        cmp     byte [key_state + KEY_SPACE], 0
        je      .space_up
        cmp     byte [jump_prev], 0
        jne     .jump_done
        cmp     byte [on_ground], 0
        je      .jump_done
        mov     word [hero_vy], JUMP_START
        mov     byte [on_ground], 0
        jmp     .jump_done
.space_up:
        cmp     word [hero_vy], JUMP_CUTOFF
        jge     .jump_done
        mov     word [hero_vy], JUMP_CUTOFF
.jump_done:
        mov     al, [key_state + KEY_SPACE]
        mov     [jump_prev], al

        mov     ax, [hero_vx]
        mov     bl, al
        mov     al, ah
        cbw
        add     [hero_x_frac], bl
        adc     [hero_x], ax
        cmp     word [hero_x], 0
        jge     .left_ok
        mov     word [hero_x], 0
        mov     byte [hero_x_frac], 0
        mov     word [hero_vx], 0
.left_ok:
        cmp     word [hero_x], LEVEL_W_PIXELS - TILE_SIZE
        jle     .right_ok
        mov     word [hero_x], LEVEL_W_PIXELS - TILE_SIZE
        mov     byte [hero_x_frac], 0
        mov     word [hero_vx], 0
.right_ok:
        mov     ax, [hero_vx]
        cmp     ax, 0
        je      .walls_done
        jl      .wall_left
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        push    ax
        call    ScanColumn
        test    al, SCAN_SOLID
        jz      .walls_done
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        and     ax, 0FFF0h
        sub     ax, HITBOX_RIGHT + 1
        jmp     .wall_stop
.wall_left:
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        call    ScanColumn
        test    al, SCAN_SOLID
        jz      .walls_done
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        and     ax, 0FFF0h
        add     ax, TILE_SIZE - HITBOX_LEFT
.wall_stop:
        mov     [hero_x], ax
        mov     byte [hero_x_frac], 0
        mov     word [hero_vx], 0
.walls_done:

        mov     ax, [hero_vy]
        mov     bl, al
        mov     al, ah
        cbw
        add     [hero_y_frac], bl
        adc     [hero_y], ax
        mov     byte [on_ground], 0
        cmp     word [hero_vy], 0
        jg      .falling
        jl      .rising
        jmp     .vertical_done
.falling:
        mov     bx, [hero_y]
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        push    bx
        call    SolidAt
        test    ax, ax
        jnz     .land
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        push    ax
        push    bx
        call    SolidAt
        test    ax, ax
        jnz     .land
        jmp     .vertical_done
.land:
        mov     ax, [hero_y]
        and     ax, 0FFF0h
        mov     [hero_y], ax
        mov     byte [hero_y_frac], 0
        mov     word [hero_vy], 0
        mov     byte [on_ground], 1
        mov     byte [stomp_chain], 0
        jmp     .vertical_done
.rising:
        call    HeroHeight
        mov     bx, [hero_y]
        sub     bx, ax
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        push    bx
        call    SolidAt
        test    ax, ax
        jnz     .bump
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        push    ax
        push    bx
        call    SolidAt
        test    ax, ax
        jz      .vertical_done
.bump:
        mov     ax, [hero_x]
        add     ax, 8
        push    ax
        push    bx
        call    SolidAt
        test    ax, ax
        jz      .bump_stop
        mov     byte [head_hit], 1
        mov     ax, [hero_x]
        add     ax, 8
        shr     ax, 4
        mov     [head_hit_col], al
        mov     ax, bx
        shr     ax, 4
        mov     [head_hit_row], al
.bump_stop:
        mov     ax, bx
        and     ax, 0FFF0h
        add     ax, TILE_SIZE
        mov     bx, ax
        call    HeroHeight
        add     ax, bx
        mov     [hero_y], ax
        mov     byte [hero_y_frac], 0
        mov     word [hero_vy], 0
.vertical_done:

        call    HeroHeight
        mov     bx, [hero_y]
        sub     bx, ax
        cmp     bx, PIT_Y
        jl      .no_pit
        mov     byte [hero_pit], 1
.no_pit:

        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        call    ScanColumn
        mov     dx, ax
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        push    ax
        call    ScanColumn
        or      ax, dx
        test    al, SCAN_FLAG
        jz      .no_flag
        mov     byte [hero_flag_hit], 1
        mov     ax, [hero_y]
        dec     ax
        shr     ax, 4
        mov     [hero_flag_row], al
.no_flag:

.pose:
        mov     al, POSE_JUMP
        cmp     byte [on_ground], 0
        je      .pose_set
        mov     al, POSE_RUN
        cmp     word [hero_vx], 0
        jne     .pose_set
        mov     al, POSE_STAND
.pose_set:
        mov     [hero_pose], al

        pop     dx
        pop     bx
        pop     ax
        ret

DrawHero:
        push    ax
        push    bx
        push    cx

        cmp     word [invuln_timer], 0
        je      .visible
        test    byte [invuln_timer], 1
        jnz     .done
.visible:
        mov     bl, [hero_pose]
        xor     bh, bh
        cmp     byte [form], 0
        je      .small
        add     bx, 3
.small:
        shl     bx, 1
        mov     ax, [hero_sprites + bx]

        mov     cx, [hero_x]
        sub     cx, [camera_x]
        push    cx
        mov     cx, [hero_y]
        sub     cx, 16
        cmp     byte [form], 0
        je      .top_ready
        sub     cx, 16
.top_ready:
        push    cx
        push    ax
        xor     cx, cx
        cmp     byte [hero_facing], 0
        jne     .flags_ready
        mov     cx, SPRITE_MIRROR
.flags_ready:
        push    cx
        call    DrawSprite
.done:
        pop     cx
        pop     bx
        pop     ax
        ret

HeroHeight:
        mov     ax, 16
        cmp     byte [form], 0
        je      .done
        mov     ax, 32
.done:
        ret

; ============================================================
; MODULE 8: Collision helpers, camera tracking and score/lives
; Description:
;   Provides tile solidity checks (`SolidAt`), vertical column
;   scanning for walls and flag poles (`ScanColumn`), AABB
;   overlap (`RectOverlap`), stomp vs. hurt decision (`StompOrHurt`),
;   one-way scrolling camera (`UpdateCamera`), visibility check
;   (`IsOnScreen`), clamped 32-bit score addition (`AddScore`),
;   and life increment (`GiveLife`).
; ============================================================

SolidAt:
        push    bp
        mov     bp, sp
        mov     ax, [bp+6]
        push    ax
        mov     ax, [bp+4]
        push    ax
        call    GetTile
        cmp     ax, TILE_GROUND
        jb      .no
        cmp     ax, TILE_STAIR
        ja      .no
        mov     ax, 1
        jmp     .done
.no:
        xor     ax, ax
.done:
        pop     bp
        ret     4

ScanColumn:
        push    bp
        mov     bp, sp
        push    bx
        push    cx
        push    si

        xor     si, si
        call    HeroHeight
        mov     cx, [hero_y]
        mov     bx, cx
        dec     cx
        sub     bx, ax
.sample:
        mov     ax, [bp+4]
        push    ax
        push    bx
        call    GetTile
        cmp     ax, TILE_FLAG
        jne     .not_flag
        or      si, SCAN_FLAG
        jmp     .next
.not_flag:
        cmp     ax, TILE_GROUND
        jb      .next
        cmp     ax, TILE_STAIR
        ja      .next
        or      si, SCAN_SOLID
.next:
        cmp     bx, cx
        jge     .finish
        add     bx, TILE_SIZE
        cmp     bx, cx
        jl      .sample
        mov     bx, cx
        jmp     .sample
.finish:
        mov     ax, si
        pop     si
        pop     cx
        pop     bx
        pop     bp
        ret     2

RectOverlap:
        push    bp
        mov     bp, sp
        push    bx

        mov     ax, [bp+18]
        mov     bx, [bp+10]
        add     bx, [bp+6]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+10]
        mov     bx, [bp+18]
        add     bx, [bp+14]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+16]
        mov     bx, [bp+8]
        add     bx, [bp+4]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+8]
        mov     bx, [bp+16]
        add     bx, [bp+12]
        cmp     ax, bx
        jge     .no
        mov     ax, 1
        jmp     .done
.no:
        xor     ax, ax
.done:
        pop     bx
        pop     bp
        ret     16

StompOrHurt:
        push    bp
        mov     bp, sp

        xor     ax, ax
        cmp     word [hero_vy], 0
        jle     .done
        mov     ax, [bp+4]
        add     ax, TILE_SIZE / 2
        cmp     [hero_prev_y], ax
        jg      .hurt
        mov     ax, 1
        jmp     .done
.hurt:
        xor     ax, ax
.done:
        pop     bp
        ret     2

UpdateCamera:
        push    ax

        mov     ax, [hero_x]
        sub     ax, [camera_x]
        cmp     ax, CAMERA_FOLLOW_X
        jle     .follow_done
        mov     ax, [hero_x]
        sub     ax, CAMERA_FOLLOW_X
        cmp     ax, CAMERA_MAX
        jbe     .limited
        mov     ax, CAMERA_MAX
.limited:
        cmp     ax, [camera_x]
        jbe     .follow_done
        mov     [camera_x], ax
.follow_done:
        mov     ax, [camera_x]
        cmp     [hero_x], ax
        jge     .wall_done
        mov     [hero_x], ax
        mov     byte [hero_x_frac], 0
        mov     word [hero_vx], 0
.wall_done:
        pop     ax
        ret

IsOnScreen:
        push    bp
        mov     bp, sp
        mov     ax, [bp+4]
        sub     ax, [camera_x]
        cmp     ax, -16
        jle     .no
        cmp     ax, SCREEN_W
        jge     .no
        mov     ax, 1
        jmp     .done
.no:
        xor     ax, ax
.done:
        pop     bp
        ret     2

AddScore:
        push    bp
        mov     bp, sp
        push    ax

        mov     ax, [bp+4]
        add     [score_lo], ax
        adc     word [score_hi], 0
        cmp     word [score_hi], MAX_SCORE_HI
        jb      .done
        ja      .clamp
        cmp     word [score_lo], MAX_SCORE_LO
        jbe     .done
.clamp:
        mov     word [score_hi], MAX_SCORE_HI
        mov     word [score_lo], MAX_SCORE_LO
.done:
        pop     ax
        pop     bp
        ret     2

GiveLife:
        cmp     byte [lives], MAX_LIVES
        jae     .done
        inc     byte [lives]
.done:
        ret

; ============================================================
; MODULE 9: Enemy spawning, AI movement and shell/stomp logic
; Description:
;   Initializes `enemy_table` from `enemy_start` (`InitEnemies`),
;   runs enemy activation, walking/sliding physics, wall/edge/
;   enemy turning, gravity, and sliding-shell kills (`UpdateEnemy`,
;   `UpdateEnemies`), resolves Mario stomps/kicks/damage
;   (`ResolveEnemyContact`, `ResolveHeroEnemies`), ticks
;   invulnerability frames (`TickInvulnerability`), and renders
;   enemies (`DrawEnemies`).
; ============================================================

InitEnemies:
        push    ax
        push    cx
        push    si
        push    di
        push    es

        push    ds
        pop     es
        mov     di, enemy_table
        mov     cx, MAX_ENEMIES * ENEMY_SIZE
        xor     al, al
        cld
        rep stosb

        mov     si, enemy_start
        mov     di, enemy_table
        mov     cx, ENEMY_START_COUNT
.next:
        mov     al, [si]
        mov     [di + EN_TYPE], al
        mov     byte [di + EN_STATE], ES_WAIT
        mov     ax, [si+1]
        mov     [di + EN_X], ax
        mov     word [di + EN_Y], ENEMY_START_Y
        add     si, 3
        add     di, ENEMY_SIZE
        dec     cx
        jnz     .next

        pop     es
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret

EnemiesOverlap:
        push    bp
        mov     bp, sp
        push    bx
        push    si

        mov     bx, [bp+6]
        mov     si, [bp+4]
        mov     ax, [bx + EN_X]
        push    ax
        mov     ax, [bx + EN_Y]
        sub     ax, TILE_SIZE
        push    ax
        mov     ax, TILE_SIZE
        push    ax
        push    ax
        mov     ax, [si + EN_X]
        push    ax
        mov     ax, [si + EN_Y]
        sub     ax, TILE_SIZE
        push    ax
        mov     ax, TILE_SIZE
        push    ax
        push    ax
        call    RectOverlap

        pop     si
        pop     bx
        pop     bp
        ret     4

UpdateEnemy:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        sub     sp, 4
        mov     bx, [bp+4]

        cmp     byte [bx + EN_TYPE], ENEMY_NONE
        jne     .near_9
        jmp     .finish
.near_9:
        cmp     byte [bx + EN_STATE], ES_DEAD
        jne     .near_8
        jmp     .finish
.near_8:

        mov     ax, [bx + EN_X]
        sub     ax, [camera_x]
        cmp     ax, -32
        jge     .near_7
        jmp     .remove
.near_7:

        mov     al, [bx + EN_STATE]
        cmp     al, ES_WAIT
        jne     .awake
        mov     ax, [bx + EN_X]
        sub     ax, [camera_x]
        cmp     ax, SCREEN_W + TILE_SIZE
        jl      .near_6
        jmp     .finish
.near_6:
        mov     byte [bx + EN_STATE], ES_WALK
        jmp     .finish
.awake:
        cmp     al, ES_FLAT
        jne     .not_flat
        dec     byte [bx + EN_TIMER]
        jz      .near_5
        jmp     .finish
.near_5:
        jmp     .remove
.not_flat:
        cmp     byte [bx + EN_TIMER], 0
        je      .no_timer
        dec     byte [bx + EN_TIMER]
.no_timer:
        cmp     al, ES_SHELL
        jne     .horizontal
        jmp     .vertical

.horizontal:
        mov     cx, GOOMBA_SPEED
        cmp     al, ES_SLIDE
        jne     .not_sliding
        mov     cx, SHELL_SPEED
        jmp     .speed_set
.not_sliding:
        cmp     byte [bx + EN_TYPE], ENEMY_KOOPA
        jne     .speed_set
        mov     cx, KOOPA_SPEED
.speed_set:
        cmp     byte [bx + EN_DIR], 0
        jne     .speed_signed
        neg     cx
.speed_signed:
        mov     ax, [bx + EN_X]
        mov     [bp-14], ax
        mov     al, [bx + EN_XF]
        xor     ah, ah
        mov     [bp-16], ax

        mov     dl, cl
        mov     al, ch
        cbw
        add     [bx + EN_XF], dl
        adc     [bx + EN_X], ax

        mov     ax, [bx + EN_X]
        cmp     byte [bx + EN_DIR], 0
        je      .lead_ready
        add     ax, TILE_SIZE - 1
.lead_ready:
        mov     si, ax

        push    si
        mov     ax, [bx + EN_Y]
        dec     ax
        push    ax
        call    SolidAt
        test    ax, ax
        jnz     .turn
        push    si
        mov     ax, [bx + EN_Y]
        sub     ax, 8
        push    ax
        call    SolidAt
        test    ax, ax
        jnz     .turn

        cmp     si, 0
        jle     .turn
        cmp     si, LEVEL_W_PIXELS
        jge     .turn

        cmp     byte [bx + EN_STATE], ES_WALK
        jne     .vertical
        cmp     word [bx + EN_VY], 0
        jne     .check_enemies
        push    si
        mov     ax, [bx + EN_Y]
        push    ax
        call    SolidAt
        test    ax, ax
        jz      .turn
.check_enemies:
        mov     di, enemy_table
        mov     cx, MAX_ENEMIES
.other:
        cmp     di, bx
        je      .next_other
        cmp     byte [di + EN_TYPE], ENEMY_NONE
        je      .next_other
        mov     al, [di + EN_STATE]
        cmp     al, ES_WALK
        je      .test_other
        cmp     al, ES_SHELL
        jne     .next_other
.test_other:
        push    bx
        push    di
        call    EnemiesOverlap
        test    ax, ax
        jnz     .turn
.next_other:
        add     di, ENEMY_SIZE
        dec     cx
        jnz     .other
        jmp     .vertical
.turn:
        mov     ax, [bp-14]
        mov     [bx + EN_X], ax
        mov     ax, [bp-16]
        mov     [bx + EN_XF], al
        xor     byte [bx + EN_DIR], 1

.vertical:
        mov     ax, [bx + EN_VY]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL_SPEED
        jle     .gravity_ok
        mov     ax, MAX_FALL_SPEED
.gravity_ok:
        mov     [bx + EN_VY], ax
        mov     dl, al
        mov     al, ah
        cbw
        add     [bx + EN_YF], dl
        adc     [bx + EN_Y], ax
        cmp     word [bx + EN_VY], 0
        jle     .no_floor
        mov     ax, [bx + EN_X]
        add     ax, TILE_SIZE / 2
        push    ax
        mov     ax, [bx + EN_Y]
        push    ax
        call    SolidAt
        test    ax, ax
        jz      .no_floor
        mov     ax, [bx + EN_Y]
        and     ax, 0FFF0h
        mov     [bx + EN_Y], ax
        mov     byte [bx + EN_YF], 0
        mov     word [bx + EN_VY], 0
.no_floor:
        mov     ax, [bx + EN_Y]
        sub     ax, TILE_SIZE
        cmp     ax, PIT_Y
        jge     .remove

        cmp     byte [bx + EN_STATE], ES_SLIDE
        jne     .finish
        mov     di, enemy_table
        mov     cx, MAX_ENEMIES
.victim:
        cmp     di, bx
        je      .next_victim
        cmp     byte [di + EN_TYPE], ENEMY_NONE
        je      .next_victim
        cmp     byte [di + EN_STATE], ES_WALK
        jne     .next_victim
        push    bx
        push    di
        call    EnemiesOverlap
        test    ax, ax
        jz      .next_victim
        mov     byte [di + EN_STATE], ES_DEAD
        mov     byte [di + EN_TYPE], ENEMY_NONE
        mov     ax, 500
        push    ax
        call    AddScore
.next_victim:
        add     di, ENEMY_SIZE
        dec     cx
        jnz     .victim
        jmp     .finish
.remove:
        mov     byte [bx + EN_STATE], ES_DEAD
        mov     byte [bx + EN_TYPE], ENEMY_NONE
.finish:
        add     sp, 4
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

UpdateEnemies:
        push    cx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:
        push    si
        call    UpdateEnemy
        add     si, ENEMY_SIZE
        dec     cx
        jnz     .next

        pop     si
        pop     cx
        ret

ResolveEnemyContact:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    si

        mov     bx, [bp+4]
        cmp     byte [bx + EN_TYPE], ENEMY_NONE
        jne     .near_4
        jmp     .finish
.near_4:
        mov     al, [bx + EN_STATE]
        cmp     al, ES_WALK
        je      .touching
        cmp     al, ES_SHELL
        je      .shell
        cmp     al, ES_SLIDE
        je      .shell
        jmp     .finish
.shell:
        cmp     byte [bx + EN_TIMER], 0
        je      .near_3
        jmp     .finish
.near_3:
.touching:
        call    HeroHeight
        mov     cx, ax
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        mov     ax, [hero_y]
        sub     ax, cx
        push    ax
        mov     ax, HITBOX_RIGHT - HITBOX_LEFT + 1
        push    ax
        push    cx
        mov     ax, [bx + EN_X]
        push    ax
        mov     ax, [bx + EN_Y]
        sub     ax, TILE_SIZE
        push    ax
        mov     ax, TILE_SIZE
        push    ax
        push    ax
        call    RectOverlap
        test    ax, ax
        jnz     .near_2
        jmp     .finish
.near_2:

        cmp     byte [bx + EN_STATE], ES_SHELL
        jne     .not_kick
        mov     ax, 400
        push    ax
        call    AddScore
        mov     byte [bx + EN_STATE], ES_SLIDE
        mov     byte [bx + EN_TIMER], KICK_GRACE
        mov     ax, [hero_x]
        add     ax, 8
        mov     cx, [bx + EN_X]
        add     cx, 8
        mov     byte [bx + EN_DIR], 1
        cmp     ax, cx
        jge     .near_1
        jmp     .finish
.near_1:
        mov     byte [bx + EN_DIR], 0
        jmp     .finish

.not_kick:
        mov     ax, [bx + EN_Y]
        sub     ax, TILE_SIZE
        push    ax
        call    StompOrHurt
        test    ax, ax
        jz      .hurt

        cmp     byte [bx + EN_STATE], ES_SLIDE
        je      .to_shell
        cmp     byte [bx + EN_TYPE], ENEMY_KOOPA
        je      .to_shell
        mov     byte [bx + EN_STATE], ES_FLAT
        mov     byte [bx + EN_TIMER], FLAT_FRAMES
        jmp     .points
.to_shell:
        mov     byte [bx + EN_STATE], ES_SHELL
        mov     byte [bx + EN_TIMER], KICK_GRACE
.points:
        mov     al, [stomp_chain]
        cmp     al, 10
        jae     .one_up
        xor     ah, ah
        mov     si, ax
        shl     si, 1
        mov     ax, [stomp_points + si]
        push    ax
        call    AddScore
        jmp     .chain_up
.one_up:
        call    GiveLife
.chain_up:
        cmp     byte [stomp_chain], 11
        jae     .bounce
        inc     byte [stomp_chain]
.bounce:
        mov     word [hero_vy], STOMP_BOUNCE
        cmp     byte [key_state + KEY_SPACE], 0
        je      .bounce_set
        mov     word [hero_vy], STOMP_BOUNCE_HELD
.bounce_set:
        mov     byte [on_ground], 0
        jmp     .finish

.hurt:
        cmp     word [invuln_timer], 0
        jne     .finish
        cmp     byte [form], 0
        je      .die
        mov     byte [form], 0
        mov     byte [hp], 1
        mov     word [invuln_timer], INVULN_FRAMES
        jmp     .finish
.die:
        mov     byte [hero_dead], 1
.finish:
        pop     si
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

ResolveHeroEnemies:
        push    cx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:
        push    si
        call    ResolveEnemyContact
        add     si, ENEMY_SIZE
        dec     cx
        jnz     .next

        pop     si
        pop     cx
        ret

TickInvulnerability:
        cmp     word [invuln_timer], 0
        je      .done
        dec     word [invuln_timer]
.done:
        ret

DrawEnemies:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:
        cmp     byte [si + EN_TYPE], ENEMY_NONE
        je      .skip
        cmp     byte [si + EN_STATE], ES_DEAD
        je      .skip
        mov     ax, [si + EN_X]
        push    ax
        call    IsOnScreen
        test    ax, ax
        jz      .skip

        xor     dx, dx
        mov     bx, spr_goomba_flat
        cmp     byte [si + EN_STATE], ES_FLAT
        je      .draw
        mov     bx, spr_shell
        cmp     byte [si + EN_STATE], ES_SHELL
        je      .draw
        cmp     byte [si + EN_STATE], ES_SLIDE
        je      .draw
        cmp     byte [si + EN_TYPE], ENEMY_KOOPA
        je      .koopa
        mov     bx, spr_goomba_walk
        test    byte [tick_count], 8
        jz      .draw
        mov     dx, SPRITE_MIRROR
        jmp     .draw
.koopa:
        mov     bx, spr_koopa
        cmp     byte [si + EN_DIR], 0
        je      .draw
        mov     dx, SPRITE_MIRROR
.draw:
        mov     ax, [si + EN_X]
        sub     ax, [camera_x]
        push    ax
        mov     ax, [si + EN_Y]
        sub     ax, TILE_SIZE
        push    ax
        push    bx
        push    dx
        call    DrawSprite
.skip:
        add     si, ENEMY_SIZE
        dec     cx
        jnz     .next

        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; ============================================================
; MODULE 10: Tile mutation, coins, power-up mushrooms and pops
; Description:
;   Mutates map tiles (`SetTile`), handles coin pickup and 100-coin
;   1-UP awards (`AddCoin`, `CollectCoins`), clears/spawns/updates/
;   collects power-up mushrooms (`InitItems`, `SpawnMushroom`,
;   `UpdateMushroom`, `ResolveMushroom`, `ResolveHeroMushrooms`),
;   manages animated coin-pop effects (`SpawnCoinPop`, `UpdateItems`),
;   handles head-butt block interactions (`HitBlock`), and renders
;   items (`DrawItems`).
; ============================================================

SetTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx

        mov     bx, [bp+6]
        mov     ax, bx
        shl     bx, 6
        shl     ax, 2
        sub     bx, ax
        add     bx, [bp+8]
        mov     al, [bp+4]
        mov     [level_map + bx], al

        pop     bx
        pop     ax
        pop     bp
        ret     6

AddCoin:
        push    ax
        mov     ax, 200
        push    ax
        call    AddScore
        inc     byte [coins]
        cmp     byte [coins], MAX_COINS
        jb      .done
        mov     byte [coins], 0
        call    GiveLife
.done:
        pop     ax
        ret

InitItems:
        push    ax
        push    cx
        push    di
        push    es

        push    ds
        pop     es
        mov     di, mushroom_table
        mov     cx, MAX_MUSHROOMS * MUSHROOM_SIZE + MAX_POPS * POP_SIZE
        xor     al, al
        cld
        rep stosb

        pop     es
        pop     di
        pop     cx
        pop     ax
        ret

SpawnMushroom:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    si

        mov     si, mushroom_table
        mov     cx, MAX_MUSHROOMS
.find:
        cmp     byte [si + MU_ACTIVE], 0
        je      .use
        add     si, MUSHROOM_SIZE
        dec     cx
        jnz     .find
        jmp     .done
.use:
        mov     byte [si + MU_ACTIVE], 1
        mov     ax, [bp+6]
        shl     ax, 4
        mov     [si + MU_X], ax
        mov     byte [si + MU_XF], 0
        mov     byte [si + MU_DIR], 1
        mov     ax, [bp+4]
        shl     ax, 4
        mov     [si + MU_Y], ax
        mov     byte [si + MU_YF], 0
        mov     word [si + MU_VY], 0
.done:
        pop     si
        pop     cx
        pop     ax
        pop     bp
        ret     4

SpawnCoinPop:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    si

        mov     si, pop_table
        mov     cx, MAX_POPS
.find:
        cmp     byte [si + PO_TIMER], 0
        je      .use
        add     si, POP_SIZE
        dec     cx
        jnz     .find
        jmp     .done
.use:
        mov     byte [si + PO_TIMER], POP_FRAMES
        mov     ax, [bp+6]
        shl     ax, 4
        mov     [si + PO_X], ax
        mov     ax, [bp+4]
        shl     ax, 4
        sub     ax, TILE_SIZE
        mov     [si + PO_Y], ax
.done:
        pop     si
        pop     cx
        pop     ax
        pop     bp
        ret     4

HitBlock:
        push    ax
        push    bx
        push    cx

        cmp     byte [head_hit], 0
        je      .done
        mov     bl, [head_hit_col]
        xor     bh, bh
        mov     cl, [head_hit_row]
        xor     ch, ch

        mov     ax, bx
        shl     ax, 4
        push    ax
        mov     ax, cx
        shl     ax, 4
        push    ax
        call    GetTile

        cmp     ax, TILE_BRICK
        jne     .not_brick
        cmp     byte [form], 0
        je      .done
        push    bx
        push    cx
        mov     ax, TILE_SKY
        push    ax
        call    SetTile
        mov     ax, 50
        push    ax
        call    AddScore
        jmp     .done
.not_brick:
        cmp     ax, TILE_Q_COIN
        jne     .not_coin
        push    bx
        push    cx
        mov     ax, TILE_EMPTY
        push    ax
        call    SetTile
        call    AddCoin
        push    bx
        push    cx
        call    SpawnCoinPop
        jmp     .done
.not_coin:
        cmp     ax, TILE_Q_MUSHROOM
        jne     .done
        push    bx
        push    cx
        mov     ax, TILE_EMPTY
        push    ax
        call    SetTile
        push    bx
        push    cx
        call    SpawnMushroom
.done:
        pop     cx
        pop     bx
        pop     ax
        ret

CollectCoins:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        sub     sp, 6

        call    HeroHeight
        mov     bx, [hero_y]
        mov     cx, bx
        dec     cx
        sub     bx, ax
        cmp     bx, 0
        jge     .top_ok
        xor     bx, bx
.top_ok:
        shr     bx, 4
        shr     cx, 4
        cmp     cx, MAP_ROWS - 1
        jbe     .bottom_ok
        mov     cx, MAP_ROWS - 1
.bottom_ok:
        mov     [bp-14], cx
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        shr     ax, 4
        mov     [bp-16], ax
        mov     ax, [hero_x]
        add     ax, HITBOX_RIGHT
        shr     ax, 4
        cmp     ax, MAP_COLS - 1
        jbe     .right_ok
        mov     ax, MAP_COLS - 1
.right_ok:
        mov     [bp-18], ax

        mov     dx, bx
.row:
        mov     si, [bp-16]
.col:
        mov     di, dx
        shl     di, 6
        mov     ax, dx
        shl     ax, 2
        sub     di, ax
        add     di, si
        cmp     byte [level_map + di], TILE_COIN
        jne     .next
        push    si
        push    dx
        mov     ax, TILE_SKY
        push    ax
        call    SetTile
        call    AddCoin
.next:
        inc     si
        cmp     si, [bp-18]
        jbe     .col
        inc     dx
        cmp     dx, [bp-14]
        jbe     .row

        add     sp, 6
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret

UpdateMushroom:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        sub     sp, 4
        mov     bx, [bp+4]

        cmp     byte [bx + MU_ACTIVE], 0
        jne     .near_2
        jmp     .finish
.near_2:
        mov     ax, [bx + MU_X]
        sub     ax, [camera_x]
        cmp     ax, -TILE_SIZE
        jge     .near_1
        jmp     .remove
.near_1:

        mov     cx, MUSHROOM_SPEED
        cmp     byte [bx + MU_DIR], 0
        jne     .speed_signed
        neg     cx
.speed_signed:
        mov     ax, [bx + MU_X]
        mov     [bp-10], ax
        mov     al, [bx + MU_XF]
        xor     ah, ah
        mov     [bp-12], ax
        mov     dl, cl
        mov     al, ch
        cbw
        add     [bx + MU_XF], dl
        adc     [bx + MU_X], ax

        mov     ax, [bx + MU_X]
        cmp     byte [bx + MU_DIR], 0
        je      .lead_ready
        add     ax, TILE_SIZE - 1
.lead_ready:
        mov     cx, ax
        push    cx
        mov     ax, [bx + MU_Y]
        dec     ax
        push    ax
        call    SolidAt
        test    ax, ax
        jnz     .turn
        push    cx
        mov     ax, [bx + MU_Y]
        sub     ax, 8
        push    ax
        call    SolidAt
        test    ax, ax
        jz      .vertical
.turn:
        mov     ax, [bp-10]
        mov     [bx + MU_X], ax
        mov     ax, [bp-12]
        mov     [bx + MU_XF], al
        xor     byte [bx + MU_DIR], 1

.vertical:
        mov     ax, [bx + MU_VY]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL_SPEED
        jle     .gravity_ok
        mov     ax, MAX_FALL_SPEED
.gravity_ok:
        mov     [bx + MU_VY], ax
        mov     dl, al
        mov     al, ah
        cbw
        add     [bx + MU_YF], dl
        adc     [bx + MU_Y], ax
        cmp     word [bx + MU_VY], 0
        jle     .no_floor
        mov     ax, [bx + MU_X]
        add     ax, TILE_SIZE / 2
        push    ax
        mov     ax, [bx + MU_Y]
        push    ax
        call    SolidAt
        test    ax, ax
        jz      .no_floor
        mov     ax, [bx + MU_Y]
        and     ax, 0FFF0h
        mov     [bx + MU_Y], ax
        mov     byte [bx + MU_YF], 0
        mov     word [bx + MU_VY], 0
.no_floor:
        mov     ax, [bx + MU_Y]
        sub     ax, TILE_SIZE
        cmp     ax, PIT_Y
        jl      .finish
.remove:
        mov     byte [bx + MU_ACTIVE], 0
.finish:
        add     sp, 4
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

UpdateItems:
        push    cx
        push    si

        mov     si, mushroom_table
        mov     cx, MAX_MUSHROOMS
.mushroom:
        push    si
        call    UpdateMushroom
        add     si, MUSHROOM_SIZE
        dec     cx
        jnz     .mushroom

        mov     si, pop_table
        mov     cx, MAX_POPS
.pop:
        cmp     byte [si + PO_TIMER], 0
        je      .next_pop
        dec     byte [si + PO_TIMER]
.next_pop:
        add     si, POP_SIZE
        dec     cx
        jnz     .pop

        pop     si
        pop     cx
        ret

ResolveMushroom:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx

        mov     bx, [bp+4]
        cmp     byte [bx + MU_ACTIVE], 0
        je      .finish
        call    HeroHeight
        mov     cx, ax
        mov     ax, [hero_x]
        add     ax, HITBOX_LEFT
        push    ax
        mov     ax, [hero_y]
        sub     ax, cx
        push    ax
        mov     ax, HITBOX_RIGHT - HITBOX_LEFT + 1
        push    ax
        push    cx
        mov     ax, [bx + MU_X]
        push    ax
        mov     ax, [bx + MU_Y]
        sub     ax, TILE_SIZE
        push    ax
        mov     ax, TILE_SIZE
        push    ax
        push    ax
        call    RectOverlap
        test    ax, ax
        jz      .finish

        mov     byte [bx + MU_ACTIVE], 0
        mov     ax, 1000
        push    ax
        call    AddScore
        mov     byte [form], 1
        mov     byte [hp], 2
.finish:
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     2

ResolveHeroMushrooms:
        push    cx
        push    si

        mov     si, mushroom_table
        mov     cx, MAX_MUSHROOMS
.next:
        push    si
        call    ResolveMushroom
        add     si, MUSHROOM_SIZE
        dec     cx
        jnz     .next

        pop     si
        pop     cx
        ret

DrawItems:
        push    ax
        push    bx
        push    cx
        push    si

        mov     si, mushroom_table
        mov     cx, MAX_MUSHROOMS
.mushroom:
        cmp     byte [si + MU_ACTIVE], 0
        je      .next_mushroom
        mov     ax, [si + MU_X]
        push    ax
        call    IsOnScreen
        test    ax, ax
        jz      .next_mushroom
        mov     ax, [si + MU_X]
        sub     ax, [camera_x]
        push    ax
        mov     ax, [si + MU_Y]
        sub     ax, TILE_SIZE
        push    ax
        mov     ax, spr_mushroom
        push    ax
        xor     ax, ax
        push    ax
        call    DrawSprite
.next_mushroom:
        add     si, MUSHROOM_SIZE
        dec     cx
        jnz     .mushroom

        mov     si, pop_table
        mov     cx, MAX_POPS
.pop:
        cmp     byte [si + PO_TIMER], 0
        je      .next_pop
        mov     ax, [si + PO_X]
        sub     ax, [camera_x]
        push    ax
        mov     al, POP_FRAMES
        sub     al, [si + PO_TIMER]
        xor     ah, ah
        shl     ax, 1
        mov     bx, [si + PO_Y]
        sub     bx, ax
        push    bx
        mov     ax, spr_coin
        push    ax
        xor     ax, ax
        push    ax
        call    DrawSprite
.next_pop:
        add     si, POP_SIZE
        dec     cx
        jnz     .pop

        pop     si
        pop     cx
        pop     bx
        pop     ax
        ret

; ============================================================
; SUPER MARIO ENGINE - EL2003 COAL Semester Project
; Build : nasm -f bin mario.asm -o MARIO.COM
; Part 2 of 2: Modules 11 to 15 and Data Section
; ============================================================

; ============================================================
; MODULE 11: Bitmap font, numeric formatting and HUD rendering
; Description:
;   Renders scalable 5x7 bitmap characters (`DrawChar`),
;   null-terminated strings (`DrawText`), zero-padded unsigned
;   32-bit decimal numbers via repeated division by 10 (`DrawValue`),
;   7x6 health hearts (`DrawHeart`), and the fixed top 16-pixel
;   heads-up display (`DrawHUD`) showing score, coins, world,
;   time, lives, and health hearts.
; ============================================================

DrawChar:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     ax, [bp+8]
        sub     ax, 32
        jb      .done
        cmp     ax, FONT_CHARS - 1
        ja      .done
        mov     bx, ax
        shl     bx, 3
        sub     bx, ax
        mov     di, [bp+10]
        xor     dx, dx
.row:
        mov     al, [font_5x7 + bx]
        mov     ah, 10h
        mov     si, [bp+12]
        mov     cx, 5
.col:
        test    al, ah
        jz      .skip
        push    ax
        push    si
        push    di
        mov     ax, [bp+4]
        push    ax
        push    ax
        mov     ax, [bp+6]
        push    ax
        call    FillRect
        pop     ax
.skip:
        shr     ah, 1
        add     si, [bp+4]
        dec     cx
        jnz     .col
        add     di, [bp+4]
        inc     bx
        inc     dx
        cmp     dx, 7
        jb      .row
.done:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

DrawText:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     bx, [bp+8]
        mov     si, [bp+12]
.next:
        mov     dl, [bx]
        test    dl, dl
        jz      .done
        xor     dh, dh
        push    si
        mov     ax, [bp+10]
        push    ax
        push    dx
        mov     ax, [bp+6]
        push    ax
        mov     ax, [bp+4]
        push    ax
        call    DrawChar
        mov     ax, [bp+4]
        shl     ax, 1
        mov     cx, ax
        shl     ax, 1
        add     ax, cx
        add     si, ax
        inc     bx
        jmp     .next
.done:
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

DrawValue:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        sub     sp, 4

        mov     ax, [bp+10]
        mov     [bp-12], ax
        mov     ax, [bp+12]
        mov     [bp-14], ax
        mov     cx, [bp+8]
        mov     bx, 10
.divide:
        mov     ax, [bp-12]
        xor     dx, dx
        div     bx
        mov     [bp-12], ax
        mov     ax, [bp-14]
        div     bx
        mov     [bp-14], ax
        push    dx
        loop    .divide

        mov     cx, [bp+8]
        mov     si, [bp+16]
.draw:
        pop     ax
        add     ax, '0'
        push    si
        mov     dx, [bp+14]
        push    dx
        push    ax
        mov     ax, [bp+6]
        push    ax
        mov     ax, [bp+4]
        push    ax
        call    DrawChar
        mov     ax, [bp+4]
        shl     ax, 1
        mov     dx, ax
        shl     ax, 1
        add     ax, dx
        add     si, ax
        loop    .draw

        add     sp, 4
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     14

DrawHeart:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    si

        mov     si, COLOR_EMPTY
        cmp     word [bp+4], 0
        je      .colour_ready
        mov     si, COLOR_HERO
.colour_ready:
        xor     bx, bx
.row:
        mov     al, [heart_rows + bx]
        mov     ah, 40h
        xor     cx, cx
.col:
        test    al, ah
        jz      .skip
        push    ax
        mov     ax, [bp+8]
        add     ax, cx
        push    ax
        mov     ax, [bp+6]
        add     ax, bx
        push    ax
        push    si
        call    PutPixel
        pop     ax
.skip:
        shr     ah, 1
        inc     cx
        cmp     cx, 7
        jb      .col
        inc     bx
        cmp     bx, 6
        jb      .row

        pop     si
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

DrawHUD:
        push    ax
        push    cx

        xor     ax, ax
        push    ax
        push    ax
        mov     ax, SCREEN_W
        push    ax
        mov     ax, HUD_HEIGHT
        push    ax
        mov     ax, COLOR_HUD
        push    ax
        call    FillRect

        DRAW_TEXT 8, 1, s_score, COLOR_COIN, 1
        DRAW_TEXT 84, 1, s_coins, COLOR_COIN, 1
        DRAW_TEXT 136, 1, s_world, COLOR_COIN, 1
        DRAW_TEXT 186, 1, s_time, COLOR_COIN, 1
        DRAW_TEXT 232, 1, s_lives, COLOR_COIN, 1
        DRAW_TEXT 276, 1, s_health, COLOR_COIN, 1
        DRAW_TEXT 84, 9, s_x, COLOR_TEXT, 1
        DRAW_TEXT 136, 9, s_world_value, COLOR_TEXT, 1
        DRAW_TEXT 232, 9, s_x, COLOR_TEXT, 1

        mov     ax, 8
        push    ax
        mov     ax, 9
        push    ax
        mov     ax, [score_lo]
        push    ax
        mov     ax, [score_hi]
        push    ax
        mov     ax, 6
        push    ax
        mov     ax, COLOR_TEXT
        push    ax
        mov     ax, 1
        push    ax
        call    DrawValue

        mov     ax, 90
        push    ax
        mov     ax, 9
        push    ax
        mov     al, [coins]
        xor     ah, ah
        push    ax
        xor     ax, ax
        push    ax
        mov     ax, 2
        push    ax
        mov     ax, COLOR_TEXT
        push    ax
        mov     ax, 1
        push    ax
        call    DrawValue

        mov     ax, 186
        push    ax
        mov     ax, 9
        push    ax
        mov     ax, [time_left]
        push    ax
        xor     ax, ax
        push    ax
        mov     ax, 3
        push    ax
        mov     ax, COLOR_TEXT
        push    ax
        mov     ax, 1
        push    ax
        call    DrawValue

        mov     cx, 1
        cmp     byte [lives], 10
        jb      .lives_digits
        mov     cx, 2
.lives_digits:
        mov     ax, 238
        push    ax
        mov     ax, 9
        push    ax
        mov     al, [lives]
        xor     ah, ah
        push    ax
        xor     ax, ax
        push    ax
        push    cx
        mov     ax, COLOR_TEXT
        push    ax
        mov     ax, 1
        push    ax
        call    DrawValue

        mov     ax, 276
        push    ax
        mov     ax, 9
        push    ax
        xor     ax, ax
        cmp     byte [hp], 1
        jb      .first_empty
        inc     ax
.first_empty:
        push    ax
        call    DrawHeart

        mov     ax, 288
        push    ax
        mov     ax, 9
        push    ax
        xor     ax, ax
        cmp     byte [hp], 2
        jb      .second_empty
        inc     ax
.second_empty:
        push    ax
        call    DrawHeart

        pop     cx
        pop     ax
        ret

; ============================================================
; MODULE 12: Bonus calculations, key edge detection and resets
; Description:
;   Awards flag-pole height points (`AddFlagScore`) and time
;   bonus (`AddTimeBonus`), detects single-frame key press
;   transitions (`UpdateKeyEdges`), resets level entities and
;   clock (`ResetLevel`), and initializes a fresh game (`NewGame`).
; ============================================================

AddFlagScore:
        push    ax
        push    si

        mov     al, [hero_flag_row]
        cmp     al, 2
        jae     .low_ok
        mov     al, 2
.low_ok:
        cmp     al, 8
        jbe     .high_ok
        mov     al, 8
.high_ok:
        sub     al, 2
        xor     ah, ah
        mov     si, ax
        shl     si, 1
        mov     ax, [flag_points + si]
        push    ax
        call    AddScore

        pop     si
        pop     ax
        ret

AddTimeBonus:
        push    ax
        push    dx

        mov     ax, [time_left]
        mov     dx, 50
        mul     dx
        push    ax
        call    AddScore

        pop     dx
        pop     ax
        ret

UpdateKeyEdges:
        push    ax
        push    bx

        xor     bx, bx
.next:
        mov     al, [key_state + bx]
        mov     ah, [key_prev + bx]
        mov     [key_prev + bx], al
        not     ah
        and     al, ah
        mov     [key_edge + bx], al
        inc     bx
        cmp     bx, 128
        jb      .next

        pop     bx
        pop     ax
        ret

ResetLevel:
        call    ResetMap
        call    InitHero
        call    InitEnemies
        call    InitItems
        call    ResetClock
        mov     byte [clock_frozen], 0
        ret

NewGame:
        mov     word [score_lo], 0
        mov     word [score_hi], 0
        mov     byte [coins], 0
        mov     byte [lives], START_LIVES
        call    ResetLevel
        ret

; ============================================================
; MODULE 13: State machine transitions and scene renderers
; Description:
;   Handles state entry initialization (`EnterState`) for
;   playing, title, pause, dying, win, and level-complete states,
;   composes the full gameplay frame (`DrawWorld`), and draws the
;   title screen (`DrawTitleScreen`).
; ============================================================

EnterState:
        push    bp
        mov     bp, sp
        push    ax
        push    dx

        mov     ax, [bp+4]
        mov     [game_state], al
        mov     word [state_timer], 0

        cmp     al, STATE_PLAYING
        jne     .not_playing
        mov     byte [clock_frozen], 0
        jmp     .done
.not_playing:
        cmp     al, STATE_TITLE
        jne     .not_title
        mov     byte [menu_choice], 0
        jmp     .done
.not_title:
        cmp     al, STATE_PAUSED
        jne     .not_paused
        mov     byte [clock_frozen], 1
        jmp     .done
.not_paused:
        cmp     al, STATE_DYING
        jne     .not_dying
        mov     byte [clock_frozen], 1
        mov     word [hero_vx], 0
        mov     word [invuln_timer], 0
        mov     byte [on_ground], 0
        mov     byte [hero_pose], POSE_JUMP
        mov     word [hero_vy], DEATH_HOP
        cmp     byte [hero_pit], 0
        je      .done
        mov     word [hero_vy], 0
        jmp     .done
.not_dying:
        cmp     al, STATE_WIN
        jne     .not_win
        mov     byte [clock_frozen], 1
        call    AddFlagScore
        mov     word [hero_x], FLAG_SNAP_X
        mov     byte [hero_x_frac], 0
        mov     word [hero_vx], 0
        mov     word [hero_vy], 0
        mov     word [invuln_timer], 0
        mov     byte [hero_facing], 1
        mov     byte [hero_pose], POSE_STAND
        cmp     word [hero_y], FLAG_BASE_Y
        jle     .y_ok
        mov     word [hero_y], FLAG_BASE_Y
.y_ok:
        mov     byte [hero_y_frac], 0
        mov     byte [win_phase], 0
        jmp     .done
.not_win:
        cmp     al, STATE_COMPLETE
        jne     .done
        mov     ax, [score_lo]
        mov     [complete_score_lo], ax
        mov     ax, [score_hi]
        mov     [complete_score_hi], ax
        mov     ax, [time_left]
        mov     dx, 50
        mul     dx
        mov     [complete_bonus], ax
        call    AddTimeBonus
.done:
        pop     dx
        pop     ax
        pop     bp
        ret     2

DrawWorld:
        push    ax

        mov     ax, COLOR_SKY
        push    ax
        call    ClearFrameBuffer
        call    DrawBackdrop
        call    DrawMap
        call    DrawItems
        call    DrawEnemies
        call    DrawHero
        FILL_RECT 0, 192, SCREEN_W, 8, COLOR_HUD
        call    DrawHUD

        pop     ax
        ret

DrawTitleScreen:
        push    ax

        mov     ax, COLOR_SKY
        push    ax
        call    ClearFrameBuffer
        FILL_RECT 0, 0, SCREEN_W, 8, COLOR_BRICK
        FILL_RECT 0, 192, SCREEN_W, 8, COLOR_BRICK
        FILL_RECT 0, 0, 8, SCREEN_H, COLOR_BRICK
        FILL_RECT 312, 0, 8, SCREEN_H, COLOR_BRICK

        DRAW_TEXT 30, 34, s_title, COLOR_HUD, 4
        DRAW_TEXT 28, 32, s_title, COLOR_HERO, 4
        DRAW_TEXT 94, 76, s_engine, COLOR_TEXT, 2

        FILL_RECT 80, 100, 160, 52, COLOR_TEXT
        FILL_RECT 82, 102, 156, 48, COLOR_HUD
        cmp     byte [menu_choice], 0
        jne     .exit_chosen
        DRAW_TEXT 92, 108, s_start_on, COLOR_COIN, 2
        DRAW_TEXT 92, 130, s_exit_off, COLOR_TEXT, 2
        jmp     .menu_done
.exit_chosen:
        DRAW_TEXT 92, 108, s_start_off, COLOR_TEXT, 2
        DRAW_TEXT 92, 130, s_exit_on, COLOR_COIN, 2
.menu_done:
        FILL_RECT 8, 160, 304, 32, COLOR_GROUND
        FILL_RECT 8, 160, 304, 4, COLOR_GRASS
        DRAW_SPRITE 40, 144, spr_small_stand, 0
        DRAW_SPRITE 260, 144, spr_goomba_walk, 0
        DRAW_TEXT 70, 167, s_team_1, COLOR_COIN, 1
        DRAW_TEXT 67, 177, s_team_2, COLOR_COIN, 1

        pop     ax
        ret

; ============================================================
; MODULE 14: Per-state frame handlers and main game loop
; Description:
;   Implements frame execution for every game state
;   (`StateTitle`, `StatePlaying`, `StatePaused`, `StateDying`,
;   `StateLifeLost`, `StateWin`, `StateComplete`, `StateGameOver`),
;   including debug keys (C, T, M), death/life/win sequences,
;   and drives the main tick loop via jump table in `RunGame`.
; ============================================================

StateTitle:
        push    ax

        cmp     byte [key_edge + KEY_ESC], 0
        je      .no_esc
        SET_STATE STATE_EXIT
        jmp     .done
.no_esc:
        cmp     byte [key_edge + KEY_UP], 0
        je      .no_up
        mov     byte [menu_choice], 0
.no_up:
        cmp     byte [key_edge + KEY_DOWN], 0
        je      .no_down
        mov     byte [menu_choice], 1
.no_down:
        cmp     byte [key_edge + KEY_ENTER], 0
        je      .draw
        cmp     byte [menu_choice], 0
        jne     .exit_chosen
        call    NewGame
        SET_STATE STATE_PLAYING
        jmp     .done
.exit_chosen:
        SET_STATE STATE_EXIT
        jmp     .done
.draw:
        call    DrawTitleScreen
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

StatePlaying:
        push    ax

        cmp     byte [key_edge + KEY_ESC], 0
        je      .no_esc
        SET_STATE STATE_TITLE
        jmp     .done
.no_esc:
        cmp     byte [key_edge + KEY_P], 0
        je      .no_pause
        SET_STATE STATE_PAUSED
        jmp     .done
.no_pause:
        cmp     byte [key_edge + KEY_C], 0
        je      .no_c
        mov     byte [coins], 99
.no_c:
        cmp     byte [key_edge + KEY_T], 0
        je      .no_t
        mov     word [time_left], 5
.no_t:
        cmp     byte [key_edge + KEY_M], 0
        je      .no_m
        xor     byte [form], 1
        mov     al, [form]
        inc     al
        mov     [hp], al
.no_m:
        mov     byte [clock_frozen], 0
        call    UpdateHero
        call    HitBlock
        call    UpdateEnemies
        call    UpdateItems
        call    ResolveHeroEnemies
        call    ResolveHeroMushrooms
        call    CollectCoins
        call    TickInvulnerability
        call    UpdateClock

        cmp     byte [hero_dead], 0
        jne     .dies
        cmp     byte [hero_pit], 0
        jne     .dies
        cmp     word [time_left], 0
        je      .dies
        cmp     byte [hero_flag_hit], 0
        je      .alive
        SET_STATE STATE_WIN
        jmp     .done
.dies:
        SET_STATE STATE_DYING
        jmp     .done
.alive:
        call    UpdateCamera
        call    DrawWorld
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

StatePaused:
        push    ax

        cmp     byte [key_edge + KEY_ESC], 0
        je      .no_esc
        SET_STATE STATE_TITLE
        jmp     .done
.no_esc:
        cmp     byte [key_edge + KEY_P], 0
        je      .still_paused
        SET_STATE STATE_PLAYING
        jmp     .done
.still_paused:
        mov     byte [clock_frozen], 1
        call    UpdateClock
        call    DrawWorld
        FILL_RECT 90, 70, 140, 60, COLOR_TEXT
        FILL_RECT 92, 72, 136, 56, COLOR_HUD
        DRAW_TEXT 106, 80, s_paused, COLOR_COIN, 3
        DRAW_TEXT 109, 110, s_resume, COLOR_TEXT, 1
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

StateDying:
        push    ax
        push    bx

        mov     byte [clock_frozen], 1
        call    UpdateClock
        inc     word [state_timer]

        mov     ax, [hero_vy]
        add     ax, GRAVITY
        mov     [hero_vy], ax
        mov     bl, al
        mov     al, ah
        cbw
        add     [hero_y_frac], bl
        adc     [hero_y], ax
        mov     byte [hero_pose], POSE_JUMP

        call    DrawWorld
        call    CopyFrameToScreen

        cmp     word [state_timer], DEATH_FRAMES
        jb      .done
        dec     byte [lives]
        jnz     .lives_left
        SET_STATE STATE_GAME_OVER
        jmp     .done
.lives_left:
        SET_STATE STATE_LIFE_LOST
.done:
        pop     bx
        pop     ax
        ret

StateLifeLost:
        push    ax

        inc     word [state_timer]
        xor     ax, ax
        push    ax
        call    ClearFrameBuffer
        DRAW_TEXT 79, 40, s_world_title, COLOR_TEXT, 3
        DRAW_SPRITE 112, 88, spr_small_stand, 0
        DRAW_TEXT 150, 90, s_x, COLOR_TEXT, 3
        mov     al, [lives]
        xor     ah, ah
        mov     [scratch_word], ax
        DRAW_VALUE 172, 90, [scratch_word], 0, 1, COLOR_TEXT, 3
        DRAW_TEXT 100, 140, s_lives_left, COLOR_COIN, 2
        call    CopyFrameToScreen

        cmp     word [state_timer], LIFE_LOST_FRAMES
        jb      .done
        call    ResetLevel
        SET_STATE STATE_PLAYING
.done:
        pop     ax
        ret

StateWin:
        push    ax

        mov     byte [clock_frozen], 1
        call    UpdateClock
        inc     word [state_timer]
        cmp     byte [win_phase], 0
        jne     .walk
        add     word [hero_y], 2
        cmp     word [hero_y], FLAG_BASE_Y
        jl      .draw
        mov     word [hero_y], FLAG_BASE_Y
        mov     byte [win_phase], 1
        mov     word [state_timer], 0
        jmp     .draw
.walk:
        mov     byte [hero_pose], POSE_RUN
        add     word [hero_x], 2
        cmp     word [hero_y], HERO_START_Y
        jae     .on_ground
        cmp     word [hero_x], FLAG_SNAP_X + 16
        jb      .on_ground
        mov     word [hero_y], HERO_START_Y
.on_ground:
        cmp     word [state_timer], WIN_WALK_FRAMES
        jb      .draw
        SET_STATE STATE_COMPLETE
        jmp     .done
.draw:
        call    DrawWorld
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

StateComplete:
        push    ax

        cmp     byte [key_edge + KEY_ENTER], 0
        je      .draw
        SET_STATE STATE_TITLE
        jmp     .done
.draw:
        xor     ax, ax
        push    ax
        call    ClearFrameBuffer
        FILL_RECT 14, 14, 292, 172, COLOR_COIN
        FILL_RECT 17, 17, 286, 166, COLOR_HUD
        DRAW_TEXT 70, 28, s_complete, COLOR_COIN, 2
        DRAW_TEXT 30, 60, s_score, COLOR_TEXT, 2
        DRAW_TEXT 30, 82, s_coins, COLOR_TEXT, 2
        DRAW_TEXT 30, 104, s_time_left, COLOR_TEXT, 2
        DRAW_TEXT 30, 126, s_time_bonus, COLOR_TEXT, 2
        DRAW_TEXT 30, 148, s_final, COLOR_COIN, 2

        DRAW_VALUE 200, 60, [complete_score_lo], [complete_score_hi], 6, COLOR_TEXT, 2
        DRAW_TEXT 200, 82, s_x, COLOR_TEXT, 2
        mov     al, [coins]
        xor     ah, ah
        mov     [scratch_word], ax
        DRAW_VALUE 212, 82, [scratch_word], 0, 2, COLOR_TEXT, 2
        DRAW_VALUE 200, 104, [time_left], 0, 3, COLOR_TEXT, 2
        DRAW_TEXT 244, 104, s_x50, COLOR_TEXT, 2
        DRAW_TEXT 200, 126, s_plus, COLOR_TEXT, 2
        DRAW_VALUE 218, 126, [complete_bonus], 0, 5, COLOR_TEXT, 2
        DRAW_VALUE 200, 148, [score_lo], [score_hi], 6, COLOR_COIN, 2
        DRAW_TEXT 92, 172, s_press_enter, COLOR_PIPE, 1
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

StateGameOver:
        push    ax

        cmp     byte [key_edge + KEY_ENTER], 0
        je      .draw
        SET_STATE STATE_TITLE
        jmp     .done
.draw:
        xor     ax, ax
        push    ax
        call    ClearFrameBuffer
        FILL_RECT 30, 30, 260, 140, COLOR_BRICK
        FILL_RECT 33, 33, 254, 134, COLOR_HUD
        DRAW_TEXT 52, 56, s_game_over, COLOR_HERO, 4
        DRAW_TEXT 40, 104, s_final_colon, COLOR_TEXT, 2
        DRAW_VALUE 190, 104, [score_lo], [score_hi], 6, COLOR_TEXT, 2
        DRAW_TEXT 70, 130, s_coins_colon, COLOR_COIN, 1
        mov     al, [coins]
        xor     ah, ah
        mov     [scratch_word], ax
        DRAW_VALUE 112, 130, [scratch_word], 0, 2, COLOR_COIN, 1
        DRAW_TEXT 170, 130, s_time_colon, COLOR_COIN, 1
        DRAW_VALUE 200, 130, [time_left], 0, 3, COLOR_COIN, 1
        DRAW_TEXT 85, 150, s_enter_title, COLOR_PIPE, 1
        call    CopyFrameToScreen
.done:
        pop     ax
        ret

RunGame:
        push    ax
        push    bx

        SET_STATE STATE_TITLE
.loop:
        call    WaitTick
        call    UpdateKeyEdges
        mov     bl, [game_state]
        cmp     bl, STATE_EXIT
        je      .done
        xor     bh, bh
        shl     bx, 1
        call    word [state_handlers + bx]
        jmp     .loop
.done:
        pop     bx
        pop     ax
        ret

; ============================================================
; MODULE 15: Level map, sprite bitmaps, font, strings and state data
; Description:
;   Stores the 60x12 level layout (`level_map_orig` and working
;   `level_map`), hero/enemy/item/tile/backdrop/castle 256-colour
;   bitmaps, sprite/scenery lookup tables, interrupt/clock
;   variables, enemy spawn definitions, stomp/flag scoring
;   tables, 5x7 font bitmap, HUD/menu strings, state jump table,
;   and runtime entity/score/input state buffers.
; ============================================================

draw_seg            dw VIDEO_SEG

level_map_orig:
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,4,0,0,0,2,3,2,3,2,0,0,0,0,0,0,0,0,0,0,0
                    db 0,0,0,3,0,0,0,0,0,0,0,0,0,0,2,2,4,2,2,0,0,0,0,10,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,11,11,11,11,0,0,0,0,0
                    db 0,0,0,0,0,0,6,7,0,0,11,11,11,0,0,0,0,0,0,0,0,0,10,10,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6,7
                    db 0,11,11,11,0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,0,10,10,10,0,0,12,0,0,0
                    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,9
                    db 0,0,0,0,0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,10,10,10,10,0,0,10,0,0,0
                    db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,1,1,1,1,1,1
                    db 1,1,1,1,1,1,1,1,1,1,0,0,0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
                    db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,1,1,1,1,1,1
                    db 1,1,1,1,1,1,1,1,1,1,0,0,0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1

level_map           times MAP_COLS * MAP_ROWS db 0

tile_colour         db COLOR_SKY, COLOR_GROUND, COLOR_BRICK, COLOR_COIN
                    db COLOR_COIN, COLOR_EMPTY, COLOR_PIPE, COLOR_PIPE
                    db COLOR_PIPE, COLOR_PIPE, COLOR_STAIR, COLOR_COIN
                    db COLOR_TEXT

spr_small_stand:
                    db 16, 16
                    db      0,0,0,0,0,4,4,4,4,4,0,0,0,0,0,0
                    db      0,0,0,0,4,4,4,4,4,4,4,4,4,0,0,0
                    db      0,0,0,0,6,6,6,12,12,6,12,0,0,0,0,0
                    db      0,0,0,6,12,6,12,12,12,6,12,12,12,0,0,0
                    db      0,0,0,6,12,6,6,12,12,12,6,12,12,12,0,0
                    db      0,0,0,6,6,12,12,12,12,6,6,6,6,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,12,0,0,0,0
                    db      0,0,0,0,4,4,1,4,4,4,0,0,0,0,0,0
                    db      0,0,0,4,4,4,1,4,4,1,4,4,4,0,0,0
                    db      0,0,4,4,4,4,1,1,1,1,4,4,4,4,0,0
                    db      0,0,12,12,4,1,14,1,1,14,1,4,12,12,0,0
                    db      0,0,12,12,12,1,1,1,1,1,1,12,12,12,0,0
                    db      0,0,0,12,1,1,1,1,1,1,1,1,12,0,0,0
                    db      0,0,0,0,1,1,1,0,0,1,1,1,0,0,0,0
                    db      0,0,0,6,6,6,0,0,0,0,6,6,6,0,0,0
                    db      0,0,6,6,6,6,0,0,0,0,6,6,6,6,0,0

spr_small_run:
                    db 16, 16
                    db      0,0,0,0,0,4,4,4,4,4,0,0,0,0,0,0
                    db      0,0,0,0,4,4,4,4,4,4,4,4,4,0,0,0
                    db      0,0,0,0,6,6,6,12,12,6,12,0,0,0,0,0
                    db      0,0,0,6,12,6,12,12,12,6,12,12,12,0,0,0
                    db      0,0,0,6,12,6,6,12,12,12,6,12,12,12,0,0
                    db      0,0,0,6,6,12,12,12,12,6,6,6,6,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,12,0,0,0,0
                    db      0,0,0,0,4,4,1,4,4,4,0,0,0,0,0,0
                    db      0,0,0,4,4,4,1,4,4,1,4,4,4,0,0,0
                    db      0,0,4,4,4,4,1,1,1,1,4,4,4,4,0,0
                    db      0,0,12,12,4,1,14,1,1,14,1,4,12,12,0,0
                    db      0,0,12,12,12,1,1,1,1,1,1,12,12,12,0,0
                    db      0,0,0,12,1,1,1,1,1,1,1,1,12,0,0,0
                    db      0,0,0,1,1,1,1,0,0,1,1,1,0,0,0,0
                    db      0,0,6,6,6,6,0,0,0,0,1,1,1,0,0,0
                    db      0,0,6,6,6,0,0,0,0,0,6,6,6,6,0,0

spr_small_jump:
                    db 16, 16
                    db      0,0,0,0,0,4,4,4,4,4,0,0,0,0,0,0
                    db      0,0,0,0,4,4,4,4,4,4,4,4,0,0,0,0
                    db      0,0,0,0,6,6,6,12,12,6,12,0,0,0,0,0
                    db      0,0,0,6,12,6,12,12,12,6,12,12,0,0,0,0
                    db      0,0,0,6,12,6,6,12,12,6,12,12,12,0,0,0
                    db      0,0,0,6,6,12,12,12,12,6,6,6,6,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,12,0,0,0,0
                    db      0,0,0,0,4,4,1,4,4,4,0,0,0,0,0,0
                    db      0,0,0,4,4,4,1,4,4,1,4,4,0,0,0,0
                    db      0,0,4,4,4,4,1,1,1,1,4,4,4,0,0,0
                    db      0,0,12,12,4,1,14,1,1,14,1,4,12,12,0,0
                    db      0,0,12,12,12,1,1,1,1,1,1,12,12,12,0,0
                    db      0,0,0,12,1,1,1,1,1,1,1,1,12,0,0,0
                    db      0,0,0,1,1,1,0,0,0,0,1,1,0,0,0,0
                    db      0,0,6,6,6,6,0,0,0,0,1,1,6,6,0,0
                    db      0,0,6,6,6,0,0,0,0,0,6,6,6,6,0,0

spr_super_stand:
                    db 16, 32
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,12,12,6,12,12,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,6,12,12,12,6,6,6,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,0,0,0,0,0,0
                    db      0,0,0,0,0,4,1,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,4,4,1,4,1,4,4,0,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,12,4,1,14,1,14,1,6,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,0,0,1,1,1,1,1,0,0,0,0,0,0
                    db      0,0,0,0,0,1,1,0,1,1,0,0,0,0,0,0
                    db      0,0,0,0,0,1,1,0,1,1,1,0,0,0,0,0
                    db      0,0,0,0,6,6,0,0,0,6,6,0,0,0,0,0
                    db      0,0,0,0,6,6,0,0,0,6,6,0,0,0,0,0
                    db      0,0,0,6,6,6,0,0,0,6,6,6,0,0,0,0

spr_super_run:
                    db 16, 32
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,12,12,6,12,12,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,6,12,12,12,6,6,6,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,0,0,0,0,0,0
                    db      0,0,0,0,0,4,1,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,4,4,1,4,1,4,4,0,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,12,4,1,14,1,14,1,6,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,0,0,1,1,1,1,1,0,0,0,0,0,0
                    db      0,0,0,0,1,1,1,0,0,1,1,1,0,0,0,0
                    db      0,0,0,0,1,1,0,0,0,0,1,1,0,0,0,0
                    db      0,0,0,6,6,6,6,0,0,0,1,1,0,0,0,0
                    db      0,0,0,6,6,6,0,0,0,6,6,6,0,0,0,0
                    db      0,0,0,6,6,0,0,0,0,6,6,6,6,0,0,0

spr_super_jump:
                    db 16, 32
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,6,12,0,0,0,0,0,0
                    db      0,0,0,0,0,6,12,12,6,12,12,0,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,0,6,6,12,12,6,12,12,0,0,0,0
                    db      0,0,0,0,6,12,12,12,6,6,6,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,0,0,0,0,0
                    db      0,0,0,0,0,12,12,12,12,12,12,0,0,0,0,0
                    db      0,0,0,0,0,4,1,4,4,0,0,0,0,0,0,0
                    db      0,0,0,0,4,4,1,4,1,4,4,0,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,4,4,4,1,1,1,4,4,4,0,0,0,0
                    db      0,0,0,12,4,1,14,1,14,1,6,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,12,12,1,1,1,1,1,12,12,0,0,0,0
                    db      0,0,0,0,0,1,1,1,1,1,0,0,0,0,0,0
                    db      0,0,0,0,0,1,1,0,0,1,1,0,0,0,0,0
                    db      0,0,0,0,1,1,0,0,0,1,1,0,0,0,0,0
                    db      0,0,0,6,6,6,0,0,0,0,1,6,6,0,0,0
                    db      0,0,0,6,6,0,0,0,0,0,0,6,6,0,0,0
                    db      0,0,0,6,6,0,0,0,0,0,6,6,6,0,0,0

spr_goomba_walk:
                    db 16, 16
                    db      0,0,0,0,0,0,8,8,8,8,0,0,0,0,0,0
                    db      0,0,0,0,8,8,6,6,6,6,8,8,0,0,0,0
                    db      0,0,0,8,6,6,6,6,6,6,6,6,8,0,0,0
                    db      0,0,8,6,6,6,6,6,6,6,6,6,6,8,0,0
                    db      0,8,6,6,15,15,6,6,6,6,15,15,6,6,8,0
                    db      0,6,6,6,15,8,6,6,6,6,8,15,6,6,6,0
                    db      0,6,6,6,15,8,6,6,6,6,8,15,6,6,6,0
                    db      6,6,6,6,15,15,6,6,6,6,15,15,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,6,6,6,6,6,6,6,6,6,6,6,6,6,6,0
                    db      0,0,0,12,12,12,12,12,12,12,12,12,12,0,0,0
                    db      0,0,12,12,12,15,15,15,15,15,15,12,12,12,0,0
                    db      0,0,8,8,8,12,12,12,12,12,12,8,8,8,0,0
                    db      0,8,8,8,8,8,0,0,0,0,8,8,8,8,8,0
                    db      0,8,8,8,8,8,0,0,0,0,8,8,8,8,8,0
                    db      0,0,8,8,8,0,0,0,0,0,0,8,8,8,0,0

spr_goomba_flat:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,8,6,6,6,6,6,6,6,8,0,0,0,0
                    db      0,8,6,6,12,15,8,6,6,8,15,12,6,8,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,12,12,12,12,12,12,12,12,12,12,12,12,12,12,0
                    db      0,8,8,8,8,8,0,0,0,0,8,8,8,8,8,0

spr_koopa:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,14,14,14,0,0,0,0,0,0,0
                    db      0,0,0,0,0,14,14,14,14,14,0,0,0,0,0,0
                    db      0,0,0,0,0,14,15,8,14,14,0,0,0,0,0,0
                    db      0,0,0,0,0,14,14,14,14,14,0,0,0,0,0,0
                    db      0,0,0,0,0,0,14,14,14,0,0,0,0,0,0,0
                    db      0,0,0,0,2,2,2,2,2,2,2,0,0,0,0,0
                    db      0,0,0,2,2,10,10,2,2,10,10,2,2,0,0,0
                    db      0,0,2,2,10,10,10,2,2,10,10,10,2,2,0,0
                    db      0,0,2,2,2,10,10,2,2,2,10,10,2,2,0,0
                    db      0,0,2,2,2,2,2,2,2,2,2,2,2,2,0,0
                    db      0,0,15,15,2,2,2,2,2,2,2,2,15,15,0,0
                    db      0,0,0,15,15,15,15,15,15,15,15,15,15,0,0,0
                    db      0,0,0,14,14,0,14,14,14,14,0,14,14,0,0,0
                    db      0,0,14,14,14,0,14,14,14,14,0,14,14,14,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_shell:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,2,2,2,2,2,2,2,2,0,0,0,0
                    db      0,0,0,2,10,10,10,2,2,10,10,10,2,0,0,0
                    db      0,0,2,2,10,10,10,10,2,2,10,10,10,2,2,0
                    db      0,0,2,2,2,10,10,10,2,2,2,10,10,2,2,0
                    db      0,0,2,2,2,2,2,2,2,2,2,2,2,2,2,0
                    db      0,0,15,15,10,2,2,2,2,2,2,2,10,15,15,0
                    db      0,15,15,15,15,15,15,15,15,15,15,15,15,15,15,0
                    db      0,15,15,8,8,15,15,15,15,15,15,8,8,15,15,0
                    db      0,0,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      0,0,0,12,15,15,15,15,15,15,15,15,12,0,0,0

spr_mushroom:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,4,4,4,4,0,0,0,0,0,0
                    db      0,0,0,0,4,4,15,15,15,15,4,4,0,0,0,0
                    db      0,0,0,4,15,15,15,15,15,15,15,15,4,0,0,0
                    db      0,0,4,4,15,15,15,4,4,15,15,15,4,4,0,0
                    db      0,4,4,4,15,15,4,4,4,4,15,15,4,4,4,0
                    db      0,4,4,4,4,4,4,4,4,4,4,4,4,4,4,0
                    db      4,4,15,15,4,4,4,4,4,4,4,4,15,15,4,4
                    db      4,15,15,15,15,4,4,4,4,4,4,15,15,15,15,4
                    db      4,15,15,15,15,4,4,4,4,4,4,15,15,15,15,4
                    db      4,4,15,15,4,4,4,4,4,4,4,4,15,15,4,4
                    db      0,12,12,12,12,12,12,12,12,12,12,12,12,12,12,0
                    db      0,0,12,12,8,12,12,12,12,12,12,8,12,12,0,0
                    db      0,0,12,12,8,12,12,12,12,12,12,8,12,12,0,0
                    db      0,0,0,12,12,12,12,12,12,12,12,12,12,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_coin:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,6,6,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,6,14,14,6,0,0,0,0,0,0
                    db      0,0,0,0,0,6,14,14,14,14,6,0,0,0,0,0
                    db      0,0,0,0,0,6,14,12,12,14,6,0,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,6,14,14,12,12,14,14,6,0,0,0,0
                    db      0,0,0,0,0,6,14,12,12,14,6,0,0,0,0,0
                    db      0,0,0,0,0,6,14,14,14,14,6,0,0,0,0,0
                    db      0,0,0,0,0,0,6,14,14,6,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,6,6,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_tile_ground:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      2,10,2,2,10,2,10,2,2,10,2,2,10,2,10,2
                    db      2,2,10,2,2,2,2,10,2,2,10,2,2,2,2,10
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      6,6,6,8,6,6,6,6,6,6,6,6,8,6,6,6
                    db      6,6,6,6,6,6,6,6,8,6,6,6,6,6,6,6
                    db      6,6,6,6,6,8,6,6,6,6,6,6,6,6,8,6
                    db      6,6,6,6,6,6,6,6,6,6,8,6,6,6,6,6
                    db      6,8,6,6,6,6,6,6,6,6,6,6,6,8,6,6
                    db      6,6,6,6,6,6,8,6,6,6,6,6,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,8,6,6,6,6,6,6
                    db      6,6,8,6,6,6,6,6,6,6,6,6,8,6,6,6
                    db      6,6,6,6,6,6,6,8,6,6,6,6,6,6,6,8
                    db      6,6,6,6,8,6,6,6,6,6,6,8,6,6,6,6

spr_tile_brick:
                    db 16, 16
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_tile_qblock:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,14,14,14,14,14,14,14,14,14,14,14,14,14,14,8
                    db      8,14,8,14,14,14,15,15,15,14,14,14,14,8,14,8
                    db      8,14,14,14,14,15,14,14,14,15,14,14,14,14,14,8
                    db      8,14,14,14,14,15,14,14,14,15,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,14,15,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,15,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,15,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,15,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,14,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,15,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,15,14,14,14,14,14,14,14,8
                    db      8,14,14,14,14,14,14,14,14,14,14,14,14,14,14,8
                    db      8,14,8,14,14,14,14,14,14,14,14,14,14,8,14,8
                    db      8,14,14,14,14,14,14,14,14,14,14,14,14,14,14,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_tile_empty:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,8,6,6,6,6,6,6,6,6,6,6,8,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,6,8,6,6,6,6,6,6,6,6,6,6,8,6,8
                    db      8,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_tile_pipe_tl:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,10,10,10,10,10,10,10,10,10,10,10,10,10,10,2
                    db      8,10,10,10,10,10,10,10,10,10,10,10,10,10,10,2
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2

spr_tile_pipe_tr:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      2,10,10,10,10,10,10,10,10,10,10,10,10,10,10,8
                    db      2,10,10,10,10,10,10,10,10,10,10,10,10,10,10,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0

spr_tile_pipe_bl:
                    db 16, 16
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2
                    db      0,0,8,10,10,10,2,2,2,2,2,2,2,2,2,2

spr_tile_pipe_br:
                    db 16, 16
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,10,10,10,8,0,0

spr_tile_stair:
                    db 16, 16
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,15,15,15,15,15,15,15,15,15,15,15,15,15,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,15,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,7,7,7,7,7,7,7,7,7,7,7,7,7,7,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_tile_flag:
                    db 16, 16
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0

spr_tile_flag_top:
                    db 16, 16
                    db      0,0,0,0,0,0,0,2,2,2,0,0,0,0,0,0
                    db      0,0,0,0,0,0,2,10,10,2,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,2,2,2,0,0,0,0,0,0
                    db      15,15,15,15,15,15,15,8,2,8,0,0,0,0,0,0
                    db      15,15,15,15,15,15,8,8,2,8,0,0,0,0,0,0
                    db      0,15,15,15,15,8,0,8,2,8,0,0,0,0,0,0
                    db      0,0,15,15,8,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,8,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,8,2,8,0,0,0,0,0,0

spr_cloud_left:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,15,15
                    db      0,0,0,0,0,0,0,0,0,0,0,0,15,15,15,15
                    db      0,0,0,0,0,0,0,0,0,0,0,15,15,15,15,15
                    db      0,0,0,0,0,15,15,15,15,15,15,15,15,15,15,15
                    db      0,0,0,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      0,0,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      0,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      0,15,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      0,0,15,15,15,15,15,15,15,15,15,15,0,0,0,0
                    db      0,0,0,0,15,15,15,15,15,15,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_cloud_mid:
                    db 16, 16
                    db      0,0,15,15,15,15,15,15,15,15,15,15,0,0,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
                    db      0,15,15,15,15,15,15,15,15,15,15,15,15,0,0,0
                    db      0,0,15,15,15,15,15,15,15,15,15,15,0,0,0,0
                    db      0,0,0,0,15,15,15,15,15,15,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_cloud_right:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      15,15,15,15,15,0,0,0,0,0,0,0,0,0,0,0
                    db      15,15,15,15,15,15,15,0,0,0,0,0,0,0,0,0
                    db      15,15,15,15,15,15,15,15,15,0,0,0,0,0,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,0,0,0,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,0,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      15,15,15,15,15,15,15,15,15,15,15,15,15,15,0,0
                    db      0,15,15,15,15,15,15,15,15,15,15,15,15,0,0,0
                    db      0,0,15,15,15,15,15,15,15,15,15,15,0,0,0,0
                    db      0,0,0,0,15,15,15,15,15,15,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_bush_left:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,8
                    db      0,0,0,0,0,0,0,0,0,0,0,0,8,8,2,2
                    db      0,0,0,0,0,0,0,0,0,0,0,8,2,2,2,2
                    db      0,0,0,0,0,8,8,8,8,8,8,2,2,2,2,2
                    db      0,0,0,8,8,2,2,2,2,2,2,8,2,2,2,2
                    db      0,0,8,2,2,2,2,2,2,2,2,2,8,2,2,2
                    db      0,8,2,2,2,2,2,2,2,2,2,2,2,8,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,8,8
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_bush_mid:
                    db 16, 16
                    db      0,0,8,8,8,8,8,8,8,8,8,8,0,0,0,0
                    db      8,2,2,2,2,2,2,2,2,2,2,2,8,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,8
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,8
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,8,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,8,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,8,8,2,2,2
                    db      8,8,8,8,8,8,8,8,8,8,8,8,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_bush_right:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      8,8,8,8,8,0,0,0,0,0,0,0,0,0,0,0
                    db      2,2,2,2,2,8,8,0,0,0,0,0,0,0,0,0
                    db      2,2,2,2,2,2,2,8,8,0,0,0,0,0,0,0
                    db      2,2,2,2,2,2,2,2,2,8,8,0,0,0,0,0
                    db      2,2,2,2,2,2,2,2,2,2,2,8,8,0,0,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,8,0,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,0
                    db      2,2,2,2,2,2,2,2,2,2,2,2,2,2,8,0
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8

spr_castle_tl:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,8,8,8,8,0,0,0,0,0,8,8,8,8,0
                    db      0,0,8,6,6,8,0,0,0,0,0,8,6,6,8,0
                    db      0,0,8,6,6,8,0,0,0,0,0,8,6,6,8,0
                    db      0,0,8,6,6,8,0,0,0,0,0,8,6,6,8,0
                    db      0,0,8,6,6,8,0,0,0,0,0,8,6,6,8,0
                    db      0,0,8,6,6,8,0,0,0,0,0,8,6,6,8,0
                    db      0,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      0,8,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,8,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,8,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,8,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      0,8,6,6,6,6,6,6,6,6,6,6,6,6,6,6

spr_castle_tm:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,8,8,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,6,6,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,6,6,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,6,6,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,6,6,8,0,0,0,0,0,0
                    db      0,0,0,0,0,0,8,6,6,8,0,0,0,0,0,0
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6

spr_castle_tr:
                    db 16, 16
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
                    db      0,8,8,8,8,0,0,0,0,0,8,8,8,8,0,0
                    db      0,8,6,6,8,0,0,0,0,0,8,6,6,8,0,0
                    db      0,8,6,6,8,0,0,0,0,0,8,6,6,8,0,0
                    db      0,8,6,6,8,0,0,0,0,0,8,6,6,8,0,0
                    db      0,8,6,6,8,0,0,0,0,0,8,6,6,8,0,0
                    db      0,8,6,6,8,0,0,0,0,0,8,6,6,8,0,0
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,0
                    db      6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,0

spr_castle_door_top:
                    db 16, 16
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,6,6,6,6,6,6,8,8,6,6,6,6,6,6,8
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
                    db      6,6,6,8,8,6,8,8,8,8,6,8,8,6,6,6
                    db      8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
                    db      8,6,6,6,8,8,8,8,8,8,8,8,6,6,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8

spr_castle_door_bot:
                    db 16, 16
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,6,8,0,0,0,0,0,0,0,0,0,0,8,6,8
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      6,6,8,0,0,0,0,0,0,0,0,0,0,8,6,6
                    db      8,8,8,0,0,0,0,0,0,0,0,0,0,8,8,8

tile_sprites        dw 0
                    dw spr_tile_ground
                    dw spr_tile_brick
                    dw spr_tile_qblock
                    dw spr_tile_qblock
                    dw spr_tile_empty
                    dw spr_tile_pipe_tl
                    dw spr_tile_pipe_tr
                    dw spr_tile_pipe_bl
                    dw spr_tile_pipe_br
                    dw spr_tile_stair
                    dw spr_coin
                    dw spr_tile_flag

backdrop_clouds     dw 32, 24
                    dw 192, 40
                    dw 416, 24
                    dw 608, 40
                    dw 784, 24

backdrop_bushes     dw 32
                    dw 304
                    dw 512
                    dw 688

castle_tiles        dw spr_castle_tl, spr_castle_tm, spr_castle_tr
                    dw spr_tile_brick, spr_castle_door_top, spr_tile_brick
                    dw spr_tile_brick, spr_castle_door_bot, spr_tile_brick

old_kbd_off         dw 0
old_kbd_seg         dw 0
kbd_installed       db 0

old_timer_off       dw 0
old_timer_seg       dw 0
timer_installed     db 0
bios_acc            dw 0
last_tick           dw 0
clock_last_tick     dw 0
clock_acc           dw 0
clock_frozen        db 0

hero_sprites        dw spr_small_stand, spr_small_run, spr_small_jump
                    dw spr_super_stand, spr_super_run, spr_super_jump

enemy_start         db ENEMY_GOOMBA
                    dw 192
                    db ENEMY_GOOMBA
                    dw 400
                    db ENEMY_KOOPA
                    dw 496
                    db ENEMY_GOOMBA
                    dw 544
                    db ENEMY_KOOPA
                    dw 608
                    db ENEMY_GOOMBA
                    dw 752

stomp_points        dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000

mushroom_table      times MAX_MUSHROOMS * MUSHROOM_SIZE db 0
pop_table           times MAX_POPS * POP_SIZE db 0

font_5x7:
                    db  0, 0, 0, 0, 0, 0, 0
                    db  4, 4, 4, 4, 4, 0, 4
                    db  0, 0, 0, 0, 0, 0, 0
                    db 10,10,31,10,31,10,10
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 4, 4,31, 4, 4, 0
                    db  0, 0, 0, 0, 0, 4, 8
                    db  0, 0, 0,31, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 4
                    db  0, 0, 0, 0, 0, 0, 0
                    db 14,17,19,21,25,17,14
                    db  4,12, 4, 4, 4, 4,14
                    db 14,17, 1, 2, 4, 8,31
                    db 14,17, 1, 6, 1,17,14
                    db  2, 6,10,18,31, 2, 2
                    db 31,16,30, 1, 1,17,14
                    db  6, 8,16,30,17,17,14
                    db 31, 1, 2, 4, 8, 8, 8
                    db 14,17,17,14,17,17,14
                    db 14,17,17,15, 1, 2,12
                    db  0, 0, 4, 0, 4, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0,31, 0,31, 0, 0
                    db 16, 8, 4, 2, 4, 8,16
                    db  0, 0, 0, 0, 0, 0, 0
                    db  0, 0, 0, 0, 0, 0, 0
                    db 14,17,17,31,17,17,17
                    db 30,17,17,30,17,17,30
                    db 14,17,16,16,16,17,14
                    db 30,17,17,17,17,17,30
                    db 31,16,16,30,16,16,31
                    db 31,16,16,30,16,16,16
                    db 14,17,16,23,17,17,14
                    db 17,17,17,31,17,17,17
                    db 14, 4, 4, 4, 4, 4,14
                    db  7, 2, 2, 2, 2,18,12
                    db 17,18,20,24,20,18,17
                    db 16,16,16,16,16,16,31
                    db 17,27,21,21,17,17,17
                    db 17,25,21,19,17,17,17
                    db 14,17,17,17,17,17,14
                    db 30,17,17,30,16,16,16
                    db 14,17,17,17,21,18,13
                    db 30,17,17,30,20,18,17
                    db 15,16,16,14, 1, 1,30
                    db 31, 4, 4, 4, 4, 4, 4
                    db 17,17,17,17,17,17,14
                    db 17,17,17,17,17,10, 4
                    db 17,17,17,21,21,27,17
                    db 17,17,10, 4,10,17,17
                    db 17,17,10, 4, 4, 4, 4
                    db 31, 1, 2, 4, 8,16,31

heart_rows          db 36h, 7Fh, 7Fh, 3Eh, 1Ch, 08h

flag_points         dw 5000, 5000, 2000, 800, 400, 400, 100

s_score             db 'SCORE', 0
s_coins             db 'COINS', 0
s_world             db 'WORLD', 0
s_time              db 'TIME', 0
s_lives             db 'LIVES', 0
s_health            db 'HEALTH', 0
s_x                 db 'X', 0
s_world_value       db '1-1', 0

state_handlers      dw StateTitle, StatePlaying, StatePaused, StateDying
                    dw StateLifeLost, StateWin, StateComplete, StateGameOver

state_timer         dw 0
menu_choice         db 0
win_phase           db 0
complete_score_lo   dw 0
complete_score_hi   dw 0
complete_bonus      dw 0
scratch_word        dw 0
key_prev            times 128 db 0
key_edge            times 128 db 0

s_title             db 'SUPER MARIO', 0
s_engine            db 'E N G I N E', 0
s_start_on          db '> START GAME', 0
s_start_off         db '  START GAME', 0
s_exit_on           db '> EXIT', 0
s_exit_off          db '  EXIT', 0
s_team_1            db 'SANIA IRSHAD', 0
s_team_2            db 'ALIZA SAEED', 0
s_paused            db 'PAUSED', 0
s_resume            db 'PRESS P TO RESUME', 0
s_world_title       db 'WORLD 1-1', 0
s_lives_left        db 'LIVES LEFT', 0
s_complete          db 'LEVEL COMPLETE!', 0
s_time_left         db 'TIME LEFT', 0
s_time_bonus        db 'TIME BONUS', 0
s_final             db 'FINAL SCORE', 0
s_x50               db 'X 50', 0
s_plus              db '+', 0
s_press_enter       db 'PRESS ENTER TO CONTINUE', 0
s_game_over         db 'GAME OVER', 0
s_final_colon       db 'FINAL SCORE:', 0
s_coins_colon       db 'COINS:', 0
s_time_colon        db 'TIME:', 0
s_enter_title       db 'PRESS ENTER FOR THE TITLE', 0
msg_no_memory       db 'Not enough memory for the frame buffer.', 13, 10, '$'

hero_x              dw HERO_START_X
hero_x_frac         db 0
hero_y              dw HERO_START_Y
hero_y_frac         db 0
hero_vx             dw 0
hero_vy             dw 0
hero_facing         db 1
on_ground           db 0
form                db 0
hp                  db 1
invuln_timer        dw 0
stomp_chain         db 0
hero_pose           db 0
hero_prev_y         dw HERO_START_Y
head_hit            db 0
head_hit_col        db 0
head_hit_row        db 0
hero_flag_hit       db 0
hero_flag_row       db 0
hero_pit            db 0
hero_dead           db 0
jump_prev           db 0

enemy_count         db 0
enemy_table         times MAX_ENEMIES * ENEMY_SIZE db 0

score_lo            dw 0
score_hi            dw 0
coins               db 0
lives               db START_LIVES

tick_count          dw 0
time_left           dw LEVEL_TIME
camera_x            dw 0
game_state          db STATE_TITLE

key_state           times 128 db 0