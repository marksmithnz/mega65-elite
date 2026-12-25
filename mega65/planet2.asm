\ ******************************************************************************
\
\       Name: PLANETDRAW
\       Type: Subroutine
\   Category: Drawing planets
\    Summary: The second part of PLANETTEX, which puts the picture on the screen
\
\ ******************************************************************************

.PLANETDRAW

 LDX #LO(dl_pl2)
 LDY #HI(dl_pl2)
 JSR DMALIST
 JSR REUIN

\ ------------------------------------------------------------------------------
\ Work out how to get from the picture to the screen: x = A * u + B * v, y = D * u + E * v
\ and also the ellipse that it covers: the height of the middle goes up by T for each
\ column, W is half of the width and H is half of the height
\ ------------------------------------------------------------------------------

 LDA K
 LDY #0
 LDX #aW
 JSR pint
 LDX #LO(pops6)
 LDY #HI(pops6)
 JSR prun
 LDX #aB
 JSR tneg
 LDX #psx               \ Is it more than half way to being on its side?
 LDY #aP
 JSR tabs
 LDX #psy
 LDY #aO
 JSR tabs
 LDX #aP
 LDY #aO
 JSR tsub
 LDA pfront
 CLC
 ADC #4
 BIT TV+aP+3
 BMI pla14
 LDX #3                 \ Yes, so swap u and v, and use the copy that has rows and columns
.pla13                  \ swapped as well
 LDY TV+aA,X
 LDA TV+aB,X
 STA TV+aA,X
 TYA
 STA TV+aB,X
 LDY TV+aD,X
 LDA TV+aE,X
 STA TV+aD,X
 TYA
 STA TV+aE,X
 DEX
 BPL pla13
 LDA pfront
 CLC
 ADC #5
.pla14
 STA pt1b
 LDX #LO(pops7)
 LDY #HI(pops7)
 JSR prun
 LDX #aQ
 JSR tneg

 LDA K3                 \ Columns px0 to px2 have some of it in
 SEC
 SBC TV+aW+2
 TAX
 LDA K3+1
 SBC #0
 BMI pla15
 BEQ pla16
.pla20
 RTS
.pla15
 LDX #0
.pla16
 STX px0
 LDA K3
 SEC
 ADC TV+aW+2
 TAX
 LDA K3+1
 ADC #0
 BMI pla20
 BEQ pla17
 LDX #255
.pla17
 STX px2
 CPX px0
 BCC pla20

\ ------------------------------------------------------------------------------
\ TBUF only has room for half of the screen, so do up to 128 columns at a time
\ ------------------------------------------------------------------------------

.pla21

 LDA px0
 CLC
 ADC #127
 BCS pla22
 CMP px2
 BCC pla23
.pla22
 LDA px2
.pla23
 STA px1
 LDA px0                \ X = first column - centre, and V = first line - centre
 SEC
 SBC K3
 TAX
 LDA #0
 SBC K3+1
 TAY
 TXA
 LDX #aX
 JSR pint
 LDA #0
 SEC
 SBC K4
 TAX
 LDA #0
 SBC K4+1
 TAY
 TXA
 LDX #aV
 JSR pint
 LDX #LO(pops8)       \ V = row of the picture, and U = place along it
 LDY #HI(pops8)
 JSR prun
 LDA TV+aV+2            \ Which rows of the picture do we need? (pra+1 pra) is the first
 CLC                    \ and (prb+1 prb) is the last
 ADC #95
 STA pra
 LDA TV+aV+3
 ADC #0
 STA pra+1
 LDA pra
 CLC
 ADC #3
 STA prb
 LDA pra+1
 ADC #0
 STA prb+1
 LDA px1
 SEC
 SBC px0
 LDX #aQ
 JSR pext
 LDA #144
 LDX #aSV
 JSR pext
 LDX #0
 LDA pra+1
 BMI pla24
 BNE pla26
 LDX pra
.pla24
 STX pra
 LDX #191
 LDA prb+1
 BMI pla26
 BNE pla25
 CPX prb
 BCC pla25
 LDX prb
.pla25
 STX prb
 CPX pra
 BCS pla27
.pla26
 JMP pla80
.pla27

