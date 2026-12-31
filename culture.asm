// Culture: 128 slime mould cells grow on a microscope slide. Each one looks
// ahead, left and right, turns to the strongest trail, steps, and leaves its own.
// How sharply they turn changes over time, so the network never settles.
// Keys drop cells on the slide at the place the key has on the keyboard,
// space scatters the colony.
// A needle falls through the culture and plays a note on every vein it touches.
//
// Commodore 64. Fits in 1024 bytes. After culture.s, a 446 byte PC boot sector.
//
// The slide is a multicolour bitmap of 160 x 100 square pixels: every pixel is
// two bitmap rows. A pixel holds a trail strength of 0 to 3. There is no blur:
// a cell reads a whole bitmap byte, four pixels, when it looks.
// All tables are made at the start. The sine is a parabola.

.const N      = 128      // cells: 128, or 256 without the asl at the headings
.const JITTER = 15       // random wobble, a mask
.const HALF   = 7
.const BIAS   = 16       // tables start this far before the slide ...
.const SENSE  = 8        // ... because cells look this far ahead, in pixels
.const W      = 160
.const H      = 100

.const SCREEN = $0400
.const SPRITE = $0e00
.const ZERO   = $1d00    // empty: above the slide, the slide, below it, two tables
.const BITMAP = $2000
.const weight = $4200    // bitmap byte -> strength of its four pixels together
.const faded  = $4300    // bitmap byte -> one step weaker
.const xl     = $4400    // cells: x and y (8.8 fixed point), heading
.const xh     = $4500
.const yl     = $4600
.const yh     = $4700
.const hd     = $4800
.const sd     = $4900    // heading -> how far to look, + BIAS; 2 1/4 turns
.const mvlo   = $4c00    // heading -> step, 16 bits; 1 1/4 turns
.const mvhi   = $4e00
.const ylo    = $5000    // y + BIAS -> address of the bitmap row, - 32
.const yhi    = $5100
.const xlo    = $5200    // x + BIAS -> offset of the bitmap byte, + 32
.const xhi    = $5300
.const pix    = $5400    // x + BIAS -> bits of the pixel
.const usin   = $5500    // 128 + 126 * "sine"
.const FADE   = $5600    // code: fade one byte in each of the 32 pages

.label cur   = $02       // cell in work
.label zx    = $03
.label zy    = $04
.label zh    = $05
.label w0    = $06       // trail ahead, left
.label wl    = $07
.label ptr   = $08
.label turn  = $0a
.label steps = $0b
.label nx    = $0c       // needle
.label nrow  = $0d
.label np    = $0e
.label kx    = $10
.label ky    = $11
.label vlo   = $12       // to make the tables
.label vhi   = $13
.label dlo   = $14
.label dhi   = $15
.label alo   = $16
.label ahi   = $17
.label pair  = $18
.label rest  = $19
.label page  = $1a
.label phase = $1b

* = $0801
    .word basic_end, 2026
    .byte $9e
    .text "2061"
    .byte 0
basic_end:
    .word 0

start:
    sei
    // a stained slide: white, pink, violet, indigo. All cells in one drop.
    ldx #0
!:  lda #$a4
    sta SCREEN,x
    sta SCREEN+$100,x
    sta SCREEN+$200,x
    sta SCREEN+$300,x
    lda #6
    sta $d800,x
    sta $d900,x
    sta $da00,x
    sta $db00,x
    lda #W/2
    sta xh,x
    lda #H/2
    sta yh,x
    txa
    asl
    sta hd,x                // headings: all around
    lda #0
    sta $d400,x
    sta SPRITE,x
    sta $d027               // a black needle
    inx
    bne !-

    stx ptr
    stx turn
    lda #>ZERO
    sta ptr+1
    txa
    tay
    ldx #(faded+$100-ZERO)/256
!:  sta (ptr),y
    iny
    bne !-
    inc ptr+1
    dex
    bne !-

    // half a wave is a parabola: add a number that gets smaller
    lda #$e9
    sta $d406               // the voice of the needle: hold, then fade
    sta $d40f               // the third voice is the dice
    sta dlo
    lda #3
    sta dhi
    lda #$80
    sta $d412
    sta vhi
!:  lda vhi
    sta usin,x
    eor #$ff
    sta usin+128,x
    clc
    lda vlo
    adc dlo
    sta vlo
    lda vhi
    adc dhi
    sta vhi
    lda dlo
    sbc #15                 // 16: the carry is clear
    sta dlo
    bcs !+
    dec dhi
!:  inx
    bpl !--

    ldx #0
