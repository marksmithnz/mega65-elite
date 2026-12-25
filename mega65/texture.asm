\ ******************************************************************************
\
\       Name: TEXFACE
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: Draw a face with a texture on it
\
\ ------------------------------------------------------------------------------
\
\ If (u, v) is a point on the texture then this is where it is on the screen:
\
\   x = A * u + B * v + CX
\   y = D * u + E * v + CY
\
\ shade.py has worked out what to multiply the corners of the face by to get those. This
\ ignores perspective, but it's the nearest fit that there is.
\
\ The DMA controller can stretch or squash things as it copies them, but only along one
\ line of memory at a time. So we do this in two steps:
\
\   1. Stretch each row of the texture across to the right x-coordinates. This goes into
\      TBUF, which has a column of TROWS bytes for each x-coordinate. For each row, u goes
\      up by 1 / A for every pixel, and each row starts B / A before the last one.
\
\   2. Copy each of those columns to the screen, stretching it down to the right
\      y-coordinates, and only drawing the part of it that's within the face.
\
\ This would fall apart when A is small, so if B is bigger then we swap u and v.
\
\ TBUF is in the part of the colour RAM that isn't on the screen, at $FF81000. There's
\ some spare on either side of it, as rounding can take us a little way past the ends.
\
\ Numbers here have 16 bits before the point and 16 after it.
\
\ Arguments:
\
\   fptr                The face's entry in the list
\   FACECOL             The colour to draw it in
\
\ Returns:
\
\   C flag              Set if it's not suitable, so it needs to be filled in as usual
\
\ ******************************************************************************

 TROWS = 96
 tA = 0                 \ Offsets within TV
 tB = 4
 tD = 8
 tE = 12
 tCX = 16
 tCY = 20
 tSU = 24               \ 1 / A
 tR = 28                \ B / A
 tK = 32                \ D / A
 tSV = 36               \ 1 / (E - D * B / A)
 tQ = 40                \ How far v moves when x goes up by one
 tU = 44                \ u for the start of the next row
 tV = 48                \ v at the top of the screen, for the next column
 tX = 52
 tP = 56                \ Workspace
 tO = tSV               \ 1
 TV = $5620

.TEXFACE

 JSR TEXSET             \ Do we have this in the right colour?
 BCC P%+3
 RTS

 JSR REUIN
 LDX #23
 LDA #0
.txf2
 STA TV,X
 DEX
 BPL txf2
 JSR txhead
.txf3
 LDY txv
 INC txv
 LDA (fptr),Y
 TAX
 LDA XX3+1,X            \ Give up if any of them are a very long way off the screen
 CLC
 ADC #8
 CMP #16
 BCS txf4
 LDA XX3+3,X
 ADC #8
 CMP #16
 BCC txf5
.txf4
 JSR REUOUT
 SEC
 RTS
.txf5
 LDA XX3+2,X
 STA txc
 LDA XX3+3,X
 STA txc+1
 LDA XX3,X
 STA $D770
 LDA XX3+1,X
 JSR sexa
 LDX #tA                \ A, B and CX are sums of x-coordinates
 JSR txmac
 LDX #tB
 JSR txmac
 LDX #tCX
 JSR txmac
 LDA txc                \ D, E and CY are the same sums of y-coordinates
 STA $D770
 LDA txc+1
 JSR sexa
 LDA txy
 SEC
 SBC #6
 STA txy
 LDX #tD
 JSR txmac
 LDX #tE
 JSR txmac
 LDX #tCY
 JSR txmac
 DEC txn
 BNE txf3

 JSR txsolve            \ Now it's just a matter of drawing it
 BCS txf1
 JSR txedges
 BCS txf0
 JSR txdraw
 JSR txclr
.txf0
 CLC
.txf1
 RTS

.txhead

 LDY #4                 \ Go past the edges to get to the corners
 LDA (fptr),Y
 CLC
 ADC #5+1
 TAY
 LDA (fptr),Y
 STA txn
 INY
 STY txv                \ The corners come first, and then the numbers for each of them
 TYA
 CLC
 ADC txn
 STA txy
 RTS

\ ------------------------------------------------------------------------------
\ Turn A to CY into the numbers that txdraw needs. The C flag is set if we can't
\ ------------------------------------------------------------------------------