\ ------------------------------------------------------------------------------
\ Do the rows
\ ------------------------------------------------------------------------------

 LDA #0                 \ U = U + (95.5 - first row) * R + address of the row
 STA TV+aO+3
 STA TV+aP
 LDX #$80
 STX TV+aP+1
 LDA #95
 SEC
 SBC pra
 STA TV+aP+2
 LDA #0
 SBC #0
 STA TV+aP+3
 LDX #aP
 LDY #aR
 LDA #aP
 JSR tmuls
 LDX #aU
 LDY #aP
 JSR tadd
 LDA pra
 JSR p192
 CLC
 ADC #96
 BCC P%+3
 INY
 LDX #aP
 JSR pint
 LDX #aU
 LDY #aP
 JSR tadd
 LDA #192               \ Each row starts 192 - R after the last one
 LDY #0
 LDX #aO
 JSR pint
 LDX #aO
 LDY #aR
 JSR tsub
 LDX #aSU
 JSR pstep
 STX pt1f
 STA pt1i
 STY pt1c
 LDA px1
 SEC
 SBC px0
 CLC
 ADC #4
 STA pt1n
 LDX pra
 STX pt1d
 LDA #0
 STA $D702
 STA $D704
.pla30
 SEI
 EQUB $42, $42, $AD     \ LDQ TV+aU
 EQUW TV+aU
 STX pt1u
 STY pt1s
 EQUB $9C               \ STZ pt1s+1
 EQUW pt1s+1
 CLC
 EQUB $42, $42, $6D     \ ADCQ TV+aO
 EQUW TV+aO
 EQUB $42, $42, $8D     \ STQ TV+aU
 EQUW TV+aU
 ZLOAD 0
 LDA #HI(dl_pt1)
 STA $D701
 LDA #LO(dl_pt1)
 STA $D705
 CLI
 INC pt1d
 LDA prb
 CMP pt1d
 BCS pla30

\ ------------------------------------------------------------------------------
\ Then the columns
\ ------------------------------------------------------------------------------

 LDX #aSV
 JSR pstep
 STX pt2f
 STA pt2i
 STY pt2c
 LDA HBANK
 STA pt2b
 LDA TV+aV+2            \ V is an address in TBUF now
 CLC
 ADC #96
 STA TV+aV+2
 LDA TV+aV+3
 ADC #$10
 STA TV+aV+3
 LDA #192
 LDY #0
 LDX #aO
 JSR pint
 LDX #aO
 LDY #aQ
 JSR tadd
 LDA K4                 \ M = the middle of this column
 LDY K4+1
 LDX #aU
 JSR pint
 LDX #aM
 LDY #aU
 JSR tadd
.pla40
 LDA TV+aI+2            \ PCIR has the height of the circle at each point across it
 LDX TV+aI+3
 BEQ pla41
 INX
 BEQ P%+5
 JMP pla43
 EOR #$FF
.pla41
 TAX
 LDA PCIR,X
 STA $D774
 LDA TV+aH+1
 STA $D770
 LDA TV+aH+2
 STA $D771
 LDA #0
 STA $D772
 STA $D773
 STA $D775
 STA $D776
 STA $D777
 LDA TV+aM+1            \ The top
 SEC
 SBC $D779
 LDA TV+aM+2
 SBC $D77A
 TAX
 LDA TV+aM+3
 SBC #0
 BEQ P%+6
 BPL pla43
 LDX #0
 STX ptop
 LDA TV+aM+1            \ And the bottom
 CLC
 ADC $D779
 LDA TV+aM+2
 ADC $D77A
 TAX
 LDA TV+aM+3
 ADC #0
 BMI pla43
 BNE pla42
 CPX #143
 BCC P%+4
.pla42
 LDX #143
 TXA
 SEC
 SBC ptop
 BCC pla43
 ADC #0
 STA pt2n
 LDX px0
 LDY ptop
 JSR FADDR
 LDA FP
 STA pt2d
 LDA FP+1
 STA pt2d+1
 LDA ptop
 STA $D774
 SEI
 EQUB $42, $42, $AD     \ LDQ TV+aSV
 EQUW TV+aSV
 EQUB $42, $42, $8D     \ STQ $D770
 EQUW $D770
 EQUB $42, $42, $AD     \ LDQ TV+aV
 EQUW TV+aV
 CLC
 EQUB $42, $42, $6D     \ ADCQ $D778: start at V + top * SV
 EQUW $D778
 STX pt2u
 STY pt2s
 EQUB $9C               \ STZ pt2s+1
 EQUW pt2s+1
 LDA #HI(dl_pt2)
 STA $D701
 LDA #LO(dl_pt2)
 STA $D705
 ZLOAD 0
 CLI