!:  lda usin,x
    asl
    sta mvlo,x
    sta mvlo+$100,x
    lda #$ff
    adc #0
    sta mvhi,x
    sta mvhi+$100,x
    lda usin,x
    lsr
    lsr
    lsr
    lsr
    adc #BIAS-SENSE         // rounds
    sta sd,x
    sta sd+$100,x
    sta sd+$200,x
    inx
    bne !-

    lda #<(BITMAP-32-BIAS/4*320)
    sta alo
    lda #>(BITMAP-32-BIAS/4*320)
    sta ahi
tables:
    txa
    and #3
    sta pair
    tay
    lda bits,y
    sta pix,x
    txa
    lsr
    lsr
    tay                     // the other three pixels: done before
    lda pair
    clc
    adc weight,y
    sta weight,x
    lda faded,y
    asl
    asl
    sta rest
    lda pair
    beq !+
    sbc #0                  // 1: the carry is clear
!:  ora rest
    sta faded,x
    txa
    and #$fc
    asl
    sta xlo,x
    lda #0
    rol
    sta xhi,x
    lda alo
    sta ylo,x
    lda ahi
    sta yhi,x
    inc alo                 // a pixel is two rows
    inc alo
    inx
    txa
    and #3
    bne tables
    clc                     // four pixels down: the next row of 8 x 8 cells
    lda alo
    adc #<(320-8)
    sta alo
    bcc !+
    inc ahi
!:  inc ahi
    txa
    bne tables

    // 32 times the same code, one for each page of the bitmap
    lda #>FADE
    sta ptr+1
    lda #>BITMAP
    sta page
    ldy #0
!:  ldx #10
!:  lda fade1,x
    cmp #>BITMAP
    bne !+
    lda page
!:  sta (ptr),y
    iny
    bne !+
    inc ptr+1
!:  dex
    bpl !---
    inc page
    bit page
    bvc !----
    lda #$60                // rts
    sta (ptr),y

    ldx #27                 // the needle is a sprite
    lda #$c0
!:  sta SPRITE,x
    dex
    dex
    dex
    bpl !-
    lda #SPRITE/64
    sta SCREEN+$3f8
    lda #1
    sta $d015
    sta $d021
    lda #$8f
    sta $d418
    sta $d020
    lda #$18
    sta $d016
    sta $d018
    lda #$3b
    sta $d011
    lda #<irq
    sta $0314
    lda #>irq
    sta $0315
    lda $cb                 // return may still be down
    sta lastkey+1
    cli

step:
    // how sharply they turn: 0 to 63 of 256, a sawtooth
    inc steps
    lda steps
    and #7
    bne !+
    inc turn
!:  lda turn
    and #63
    tax
    stx lookl_y+1
    ora #64
    sta lookl_x+1
    txa
    sec
    sbc #HALF
    sta turn_l+1
    txa
    eor #$ff
    clc
    adc #1
    sta lookr_y+1
    clc
    adc #64
    sta lookr_x+1
    txa
    eor #$ff
    sec
    sbc #HALF-1
    sta turn_r+1

    lda #N&255
    sta cur
cell:
    ldx cur
    lda yh,x
    sta zy
    ldy hd,x
    sty zh
    lda xh,x
    sta zx
    clc                     // stays clear in the three looks: no sum passes 255

    adc sd+64,y             // look ahead
    tax
    lda zy
    adc sd,y
    tay
    lda ylo,y
    sta ptr
    lda yhi,y
    adc xhi,x
    sta ptr+1
    ldy xlo,x
    lda (ptr),y
    tax
    lda weight,x
    sta w0

    ldy zh                  // look left
    lda zx
lookl_x:
    adc sd+64,y
    tax
    lda zy
lookl_y:
    adc sd,y
    tay
    lda ylo,y
    sta ptr
    lda yhi,y
    adc xhi,x
    sta ptr+1
    ldy xlo,x
    lda (ptr),y
    tax
    lda weight,x
    sta wl

    ldy zh                  // look right
    lda zx
lookr_x:
    adc sd+256+64,y
    tax
    lda zy
lookr_y:
    adc sd,y
    tay
    lda ylo,y
    sta ptr
    lda yhi,y
    adc xhi,x
    sta ptr+1
    ldy xlo,x
    lda (ptr),y
    tax
    lda weight,x            // a = trail to the right

    ldx w0
    cpx wl
    bcs ahead_or_right
    cmp wl
    bcc turn_l
    bne turn_r
    bit $d41b               // left and right the same: throw the dice
    bpl turn_l
    bmi turn_r
ahead_or_right:
    cmp w0
    beq straight
    bcs turn_r
straight:
    lda #256-HALF
    bne turned
turn_r:
    lda #0
    .byte $2c
turn_l:
    lda #0
turned:
    clc
    adc zh
    sta zh
    lda $d41b
    and #JITTER
    adc zh                  // the carry is part of the wobble
    tay
    ldx cur
    sta hd,x

    clc                     // step
    lda xl,x
    adc mvlo+64,y
    sta xl,x
    lda zx
    adc mvhi+64,y
    cmp #W
    bcs wrap_x