.txsolve

 LDA #0
 STA TV+tO
 STA TV+tO+1
 STA TV+tO+3
 STA tori
 STA tmip
 LDA #1
 STA TV+tO+2
 LDX #tA                \ Is A or B the biggest?
 LDY #tP
 JSR tabs
 LDX #tB
 LDY #tX
 JSR tabs
 LDX #0
 LDY #4
 SEC
.txf6
 LDA TV+tP,X
 SBC TV+tX,X
 INX
 DEY
 BNE txf6
 BCS txf8
 LDX #3                 \ B is, so swap them, and D and E
.txf7
 LDA TV+tA,X
 LDY TV+tB,X
 STA TV+tB,X
 TYA
 STA TV+tA,X
 LDA TV+tD,X
 LDY TV+tE,X
 STA TV+tE,X
 TYA
 STA TV+tD,X
 DEX
 BPL txf7
 LDA #$80
 STA tori
.txf8
 LDX #tA
 JSR ttiny
 BCC P%+5
 JMP txf4
 LDX #tO
 LDY #tA
 LDA #tSU
 JSR tdiv
 LDX #tB
 LDY #tA
 LDA #tR
 JSR tdiv
 LDX #tD
 LDY #tA
 LDA #tK
 JSR tdiv
 LDX #tD                \ E = E - D * B / A
 LDY #tR
 LDA #tP
 JSR tmuls
 LDX #tE
 LDY #tP
 JSR tsub
 LDX #tE
 JSR ttiny
 BCC P%+5
 JMP txf4
 LDX #tO
 LDY #tE
 LDA #tSV
 JSR tdiv
 LDX #tK
 LDY #tSV
 LDA #tQ
 JSR tmuls
 LDX #tQ
 JSR tneg

.txf9
 LDX #tSU               \ If we'd be skipping much of it then use a smaller one
 JSR tbig
 BCS txf10
 LDX #tSV
 JSR tbig
 BCC txf11
.txf10
 INC tmip
 LDA tmip
 CMP #3
 BCC P%+5
 JMP txf4
 LDX #tSU
 JSR thalf
 LDX #tSV
 JSR thalf
 LDX #tQ
 JSR thalf
 JMP txf9
.txf11
 CLC
 JMP REUOUT             \ The ship's blueprint is underneath the I/O registers

\ ------------------------------------------------------------------------------
\ Go along the edges to find the top and bottom of the face in each column
\ ------------------------------------------------------------------------------

.txedges

 LDA #144
 STA tyb
 LDA #255
 STA txl
 LDA #0
 STA txr
 STA tyt
 STA nedgs
 LDY #4
 LDA (fptr),Y
 STA txn
.txf12
 INY
 LDA (fptr),Y
 STY txy
 TAY
 JSR WALKC
 LDY txy
 DEC txn
 BNE txf12
 LDY #255               \ And there's one more if part of it is behind us
 JSR WALKC
 LDA txl                \ Is any of it on the screen?
 CMP txr
 RTS

\ ------------------------------------------------------------------------------
\ Where do we start?
\ ------------------------------------------------------------------------------

.txdraw

 JSR REUIN
 LDA #0                 \ X = txl + 0.5 - CX
 STA TV+tX
 STA TV+tX+3
 STA TV+tP
 STA TV+tP+2
 STA TV+tP+3
 LDA #$80
 STA TV+tX+1
 STA TV+tP+1
 LDA txl
 STA TV+tX+2
 LDX #tX
 LDY #tCX
 JSR tsub
 LDX #tP                \ V = (0.5 - CY) / E' + Q * X + half the number of rows
 LDY #tCY
 JSR tsub
 LDX #tP
 LDY #tSV
 LDA #tP
 JSR tmuls
 LDX #tX
 LDY #tQ
 LDA #tV
 JSR tmuls
 LDX #tV
 LDY #tP
 JSR tadd
 LDA #0                 \ When we're near, see if there's room for more than one row for
 STA txsm               \ each row of the texture
 STA txvs
 STA txvs+1
 LDX tmip
 SEC
 SBC trowh,X             \ The row for v = 0 goes in the middle
 STA txr0
 BIT NEARF
 BVC P%+5
 JSR ntfine
 LDX tmip
 LDA TV+tV+2
 CLC
 ADC trowh,X
 STA TV+tV+2
 BCC P%+5
 INC TV+tV+3
 LDX #tX                \ U = X / A + (half the number of rows - 0.5) * R
 LDY #tSU
 LDA #tU
 JSR tmuls
 LDX tmip
 LDA trowh,X
 SEC
 SBC #1
 SEC
 SBC txvs
 STA TV+tP+2
 LDA #0
 SBC txvs+1
 STA TV+tP+3
 LDA #0
 STA TV+tP
 LDA #$80
 STA TV+tP+1
 LDX #tP
 LDY #tR
 LDA #tP
 JSR tmuls
 LDX #tU
 LDY #tP
 JSR tadd

