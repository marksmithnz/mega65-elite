\ ******************************************************************************
\
\       Name: SUN
\       Type: Subroutine
\   Category: Drawing suns
\    Summary: Draw the sun
\
\ ------------------------------------------------------------------------------
\
\ The original only draws the difference between the old and new suns, which isn't
\ possible with two screen buffers. This version draws the whole sun but is
\ quicker, as it steps the width from line to line instead of working out a square
\ root each time, and it uses the REU to fill in the solid part of the sun, one
\ character row at a time. The result is the same, pixel for pixel.
\
\ ******************************************************************************

 SUNX1 = LSO + 160      \ The start and end of each line in the character row (the
 SUNX2 = LSO + 168      \ sun line heap is no longer used for suns)

@original 26907-26943

 JSR CHKON              \ Is any of the sun on-screen?
 BCS PLF3M3
 INC NSUN               \ Count it for TCALC

 LDA #0                 \ Set CNT to the size of the fringe, as in the original
@original 26957-27055

 STX V                  \ V is the distance from the centre to the current line
 STA V+1                \ and V+1 is zero if we are below the centre

 LDA K                  \ K2 = K^2 - V^2
 JSR SQUA2
 STA K2+1
 LDA P
 STA K2
 LDA V
 JSR SQUA2
 STA T
 LDA K2
 SEC
 SBC P
 STA K2
 STA Q
 LDA K2+1
 SBC T
 STA K2+1
 STA R
 JSR LL5                \ sunw = SQRT(K2), and suns = sunw^2. From here on we just
 LDA Q                  \ step these from line to line, rather than calculating a
 STA sunw               \ square and a square root each time
 JSR SQUA2
 STA suns+1
 LDA P
 STA suns

 LDA K3
 STA YY
 LDA K3+1
 STA YY+1

 LDY TGT
 JSR sune

.sunl1

 JSR DORND2             \ Add a random fringe to the half-width
 AND CNT
 CLC
 ADC sunw
 BCC P%+4
 LDA #255
 JSR EDGES              \ Set X1 and X2 to the ends of the line
 BCS sunl2              \ It is off-screen
 LDA X2
 CMP X1
 BEQ sunl2
 TYA
 AND #7
 TAX
 LDA X1
 STA SUNX1,X
 LDA X2
 STA SUNX2,X

.sunl2

 DEY                    \ Move up a line
 BNE P%+5
 JMP sunend
 TYA                    \ If that finishes a character row, draw it
 AND #7
 CMP #7
 BNE sunl3
 JSR sunrow

.sunl3

 LDA V+1
 BNE sunl5

 LDX V                  \ Moving towards the centre: K2 = K2 + 2V - 1
 DEX
 TXA
 JSR sunodd
 CLC
 ADC K2
 STA K2
 LDA T
 ADC K2+1
 STA K2+1
 DEC V
 BNE sunl6
 DEC V+1
 BNE sunl6

.sunl5

 LDA V                  \ Moving away from the centre: K2 = K2 - (2V + 1)
 CMP K
 BCS sunend
 JSR sunodd
 STA P
 LDA K2
 SEC
 SBC P
 STA K2
 LDA K2+1
 SBC T
 STA K2+1
 INC V

.sunl6

 LDA K2                 \ Make sunw smaller until its square is no more than K2
 CMP suns
 LDA K2+1
 SBC suns+1
 BCS sunl7
 DEC sunw
 LDA sunw
 JSR sunodd
 STA P
 LDA suns
 SEC
 SBC P
 STA suns
 LDA suns+1
 SBC T
 STA suns+1
 JMP sunl6

.sunl7

 LDA sunw               \ And make it bigger if there is room
 JSR sunodd
 CLC
 ADC suns
 STA P
 LDA T
 ADC suns+1
 BCS sunl1a
 TAX
 LDA K2
 CMP P
 LDA K2+1
 STX P+1
 SBC P+1
 BCC sunl1a
 LDA P
 STA suns
 STX suns+1
 INC sunw
 BNE sunl7

.sunl1a

 JMP sunl1

.sunend

 JMP sunrow             \ Draw what is left of the last character row

.sunodd

 STA T                  \ Set (T A) = 2A + 1
 LDA #0
 STA P+1
 LDA T
 SEC
 ROL A
 ROL P+1
 LDX P+1
 STX T
 RTS

.sune

 LDX #7                 \ Mark all eight lines as being empty
 LDA #0

.sune1

 STA SUNX1,X
 STA SUNX2,X
 DEX
 BPL sune1
 RTS

.suncpu

 LDX #7                 \ Draw all eight lines in the normal way

.sunr3

 STX CNT2
 JSR suny1
 LDA SUNX1,X
 STA X1
 LDA SUNX2,X
 STA X2
 JSR HLOIN
 LDX CNT2
 DEX
 BPL sunr3

.sunr4

 JSR sune
 LDY sunysv
 RTS

.sunrow

 STY sunysv             \ Draw the character row above which line Y sits
 INY
 TYA
 AND #%11111000
 CPY #1                 \ (or the first row, if we have reached the top)
 BNE P%+4
 LDA #0
 STA suny
 JMP suncpu

.suny1

 TXA
 ORA suny
 STA Y1
 RTS

.RTS2

 RTS