moved_x:
    sta xh,x
    sta zx
    lda yl,x
    adc mvlo,y
    sta yl,x
    lda zy
    adc mvhi,y
    cmp #H
    bcs wrap_y
moved_y:
    sta yh,x

    tay                     // leave a trail: both rows of the pixel
    ldx zx
    lda ylo+BIAS,y
    sta ptr
    lda yhi+BIAS,y
    adc xhi+BIAS,x
    sta ptr+1
    ldy xlo+BIAS,x
    lda (ptr),y
    ora pix+BIAS,x
    sta (ptr),y
    iny
    lda (ptr),y
    ora pix+BIAS,x
    sta (ptr),y

    dec cur
    beq swept
    jmp cell

wrap_x:
    beq !+
    lda #W-1
    .byte $2c
!:  lda #0
    clc
    bcc moved_x
wrap_y:
    beq !+
    lda #H-1
    .byte $2c
!:  lda #0
    clc
    bcc moved_y

swept:
    lda phase               // one byte in 32 loses a step of strength,
    adc #13                 // each in its turn; the carry is clear
    sta phase
    and #31
    tay
    clc
!:  jsr FADE
    tya
    adc #32
    tay
    bcc !-

    lda $cb                 // the key that is down
lastkey:
    cmp #0
    beq no_key
    sta lastkey+1
    cmp #$40
    beq no_key
    cmp #60
    bne drop
    lda #0                  // space: walk straight on
    sta turn
    beq no_key
drop:
    tax
    lda keys,x
    tay
    and #$fc
    sta kx
    tya
    and #3
    tay
    lda keyrow,y
    sta ky
    clc
!:  lda kx                  // a row of keys has its own quarter of the cells
    sta xh,y
    lda ky
    sta yh,y
    tya
    adc #4
    tay
    bcc !-
no_key:
    jmp step

// 60 times per second
irq:
    ldy nrow                // the needle falls one pixel
    iny
    cpy #H
    bcc !+
    lda $d41b               // a new drop, in a column on the slide
    cmp #W
    bcs !+
    sta nx
    ldy #0
!:  sty nrow
    tya
    asl
    adc #42                 // the tip is the last of its 10 lines
    sta $d001
    lda nx
    adc #12
    asl
    sta $d000
    rol $d010
    clc
    ldx nx
    lda ylo+BIAS,y
    sta np
    lda yhi+BIAS,y
    adc xhi+BIAS,x
    sta np+1
    ldy xlo+BIAS,x
    lda (np),y
    and pix+BIAS,x
    and #$aa                // strength 2 or 3
    beq !+
    lda nrow
    lsr
    lsr
    lsr
    tay
    lda notes,y
    sta $d401
    lda #$11
    .byte $2c
!:  lda #$10
    sta $d404
    jmp $ea31

// The fade code, last byte first. The 6 is a jump over the rest.
fade1:
    .byte >BITMAP, 0, $99   // sta bitmap,y
    .byte >faded, <faded, $bd // lda faded,x
    .byte 6, $f0            // beq
    .byte >BITMAP, 0, $be   // ldx bitmap,y

bits:
    .byte $c0, $30, $0c, $03

// A pentatonic scale in whole numbers, high to low: 5/3, 3/2, 5/4, 9/8, 1
notes:
    .byte 120, 108, 96, 80, 72, 60, 54, 48, 40, 36, 30, 27, 24

keyrow:
    .fill 4, (i + 0.5) * H / 4

// Where a key is on the keyboard, by its place in the matrix: x, and the row.
// The ten columns from 1 to 0 fill the slide; keys beside them wrap around.
.var krows = List().add(
    List().add(57, 56, 59, 8, 11, 16, 19, 24, 27, 32, 35, 40, 43, 48, 51, 0, 4),
    List().add(58, 62, 9, 14, 17, 22, 25, 30, 33, 38, 41, 46, 49, 54, 5),
    List().add(63, 64, 10, 13, 18, 21, 26, 29, 34, 37, 42, 45, 50, 53, 1, 6),
    List().add(61, 15, 12, 23, 20, 31, 28, 39, 36, 47, 44, 55, 52, 7, 2, 3))
.var kfirst = List().add(1, 1, 2, 2)    // where 1, Q, A and Z are in their rows
.var kpos = List()
.for (var i = 0; i < 64; i++) {
    .eval kpos.add(W / 2)
}
.for (var r = 0; r < 4; r++) {
    .for (var c = 0; c < krows.get(r).size(); c++) {
        .var code = krows.get(r).get(c)
        .if (code < 64) {
            .eval kpos.set(code, mod(c - kfirst.get(r) + 10, 10) * W / 10 + W / 20 + r)
        }
    }
}
keys:
    .fill 64, kpos.get(i)