\ ------------------------------------------------------------------------------
\ Do the rows
\ ------------------------------------------------------------------------------

 LDX #tSU
 LDY #tP
 JSR tround
 LDY #0
 STY tdir
 BCC P%+9
 LDY #$C0               \ We'll be going backwards, so start further along
 STY tdir
 LDY #$10
 STY tx1c
 LDA TV+tP+1
 STA tx1f
 LDA TV+tP+2
 STA tx1i
 LDA txr
 SEC
 SBC txl                \ Do some extra columns, as when a face is nearly edge-on we can end
 CLC                    \ up looking for things past the end of the last one
 ADC #17
 STA tx1n
 LDA #0
 ADC #0
 STA tx1n+1
 LDX tmip
 LDA tmask,X
 STA txm1+1
 STA txm2+1
 LDA tpage,X
 ORA tori
 STA txm3+1
 JSR TEXOFF             \ X = row of the texture
 LDY #0
 STY tx1d
 STY $D702
 STY $D704
.txr1
 LDA TV+tU+1
 STA tx1u
 LDA TV+tU+2
.txm1
 AND #0
 ORA tdir
 STA tx1s
 TXA
.txm2
 AND #0
.txm3
 ORA #0
 STA tx1s+1
 SEI
 LDA #HI(dl_tx1)
 STA $D701
 LDA #LO(dl_tx1)
 STA $D705
 CLI
 LDA TV+tU
 SEC
 SBC TV+tR
 STA TV+tU
 LDA TV+tU+1
 SBC TV+tR+1
 STA TV+tU+1
 LDA TV+tU+2
 SBC TV+tR+2
 STA TV+tU+2
 INC tx1d
 LDA tx1d
 AND txsm
 BNE P%+3
 INX
 DEC txn
 BNE txr1

\ ------------------------------------------------------------------------------
\ Then the columns
\ ------------------------------------------------------------------------------

 LDX #tSV
 LDY #tP
 JSR tround
 LDY #0
 BCC P%+4
 LDY #$10
 STY tx2c
 LDA TV+tP+1
 STA tx2f
 LDA TV+tP+2
 STA tx2i
 LDA HBANK
 STA tx2b
 LDX #3
.txd1
 LDA TV+tSV,X
 STA $D770,X
 DEX
 BPL txd1
 LDA #0
 STA $D775
 STA $D776
 STA $D777
 STA $D702
 STA $D704
 LDA TV+tV+3            \ V will include the address of the column in TBUF, so the
 CLC                    \ whole part of it is the address to copy from
 ADC #$10
 STA TV+tV+3
 LDA TV+tQ+2
 CLC
 ADC #TROWS
 STA TV+tQ+2
 BCC P%+5
 INC TV+tQ+3
 LDA #0                 \ txcb = the start of the column
 STA txcb
 LDA #$10
 STA txcb+1
 LDY txl
.txd2
 LDX TTOP,Y             \ Only draw the part from line tyt to line tyb - 1
 CPX tyt
 BCS P%+5
 LDX tyt
 STX $D774
 STX txt
 LDA TBOT,Y
 CMP tyb
 BCC P%+5
 LDA tyb
 SEC
 SBC txt
 BEQ txd3
 BCC txd3
 STA tx2n
 TXA                    \ Copy it to column Y, line X
 LSR A
 LSR A
 LSR A
 LSR A
 LSR A
 STA txc
 TXA
 ASL A
 ASL A
 ASL A
 CLC
 ADC XLO,Y
 STA tx2d
 LDA txc
 ADC XHI,Y
 STA tx2d+1
 STY txy
 SEI
 EQUB $42, $42, $AD     \ LDQ TV+tV
 EQUW TV+tV
 CLC
 EQUB $42, $42, $6D     \ ADCQ $D778: start at V + top * SV
 EQUW $D778
 STX tx2u
 STY tx2s
 EQUB $9C               \ STZ tx2s+1
 EQUW tx2s+1
 LDA tx2s               \ When a face is nearly edge-on this can be outside the column, so
 SEC                    \ go no further than its first or last row
 SBC txcb
 TAX
 LDA tx2s+1
 SBC txcb+1
 BCC txd8
 BNE txd9
