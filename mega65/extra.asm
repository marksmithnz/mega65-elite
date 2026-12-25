\ ******************************************************************************
\
\       Multiplication by the roll and pitch rates (new in the REU version)
\
\ ------------------------------------------------------------------------------
\
\ Every ship, planet and stardust particle is rotated by the same two angles in
\ each frame, ALP1 (roll) and BET1 (pitch), which are both in the range 0 to 31.
\ The REU contains a multiplication table for each of these 32 values, and ABTAB
\ fetches the two that we need whenever our roll or pitch rate changes.
\
\ ******************************************************************************

.ABTAB

 LDA ALP1               \ Make sure we have the right tables
 CMP ATNOW
 BNE abt1
 LDA BET1
 CMP BTNOW
 BNE abt2
 RTS

.abt1

 STA ATNOW
 LDX #HI(ATL)
 JSR abt3
 LDA BET1
 CMP BTNOW
 BEQ abt4

.abt2

 STA BTNOW
 LDX #HI(BTL)

.abt3

 ASL A                  \ Fetch the 512-byte table for multiplying by A to page X
 ORA #$C0

.GETTAB

 STA T
 JSR REUIN
 LDY T
 LDA #1
 JSR DMASET
 LDA #0
 STA REC+7
 LDA #2
 STA REC+8
 LDA #%10000001
 JSR REUDO
 JMP REUGO

.abt4

 RTS

MACRO VROT src, dst, sgn, flip, tl, th
 LDA INWK+src+1,X       \ dst = dst +/- src_hi * table
IF flip
 EOR #%10000000
ENDIF
 EOR sgn
 AND #%10000000
 STA T
 LDA INWK+src+1,X
 AND #%01111111
 TAY
 LDA T
 EOR INWK+dst+1,X
 BMI vr1
 LDA INWK+dst,X
 CLC
 ADC tl,Y
 STA INWK+dst,X
 LDA INWK+dst+1,X
 ADC th,Y
 ORA T
 STA INWK+dst+1,X
 JMP vr3
.vr1
 LDA tl,Y
 SEC
 SBC INWK+dst,X
 STA P
 LDA INWK+dst+1,X
 AND #%01111111
 STA U
 LDA th,Y
 SBC U
 BCS vr2
 STA U
 LDA #1
 SBC P
 STA P
 LDA #0
 SBC U
 ORA #%10000000
.vr2
 EOR T
 STA INWK+dst+1,X
 LDA P
 STA INWK+dst,X
.vr3
ENDMACRO

.MVS4

 STY YSAV2              \ Rotate the vector at INWK+Y by our roll and pitch
 TYA
 TAX
 LDA ALP1
 BNE P%+5
 JMP mvs1
 VROT 0, 2, ALPHA, TRUE, ATL, ATH
 VROT 2, 0, ALPHA, FALSE, ATL, ATH

.mvs1

 LDA BET1
 BNE P%+5
 JMP mvs2
 VROT 4, 2, BETA, TRUE, BTL, BTH
 VROT 2, 4, BETA, FALSE, BTL, BTH

.mvs2

 LDY YSAV2
 RTS

.ATNOW EQUB $FF
.BTNOW EQUB $FF


.LL9T

 LDA #$80               \ Draw a ship, making sure that a text screen never shows it when
 STA thold              \ it's only half drawn
 STA tship
 JSR LL9
 LDA #0
 STA thold
 ASL tpend
 BCC lt91
 PHP
 SEI
 LDA #255
 STA tmax
 LDA #24
 STA trows
 JSR TXTCONV
 PLP
.lt91
 RTS

.thold  EQUB 0          \ Bit 7 is set while we are drawing a ship
.tpend  EQUB 0          \ Bit 7 is set if there was a screen refresh in that time
.tship  EQUB 0          \ Bit 7 is set if this screen has a ship on it
.tmax   EQUB 60
.trows  EQUB 24

\ ******************************************************************************
\
\       Name: TEXSET
\    Summary: Choose the texture for the colour in FACECOL. C is set if there isn't one
\
\ ******************************************************************************

.TEXSET

 LDX #$81               \ See elite-m65-texgen.asm
 LDA FACECOL
 AND #$F0
 CMP #$E0
 BEQ txs1
 INX
 CMP #$70
 BEQ txs1
 INX
 CMP #$10
 SEC
 BNE txs2
.txs1
 STX dl_tx1+2
 LDA FACECOL
 AND #$0F
 STA tx1b
 CLC
.txs2
 RTS

\ ******************************************************************************
\
\       Name: TEXOFF
\    Summary: Move along to the part of the tile that goes in the middle of this face,
\             which is in the list of faces in fours: across * 16 + down. And
\             work out how many rows to do
\
\ ******************************************************************************

.TEXOFF

 LDX tmip               \ The smaller versions don't need as many rows
 LDA trowh,X
 ASL A
 STA txn
 STA txro+1
 EQUB $3A              \ DEC A
 STA txd9+1
 LDY #4
 LDA (fptr),Y
 CLC
 ADC #5
 TAY
 LDA (fptr),Y
 AND #15
 STA txc
 LDA (fptr),Y
 LSR A
 LSR A
 LSR A
 LSR A
 BIT tori               \ Are the rows the columns?
 BPL txo3
 LDY txc
 STA txc
 TYA
.txo3
 LDY tmip               \ The smaller versions are a half and a quarter of the size
.txo1
 CPY #2
 BEQ txo2
 ASL A
 ASL txc
 INY
 BNE txo1
.txo2
 CLC
 ADC TV+tU+2
 STA TV+tU+2
 LDA txc
 CLC
 ADC txr0
 TAX                    \ X = the first row
 RTS