.pla43
 LDX #aV                \ Go on to the next column
 LDY #aO
 JSR tadd
 LDX #aM
 LDY #aT
 JSR tadd
 LDX #aI
 LDY #aWI
 JSR tadd
 LDA px0
 INC px0
 CMP px1
 BEQ P%+5
 JMP pla40
.pla80
 LDX px1                \ And then the next 128
 CPX px2
 BNE P%+5
 JMP pla20
 INX
 STX px0
 JMP pla21

\ ------------------------------------------------------------------------------
\ Subroutines
\ ------------------------------------------------------------------------------

.pext

 STX pta                \ Allow for V changing by A * TV+X
 LDY #0
 LDX #aP
 JSR pint
 LDX pta
 LDY #aP
 LDA #aP
 JSR tmuls
 LDX #0
 LDA TV+aP+3
 BMI P%+4
 LDX #2
 LDA pra,X
 CLC
 ADC TV+aP+2
 STA pra,X
 LDA pra+1,X
 ADC TV+aP+3
 STA pra+1,X
 RTS

.pstep

 LDY #aP                \ (A X) = the size of TV+X, for the DMA controller, and Y is the
 JSR tround             \ command
 LDY #0
 BCC P%+4
 LDY #$10
 LDX TV+aP+1
 LDA TV+aP+2
 RTS

.p192

 STA $D770              \ (Y A) = A * 192
 LDA #0
 STA $D771
 STA $D772
 STA $D773
 STA $D775
 STA $D776
 STA $D777
 LDA #192
 STA $D774
 LDA $D778
 LDY $D779
 RTS

.pops6
 TCON aP, 0, 95
 TDIV aW, aP, aK
 TMUL aK, psy, aA
 TMUL aK, psx, aD
 TCON aP, 242, 0
 TMUL aK, aP, aO
 TMUL aO, psx, aB
 TMUL aO, psy, aE
 TMUL psx, psx, aT
 TMUL aT, aP, aT
 TMUL aT, aP, aT
 TMUL psy, psy, aM
 TADD aM, aT
 TCON aT, 27, 0
 TMUL aT, psx, aT
 TMUL aT, psy, aT
 TDIV aT, aM, aT
 TCON aU, 0, 1
 TADD aM, aU
 TCON aU, 128, 0
 TMUL aM, aU, aM
 TMUL aW, aP, aH
 TDIV aH, aM, aH
 TMUL aW, aM, aW
 TCON aU, 0, 255
 TDIV aU, aW, aWI
 EQUB 255
.pops7
 TCON aP, 0, 1
 TDIV aP, aA, aSU
 TDIV aB, aA, aR
 TDIV aD, aA, aO
 TMUL aD, aR, aP
 TSUB aE, aP
 TCON aP, 0, 1
 TDIV aP, aE, aSV
 TMUL aO, aSV, aQ
 EQUB 255
.pops8
 TMUL aV, aSV, aV
 TMUL aX, aQ, aP
 TADD aV, aP
 TMUL aX, aSU, aU
 TMUL aX, aT, aM
 TMUL aX, aWI, aI
 EQUB 255
.dl_pl2 EQUB $0B, $80, $84, $81, 0, 0
        EQUB 0
        EQUW 256, $F200
        EQUB 1
        EQUW PCIR
        EQUB 0
        EQUB 0
        EQUW 0
.dl_pt1 EQUB $0B, $80, $84, $81, $FF
        EQUB $82
.pt1f   EQUB 0
        EQUB $83
.pt1i   EQUB 0
        EQUB $85, 192, $91
.pt1u   EQUB 0
        EQUB 0
.pt1c   EQUB 0
.pt1n   EQUW 0
.pt1s   EQUW 0
.pt1b   EQUB 0
.pt1d   EQUW $1000
        EQUB 8
        EQUB 0
        EQUW 0

.dl_pt2 EQUB $0B, $80, $FF, $81, 0
        EQUB $82
.pt2f   EQUB 0
        EQUB $83
.pt2i   EQUB 0
        EQUB $85, 8, $91
.pt2u   EQUB 0
        EQUB 0
.pt2c   EQUB 0
.pt2n   EQUW 0
.pt2s   EQUW 0
        EQUB 8
.pt2d   EQUW 0
.pt2b   EQUB 0
        EQUB 0
        EQUW 0

.px0    EQUB 0
.px1    EQUB 0
.px2    EQUB 0
.pra    EQUW 0          \ These two have to be together
.prb    EQUW 0