.txro
 CPX #TROWS
 BCC txd7
.txd9
 LDA #TROWS-1
 EQUB $2C               \ Skip the next instruction
.txd8
 LDA #0
 CLC
 ADC txcb
 STA tx2s
 LDA txcb+1
 ADC #0
 STA tx2s+1
.txd7
 LDA #HI(dl_tx2)
 STA $D701
 LDA #LO(dl_tx2)
 STA $D705
 BNE txd6
.txd3
 STY txy
 SEI
.txd6
 EQUB $42, $42, $AD     \ LDQ TV+tV
 EQUW TV+tV
 CLC
 EQUB $42, $42, $6D     \ ADCQ TV+tQ
 EQUW TV+tQ
 EQUB $42, $42, $8D     \ STQ TV+tV
 EQUW TV+tV
 ZLOAD 0
 CLI
 LDA txcb
 CLC
 ADC #TROWS
 STA txcb
 BCC P%+5
 INC txcb+1
 LDY txy
 INY
 BEQ txd4
 CPY txr
 BCC txd5
 BNE txd4
.txd5
 JMP txd2
.txd4
 JMP REUOUT

.txclr

 LDA txl
 STA tdlt
 STA tdlb
 LDA txr                \ Clear the top and bottom for next time
 SEC
 SBC txl
 CLC
 ADC #1
 STA tdln
 STA tdlm
 LDA #0
 ADC #0
 STA tdln+1
 STA tdlm+1
 LDX #LO(dl_txc)
 LDY #HI(dl_txc)
 JSR DMALIST
 LDA #1
 STA SFILL
 CLC
 RTS

.dl_txc EQUB $0B, $80, 0, $81, 0, 0
        EQUB 3+4
.tdln   EQUW 0, 255
        EQUB 0
.tdlt   EQUW TTOP
        EQUB 0, 0
        EQUW 0
        EQUB $0B, $80, 0, $81, 0, 0
        EQUB 3
.tdlm   EQUW 0, 0
        EQUB 0
.tdlb   EQUW TBOT
        EQUB 0, 0
        EQUW 0

.dl_tx1 EQUB $0B, $80, $81, $81, $FF
        EQUB $82
.tx1f   EQUB 0
        EQUB $83
.tx1i   EQUB 0
        EQUB $85, TROWS, $91
.tx1u   EQUB 0
        EQUB 0
.tx1c   EQUB 0
.tx1n   EQUW 0
.tx1s   EQUW 0
.tx1b   EQUB 0
.tx1d   EQUW $1000
        EQUB 8
        EQUB 0
        EQUW 0

.dl_tx2 EQUB $0B, $80, $FF, $81, 0
        EQUB $82
.tx2f   EQUB 0
        EQUB $83
.tx2i   EQUB 0
        EQUB $85, 8, $91
.tx2u   EQUB 0
        EQUB 0
.tx2c   EQUB 0
.tx2n   EQUW 0
.tx2s   EQUW 0
        EQUB 8
.tx2d   EQUW 0
.tx2b   EQUB 0
        EQUB 0
        EQUW 0

.trowh  EQUB TROWS/2, TROWS/4, TROWS/8
.tmask  EQUB 63, 31, 15
.tpage  EQUB $00, $40, $60
.tori   EQUB 0
.tmip   EQUB 0
.tdir   EQUB 0
.txn    EQUB 0
.txy    EQUB 0
.txv    EQUB 0
.txt    EQUB 0
.txc    EQUW 0
.txl    EQUB 0
.txr    EQUB 0
.txsm   EQUB 0          \ (How many rows there are for each row of the texture) - 1
.txvs   EQUW 0          \ Which of them is in the middle
.txr0   EQUB 0          \ The first row of the texture
.txcb   EQUW 0
.tyt    EQUB 0
.tyb    EQUB 0

