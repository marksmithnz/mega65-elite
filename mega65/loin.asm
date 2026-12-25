\ ******************************************************************************
\
\       Name: LL30
\       Type: Subroutine
\   Category: Drawing lines
\    Summary: Draw a line from (X1, Y1) to (X2, Y2) using EOR logic
\
\ ------------------------------------------------------------------------------
\
\ This is a new line routine for the REU version. It plots exactly the same
\ pixels as the original, but in one of three ways:
\
\   * Shallow lines are drawn in horizontal runs, one write per run
\   * Steeper lines that are still wider than they are tall are drawn a pixel at
\     a time, with no loop counter
\   * Tall lines are drawn a pixel at a time, with one block of code per column
\
\ ******************************************************************************

 LSM = R2               \ Pixels in the current byte still to be drawn
 LEM = T2               \ Mask for the end of the line
 LEV = S2               \ The value for LEM in the last character block
 LCN = P2               \ Number of character blocks left

MACRO RUNBLK k, dn
 ADC Q2
 BCC rn
 TAX
 LDA LSM
 AND #($FF00 >> (k+1)) AND $FF
 EOR (SC),Y
 STA (SC),Y
 LDA #$FF >> (k+1)
 AND LEM
 BNE rm
 RTS
.rm
 STA LSM
IF dn
 INY
 BNE rk
 JSR LWRAPD
ELSE
 DEY
 BPL rk
 JSR LWRAPU
ENDIF
.rk
 TXA
 CLC
.rn
ENDMACRO

MACRO RUNEND dn, top
 TAX
 LDA LSM
 EOR (SC),Y
 STA (SC),Y
 TXA
 ADC Q2
 TAX
 BCC re
IF dn
 INY
 BNE re
 JSR LWRAPD
ELSE
 DEY
 BPL re
 JSR LWRAPU
ENDIF
.re
 DEC LCN
 BMI rx
 BEQ rl
 LDA #$FF
.r2
 STA LSM
 LDA SC
 CLC
 ADC #8
 STA SC
 BCC P%+4
 INC SC+1
 TXA
 JMP top
.rl
 LDA LEV
 STA LEM
 BNE r2
.rx
 RTS
ENDMACRO

MACRO PIXBLK k, dn
 LDA #$80 >> k
 EOR (SC),Y
 STA (SC),Y
 TXA
 ADC Q2
 TAX
 BCC pn
IF dn
 INY
 BNE pk
 JSR LWRAPD
ELSE
 DEY
 BPL pk
 JSR LWRAPU
ENDIF
.pk
 CLC
.pn
ENDMACRO

MACRO PIXEND top
 DEC LCN
 BMI px
 BNE pf
 JSR LPLANT
.pf
 LDA SC
 CLC
 ADC #8
 STA SC
 BCC P%+4
 INC SC+1
 JMP top
.px
 RTS
ENDMACRO

.LWRAPU

 LDA SC                 \ Move up to the next character row
 SEC
 SBC #$40
 STA SC
 LDA SC+1
 SBC #$01
 STA SC+1
 LDY #7
 RTS

.LWRAPD

 LDA SC                 \ Move down to the next character row
 CLC
 ADC #$40
 STA SC
 LDA SC+1
 ADC #$01
 STA SC+1
 LDY #248
 RTS

.LPLANT

 LDA #$60               \ Plant an RTS where the line ends
.LPL1
 STA $FFFF
 RTS

.LL30

 SKIP 0

.LOIN

 STY YSAV
 LDA #0
 STA SWAP
 SEC
 LDA X2
 SBC X1
 BCS LI1
 EOR #%11111111
 ADC #1

.LI1

 STA P2                 \ P2 = |X2 - X1|
 SEC
 LDA Y2
 SBC Y1
 BCS LI2
 EOR #%11111111
 ADC #1

.LI2

 STA Q2                 \ Q2 = |Y2 - Y1|
 CMP P2                 \ Count the pixels and lines, so that SMOOTH can work out how
 BCS P%+4               \ long the original would have taken
 LDA P2
 CLC
 ADC PXL
 STA PXL
 BCC P%+4
 INC PXL+1
 INC NLN
 BIT DBF
 BPL P%+5
 JMP M65LINE            \ Draw it in full colour if this is the space view
 LDA Q2
 CMP P2
 BCC STPX
 JMP STPY

.STPX

 LDX X1                 \ The line is wider than it is tall
 CPX X2
 BCC LI3
 DEC SWAP
 LDA X2
 STA X1
 STX X2
 LDA Y2
 LDY Y1
 STA Y1
 STY Y2

.LI3

 LDX Q2                 \ Set Q2 = 256 * Q2 / P2
 BEQ LIlog6
 LDY P2
 LDA logL,X
 SEC
 SBC logL,Y
 BMI LIlog4
 LDA log,X
 SBC log,Y
 BCS LIlog5
 TAX
 LDA antilog,X
 JMP LIlog7

.LIlog5

 LDA #255
 BNE LIlog7

