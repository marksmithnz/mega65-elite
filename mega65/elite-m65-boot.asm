\ ******************************************************************************
\
\ ELITE FOR THE MEGA65: start-up code
\
\ This is a BASIC 65 program. It turns the MEGA65 into something much like a fast C64
\ with no ROMs, and unpacks the game. The three packed parts follow it in memory.
\
\ ******************************************************************************

 INCLUDE "1-source-files/main-sources/elite-boot-sizes.asm"

 ENTRY = $7596          \ The entry point in elite-loader.asm
 S% = $1D22             \ The entry point in elite-source.asm
 SRC = $FB
 DST = $FD
 BITS = $02
 OFS = $04
 MS = $06
 HIGH = $F9A0           \ Where to put the unpacker, out of the way

 ORG $2001

.start

 EQUW bend              \ 10 BANK0:SYS8210
 EQUW 10
 EQUB $FE, $02
 EQUS "0:"
 EQUB $9E
 EQUS "8210"
 EQUB 0
.bend
 EQUW 0
 SKIP 8210 - P%

.go

 SEI
 LDA #0                 \ Unmap everything
 TAX
 TAY
 EQUB $4B               \ TAZ
 EQUB $5C               \ MAP
 EQUB $EA               \ EOM
 EQUB $5B               \ TAB: zero page at $0000
 EQUB $03               \ SEE: 8-bit stack
 LDX #$FF
 TXS
 LDA #$47               \ Unlock the MEGA65's registers
 STA $D02F
 LDA #$53
 STA $D02F
 LDA #65                \ 40 MHz
 STA $00
 LDA #$35               \ No ROMs, just I/O
 STA $01
 LDA #0
 STA $D030
 STA $D01A
 LDA #$7F
 STA $DC0D
 STA $DD0D
 LDA $DC0D
 LDA $DD0D
 LDA #$FF
 STA $D019
 LDA $D06F              \ PAL, 50 Hz
 AND #%01111111
 STA $D06F
 LDA #0                 \ Turn off the new video modes. This also turns off the other
 STA $D054              \ ways of making the CPU go faster, so that $00 is in control
 STA $D031
 LDA $D05D
 ORA #%10000000
 STA $D05D
 LDA #40                \ 40 columns
 STA $D05E
 STA $D058
 LDA #0
 STA $D059
 STA $D020
 STA $D021
 STA $D015
 LDA #$0B               \ Blank the screen
 STA $D011
 LDX #0                 \ Put the unpacker in place
.go1
 LDA high,X
 STA HIGH,X
 LDA high+$100,X
 STA HIGH+$100,X
 LDA high+$200,X
 STA HIGH+$200,X
 LDA packed-$100,X
 STA HIGH+packed-high-$100,X
 INX
 BNE go1
 LDX #LO(list1)         \ Move the packed game out of the way
 LDY #HI(list1)
 JSR dma
 JMP HIGH               \ Unpacking gma4 will overwrite us, so carry on in HIGH

.dma

 LDA #0
 STA $D702
 STA $D704
 STY $D701
 STX $D705
 RTS

.list1  EQUB $0A, $80, 0, $81, $87, 0   \ gma6, gma5, the artwork and overlays to $8710000
        EQUB 4
        EQUW SIZE6+SIZE5+SIZEA+SIZEX, packed
        EQUB 0
        EQUW 0
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0     \ gma4 to $40000
        EQUB 0
        EQUW SIZE4, packed+SIZE6+SIZE5+SIZEA+SIZEX
        EQUB 0
        EQUW 0
        EQUB 4
        EQUW 0

.high

 INCBIN "3-assembled-output/high.bin"

.packed

 INCBIN "3-assembled-output/packed.bin"

 PRINT "PRG ends at ", ~P%
 ASSERT P% <= $F700      \ That's as far as a BASIC 65 program can go
 SAVE "3-assembled-output/elite65.bin", $2001, P%, $2001