\ ------------------------------------------------------------------------------
\ Go along edge Y, updating the top and bottom of the face in each column
\ ------------------------------------------------------------------------------

.WALKC

 JSR EDGEV              \ Put the end with the lowest x-coordinate first
 BCS wkc9
 LDA XX3,X
 CMP XX3,Y
 LDA XX3+1,X
 SBC XX3+1,Y
 BVC P%+4
 EOR #$80
 BMI wkc1
 STX txt
 TYA
 TAX
 LDY txt
.wkc1
 LDA XX3+1,Y            \ wce = last column + 1, where 0 is 256
 BMI wkc9
 BEQ wkc2
 LDA #0
 BEQ wkc3
.wkc2
 LDA XX3,Y
 BEQ wkc9
.wkc3
 STA wce+1
 LDA XX3+1,X            \ wcs = first column
 BMI wkc4
 BNE wkc9
 LDA XX3,X
 JMP wkc5
.wkc4
 LDA #0
.wkc5
 STA wcs
 LDA wce+1
 BEQ wkc6
 CMP wcs
 BEQ wkc9
 BCS wkc6
.wkc9
 RTS
.wkc6
 SEC                    \ txr = last column
 SBC #1
 CMP txr
 BCC P%+5
 STA txr
 LDA wcs
 CMP txl
 BCS P%+5
 STA txl
 BIT NEARF
 BPL P%+7
 JSR nedgec
 BCS wkc9
 LDA #0
 STA TV+tP
 STA TV+tP+1
 STA TV+tX
 STA TV+tX+1
 STA TV+tV
 STA TV+tV+3
 LDA XX3,Y              \ The slope is P / X
 SEC
 SBC XX3,X
 STA TV+tX+2
 LDA XX3+1,Y
 SBC XX3+1,X
 STA TV+tX+3
 LDA XX3+2,Y
 SEC
 SBC XX3+2,X
 STA TV+tP+2
 LDA XX3+3,Y
 SBC XX3+3,X
 STA TV+tP+3
 LDA wcs                \ How far along do we start?
 SEC
 SBC XX3,X
 STA TV+tV+2
 LDA #0
 SBC XX3+1,X
 STA TV+tV+3
 LDA #$80               \ (in the middle of the column, to match what WALK does)
 STA TV+tV+1
 LDA XX3+2,X
 STA txc
 LDA XX3+3,X
 STA txc+1
 JSR REUIN
 LDX #tP
 LDY #tX
 LDA #tP
 JSR tdiv
 LDX #tP
 LDY #tV
 LDA #tV
 JSR tmuls
 JSR REUOUT
 LDA TV+tP+1
 STA wcs0+1
 LDA TV+tP+2
 STA wcs1+1
 LDA TV+tP+3
 STA wcs2+1
 LDA TV+tV+1
 CLC
 ADC #$80
 STA wx
 LDA TV+tV+2
 ADC txc
 STA wx+1
 LDA TV+tV+3
 ADC txc+1
 TAY
 LDX wcs
 CPY #0
.wkc10
 BNE wkc13
 LDA wx+1
 CMP #144
 BCC wkc11
.wkc12
 LDA #144
.wkc11
 CMP TTOP,X
 BCS P%+5
 STA TTOP,X
 CMP TBOT,X
 BCC P%+5
 STA TBOT,X
 LDA wx
 CLC
.wcs0
 ADC #0
 STA wx
 LDA wx+1
.wcs1
 ADC #0
 STA wx+1
 TYA
.wcs2
 ADC #0
 TAY
 INX
.wce
 CPX #0
 BEQ wkc14
 CPY #0
 JMP wkc10
.wkc13
 BPL wkc12
 LDA #0
 BEQ wkc11
.wkc14
 RTS

.wcs    EQUB 0

\ ------------------------------------------------------------------------------
\ Arithmetic. X, Y and A are offsets in TV
\ ------------------------------------------------------------------------------