.LIlog4

 LDA log,X
 SBC log,Y
 BCS LIlog5
 TAX
 LDA antilogODD,X

.LIlog7

 STA Q2

.LIlog6

 LDY X2                 \ Set Y to the last pixel we need to plot, which is the
 LDA SWAP               \ one before X2 unless we swapped the ends round
 BEQ LI4
 LDA P2
 CMP #255
 BNE LI5
 LDY YSAV               \ The original doesn't draw this one, so neither do we
 RTS

.LI4

 DEY

.LI5

 TYA                    \ Set LCN = number of character blocks to cross
 AND #7
 TAX
 LDA LENDM,X
 STA LEV
 TYA
 LSR A
 LSR A
 LSR A
 STA LCN
 LDA X1
 LSR A
 LSR A
 LSR A
 EOR #$FF
 SEC
 ADC LCN
 STA LCN

 LDY Y1
 CPY Y2
 BCS LI6
 JMP DOWN

.LI6

 LDA X1                 \ The line goes up the screen
 AND #%11111000
 CLC
 ADC ylookupl,Y
 STA SC
 LDA ylookuph,Y
 ADC #0
 EOR DRAWP
 STA SC+1
 TYA
 AND #7
 TAY
 LDA Q2
 BMI LI8
 LDA X1
 AND #7
 TAX
 LDA LRUTL,X
 STA LI7+1
 LDA LRUTH,X
 STA LI7+2
 JSR LMASK
 CLC
 LDA #128

.LI7

 JSR $FFFF
 LDY YSAV
 RTS

.LI8

 LDA LPUTL+1,X          \ Steep: work out where to stop and where to start
 STA LPL1+1
 STA LPR1+1
 LDA LPUTH+1,X
 STA LPL1+2
 STA LPR1+2
 LDA X1
 AND #7
 TAX
 LDA SWAP
 AND #6
 CLC
 ADC LPUTL,X
 STA LI9+1
 LDA LPUTH,X
 ADC #0
 STA LI9+2
 LDA LCN
 BNE LI10
 JSR LPLANT

.LI10

 LDX #128
 CLC

.LI9

 JSR $FFFF
 LDA #$A9               \ Remove the RTS we planted
.LPR1
 STA $FFFF
 LDY YSAV
 RTS

.LMASK

 LDA #$FF               \ Set up the start and end masks for the run routines
 STA LEM
 LDA LCN
 BNE LMA1
 LDA LEV
 STA LEM

.LMA1

 LDA LSTAM,X
 BIT SWAP
 BPL LMA2
 LSR A                  \ Skip the first pixel if we swapped the ends round

.LMA2

 AND LEM
 STA LSM
 RTS

.DOWN

 LDA ylookuph,Y         \ The line goes down the screen
 EOR DRAWP
@original 46220-46239
 PHP
 TYA
 AND #%00000111
 EOR #%11111000
 TAY
 LDA Q2
 BMI LI12
 LDA X1
 AND #7
 TAX
 LDA LRDTL,X
 STA LI11+1
 LDA LRDTH,X
 STA LI11+2
 JSR LMASK
 PLP
 LDA #128

.LI11

 JSR $FFFF
 LDY YSAV
 RTS

.LI12

 LDA LPDTL+1,X
 STA LPL1+1
 STA LPR2+1
 LDA LPDTH+1,X
 STA LPL1+2
 STA LPR2+2
 LDA X1
 AND #7
 TAX
 LDA SWAP
 AND #6
 CLC
 ADC LPDTL,X
 STA LI13+1
 LDA LPDTH,X
 ADC #0
 STA LI13+2
 LDA LCN
 BNE LI14
 JSR LPLANT

.LI14

 LDX #128
 PLP

.LI13

 JSR $FFFF
 LDA #$A9
.LPR2
 STA $FFFF
 LDY YSAV
 RTS

.STPY

 LDY Y1                 \ The line is taller than it is wide. We always draw these
 LDX X1                 \ from the bottom up
 CPY Y2
 BCS LI15
 DEC SWAP
 LDA X2
 STA X1
 STX X2
 LDA Y2
 STA Y1
 STY Y2
 TAY
 LDX X1

@original 46725-46738
 EOR DRAWP
 STA SC+1

 LDX P2                 \ Set P2 = 256 * P2 / Q2
 BEQ LIfudge
 LDY Q2
 LDA logL,X
 SEC
 SBC logL,Y
 BMI LIloG
 LDA log,X
 SBC log,Y
@original 46788-46804

 LDA log,X
 SBC log,Y
 BCS LIlog3
 TAX
 LDA antilogODD,X

.LIlog2

 STA P2

.LIfudge

 LDX Y2                 \ Set LEV to the last pixel row and LSM to the number of
 LDA SWAP               \ character rows to cross
 BEQ LI16
 INX