.txmac

 LDY txy                \ TV+X = TV+X + (what's in the multiplier) * the next number in
 LDA (fptr),Y           \ the list
 STA $D774
 INY
 LDA (fptr),Y
 INY
 STY txy
 JSR sexb

.txma2

 LDA TV,X
 CLC
 ADC $D778
 STA TV,X
 LDA TV+1,X
 ADC $D779
 STA TV+1,X
 LDA TV+2,X
 ADC $D77A
 STA TV+2,X
 LDA TV+3,X
 ADC $D77B
 STA TV+3,X
 RTS

.tmuls

 JSR tload              \ TV+A = TV+X * TV+Y
 LDX tdst
 LDA $D77A
 STA TV,X
 LDA $D77B
 STA TV+1,X
 LDA $D77C
 STA TV+2,X
 LDA $D77D
 STA TV+3,X
 BIT tsgn
 BMI tneg
 RTS

.tdiv

 JSR tload              \ TV+A = TV+X / TV+Y
 LDX #5
.tdv1
 DEX
 BNE tdv1
.tdv2
 BIT $D70F
 BMI tdv2
 LDX tdst
 LDA $D76A
 STA TV,X
 LDA $D76B
 STA TV+1,X
 LDA $D76C
 STA TV+2,X
 LDA $D76D
 STA TV+3,X
 BIT tsgn
 BMI tneg
 RTS

.tneg

 SEC                    \ TV+X = -TV+X
 LDA #0
 SBC TV,X
 STA TV,X
 LDA #0
 SBC TV+1,X
 STA TV+1,X
 LDA #0
 SBC TV+2,X
 STA TV+2,X
 LDA #0
 SBC TV+3,X
 STA TV+3,X
 RTS

.tload

 STA tdst               \ Load the sizes of TV+X and TV+Y into the multiplier, and set
 LDA TV+3,X             \ tsgn to the sign of the result
 EOR TV+3,Y
 STA tsgn
 LDA TV+3,X
 BMI tlo1
 STA $D773
 LDA TV+2,X
 STA $D772
 LDA TV+1,X
 STA $D771
 LDA TV,X
 STA $D770
 JMP tlo2
.tlo1
 SEC
 LDA #0
 SBC TV,X
 STA $D770
 LDA #0
 SBC TV+1,X
 STA $D771
 LDA #0
 SBC TV+2,X
 STA $D772
 LDA #0
 SBC TV+3,X
 STA $D773
.tlo2
 LDA TV+3,Y
 BMI tlo3
 STA $D777
 LDA TV+2,Y
 STA $D776
 LDA TV+1,Y
 STA $D775
 LDA TV,Y
 STA $D774
 RTS
.tlo3
 SEC
 LDA #0
 SBC TV,Y
 STA $D774
 LDA #0
 SBC TV+1,Y
 STA $D775
 LDA #0
 SBC TV+2,Y
 STA $D776
 LDA #0
 SBC TV+3,Y
 STA $D777
 RTS

.tabs

 LDA TV,X               \ TV+Y = the size of TV+X. The C flag is set if it was negative
 STA TV,Y
 LDA TV+1,X
 STA TV+1,Y
 LDA TV+2,X
 STA TV+2,Y
 LDA TV+3,X
 STA TV+3,Y
 CLC
 BPL tab1
 TYA
 TAX
 JSR tneg
 SEC
.tab1
 RTS

.tadd

 CLC                    \ TV+X = TV+X + TV+Y
 LDA TV,X
 ADC TV,Y
 STA TV,X
 LDA TV+1,X
 ADC TV+1,Y
 STA TV+1,X
 LDA TV+2,X
 ADC TV+2,Y
 STA TV+2,X
 LDA TV+3,X
 ADC TV+3,Y
 STA TV+3,X
 RTS

.tsub

 SEC                    \ TV+X = TV+X - TV+Y
 LDA TV,X
 SBC TV,Y
 STA TV,X
 LDA TV+1,X
 SBC TV+1,Y
 STA TV+1,X
 LDA TV+2,X
 SBC TV+2,Y
 STA TV+2,X
 LDA TV+3,X
 SBC TV+3,Y
 STA TV+3,X
 RTS

.thalf

 LDA TV+3,X             \ TV+X = TV+X / 2
 ASL A
 ROR TV+3,X
 ROR TV+2,X
 ROR TV+1,X
 ROR TV,X
 RTS

.tbig

 LDY #tP                \ Set the C flag if the size of TV+X is 1.5 or more
 JSR tabs
 LDA TV+tP+1
 CMP #$80
 LDA TV+tP+2
 ADC #254
 BCS tbi1
 LDA TV+tP+3
 CMP #1
.tbi1
 RTS

.tdst   EQUB 0
.tsgn   EQUB 0