.LI16

 TXA
 AND #7
 STA LEV
 TXA
 LSR A
 LSR A
 LSR A
 STA LSM
 LDA Y1
 LSR A
 LSR A
 LSR A
 SEC
 SBC LSM
 STA LSM
 PHP
 LDA Y1
 AND #7
 TAY
 PLP
 BNE LI17
 TYA                    \ It all fits in one character row
 SEC
 SBC LEV
 BCC LI20
 TAY
 LDA SC
 ORA LEV
 STA SC

.LI17

 LDA X1
 AND #7
 TAX
 LDA X2
 CMP X1
 BCC LI18
 LDA LYRTL,X            \ The line leans to the right
 STA LI19+1
 LDA LYRTH,X
 STA LI19+2
 BCS LI21

.LI18

 LDA LYLTL,X            \ The line leans to the left
 STA LI19+1
 LDA LYLTH,X
 STA LI19+2

.LI21

 LDA SWAP
 BNE LI22
 LDA Q2                 \ Nothing to draw if the line is a single point
 BEQ LI20
 LDA LI19+1             \ Skip the first pixel
 CLC
 ADC #6
 STA LI19+1
 BCC LI22
 INC LI19+2

.LI22

 LDX #128
 CLC

.LI19

 JSR $FFFF

.LI20

 LDY YSAV

 RTS

.LYWRAP

 DEC LSM                \ Move up a character row in a tall line. This always
 BMI LYW2               \ returns with the C flag set, just like the original
 BEQ LYW1
 LDA SC
 SBC #$3F
 STA SC
 LDA SC+1
 SBC #$01
 STA SC+1
 LDY #7
 RTS

.LYW1

 LDA SC                 \ This is the last row, so move the pointer so that Y
 SBC #$3F               \ reaches zero on the last pixel
 STA SC
 LDA SC+1
 SBC #$01
 STA SC+1
 LDA SC
 ORA LEV
 STA SC
 LDA #7
 SBC LEV
 TAY
 RTS

.LYW2

 PLA
 PLA
 RTS

.LYRTOP

FOR I%, 0, 7
 LDA #$80 >> I%
 EOR (SC),Y
 STA (SC),Y
 DEY
 BPL P%+5
 JSR LYWRAP
 TXA
 ADC P2
 TAX
 BCC P%-16
 CLC
NEXT

 LDA SC
 ADC #8
 STA SC
 BCC P%+5
 INC SC+1
 CLC
 JMP LYRTOP

.LYLTOP

FOR I%, 0, 7
 LDA #$01 << I%
 EOR (SC),Y
 STA (SC),Y
 DEY
 BPL P%+5
 JSR LYWRAP
 TXA
 ADC P2
 TAX
 BCC P%-16
 CLC
NEXT

 LDA SC
 SBC #7
 STA SC
 BCS P%+4
 DEC SC+1
 CLC
 JMP LYLTOP

.LRUTOP

FOR I%, 0, 6
 RUNBLK I%, FALSE
NEXT
 RUNEND FALSE, LRUTOP

.LPUTOP

FOR I%, 0, 7
 PIXBLK I%, FALSE
NEXT
 PIXEND LPUTOP
.LPUTX
 LDA #0
 RTS

.LENDM

 EQUB $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF

.LSTAM

 EQUB $FF, $7F, $3F, $1F, $0F, $07, $03, $01

 RSZ = 30               \ Size of each block of code in the unrolled loops
 PSZ = 19
 YSZ = 19

.LRUTL
FOR I%, 0, 7
 EQUB LO(LRUTOP + I%*RSZ)
NEXT
.LRUTH
FOR I%, 0, 7
 EQUB HI(LRUTOP + I%*RSZ)
NEXT
.LRDTL
FOR I%, 0, 7
 EQUB LO(LRDTOP + I%*RSZ)
NEXT
.LRDTH
FOR I%, 0, 7
 EQUB HI(LRDTOP + I%*RSZ)
NEXT
.LPUTL
FOR I%, 0, 7
 EQUB LO(LPUTOP + I%*PSZ)
NEXT
 EQUB LO(LPUTX)
.LPUTH
FOR I%, 0, 7
 EQUB HI(LPUTOP + I%*PSZ)
NEXT
 EQUB HI(LPUTX)
.LPDTL
FOR I%, 0, 7
 EQUB LO(LPDTOP + I%*PSZ)
NEXT
 EQUB LO(LPUTX)
.LPDTH
FOR I%, 0, 7
 EQUB HI(LPDTOP + I%*PSZ)
NEXT
 EQUB HI(LPUTX)
.LYRTL
FOR I%, 0, 7
 EQUB LO(LYRTOP + I%*YSZ)
NEXT
.LYRTH
FOR I%, 0, 7
 EQUB HI(LYRTOP + I%*YSZ)
NEXT
.LYLTL
FOR I%, 0, 7
 EQUB LO(LYLTOP + (7-I%)*YSZ)
NEXT
.LYLTH
FOR I%, 0, 7
 EQUB HI(LYLTOP + (7-I%)*YSZ)
NEXT

.HL6

 RTS
