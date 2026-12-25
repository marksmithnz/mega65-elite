\ ******************************************************************************
\
\       Name: TUNNEL
\       Type: Subroutine
\   Category: Drawing circles
\    Summary: Fly through the docking bay or a hyperspace tunnel. This shares its
\             memory with other code, see HFS1
\
\ ******************************************************************************

.TUNNEL

 LDX #%10010000         \ Drawing uses zero page, so save it
 JSR ZPDMA
 LDA #0
 STA NODRAW
 JSR DASHBOARD
 LDX #90                \ 90 frames for launching or docking,
 LDA STP                \ or 50 for hyperspace
 CMP #8
 BEQ P%+4
 LDX #50
 STX TNLEFT

.tun1

 JSR CLEARVIEW
 LDA STP
 CMP #8
 BNE tun2
 JSR TNBAY
 LDA #6
 BNE tun3
.tun2
 JSR TNHYP
 LDA #9
.tun3
 CLC                    \ Move forwards
 ADC TNPOS
 STA TNPOS
 LDX #%10010001
 JSR ZPDMA
 JSR SHOWVIEW
 DEC TNLEFT
 BNE tun1
 DEC NODRAW             \ Wait for the first proper frame, as DBON does
 RTS

\ ------------------------------------------------------------------------------
\ The docking bay's corridor. It's as wide as the screen where we are, and it's lined
\ with a texture of its own: see elite-m65-texgen.asm. Everything in a column of a wall
\ is the same distance away, and so is everything in a row of the floor, so the DMA
\ controller can do each of those in one go
\ ------------------------------------------------------------------------------

.TNBAY

 LDA TNLEFT             \ TNE = how far away the end is = 52 + 5 * frames left, where the
 STA TNE                \ walls are 64 high and leave the screen at 57
 LDX #0
 STX TNE+1
 ASL A
 ROL TNE+1
 ASL A
 ROL TNE+1
 ADC TNE
 BCC P%+5
 INC TNE+1
 CLC
 ADC #52
 STA TNE
 BCC P%+5
 INC TNE+1
 LDA #0                 \ TNP = how far we've come = 512 - TNE
 SEC
 SBC TNE
 STA TNP
 LDA #2
 SBC TNE+1
 STA TNP+1

 LDA HBANK
 STA tnfb
 STA tncb
 STA tnwb

                        \ First stretch half of each row of the floor into TBUF, from the
                        \ middle outwards. TNK counts down from the middle of the screen
 STX TNK
 DEX
 STX TNJ
 LDA #100               \ TNW = 256 * how much of the row there is + 1
 STA TNW
 LDA #1
 STA TNW+1
.tnb1
 LDA TNK
 SEC
 ROL A
 LDX #LO(8192)
 LDY #HI(8192)
 JSR tndiv              \ TNZ = how far away it is
 STA TNZ
 STX TNZ+1
 ASL A                  \ TNQ = how far to go for each pixel
 STA TNQ
 TXA
 ROL A
 STA TNQ+1
 JSR tnfar
 BCS tnb3
 LDA TNK
 BIT TNJ                \ TNJ = the first row that isn't past the end
 BPL P%+5
 STA TNJ
 STA tnrd
 JSR TNDEP
 STA tnrs+1
 DEY                    \ The floor is darker than the walls
 DEY
 STY tnrb
 LDA #111               \ The middle is 57 along from the corner, which is at 54
.tnb2
 DEX
 BMI P%+5
 LSR A
 BPL tnb2
 STA tnrs
 LDA TNQ
 STA tnrf
 LDA TNQ+1
 STA tnri
 LDA TNW+1
 STA tnrn
 LDX #LO(dl_tnr)
 LDY #HI(dl_tnr)
 JSR DMALIST
.tnb3
 LDA TNW
 CLC
 ADC #LO(455)
 STA TNW
 LDA TNW+1
 ADC #HI(455)
 STA TNW+1
 INC TNK
 LDA TNK
 CMP #72
 BNE tnb1

                        \ Now go inwards from both sides of the screen
 LDA #127
 STA TNI
 LDA #LO(18488)         \ TNH = 256 * half the height of the wall
 STA TNH
 LDA #HI(18488)
 STA TNH+1
 LDA #LO($1000+TROWS*127)
 STA TNT                \ TNT = where this column is in TBUF
 LDA #HI($1000+TROWS*127)
 STA TNT+1
.tnc1
 LDA TNI
 SEC
 ROL A
 LDX #LO(29127)
 LDY #HI(29127)
 JSR tndiv
 STA TNQ
 STX TNQ+1
 PHA
 TXA
 LSR A
 STA TNZ+1
 PLA
 ROR A
 STA TNZ
 LDA TNH+1              \ TNB = first row of the floor that we can see
 CMP TNJ
 BCS P%+5
 LDA TNJ
 STA TNB
 JSR tnfar
 ROR TNA                \ Bit 7 of TNA is set if it's past the end
 BMI tnc3
 LDA TNZ                \ Is this part of the billboard?
 CLC
 ADC TNP
 STA TNX
 LDA TNZ+1
 ADC TNP+1
 TAX
 LDA TNX
 SEC
 SBC #LO(BILLBD)
 TAY
 TXA
 SBC #HI(BILLBD)
 STA TNX+1
 STY TNX
 LDA #15
 STA tnwk
 BIT TNX
 BMI tnc2
 LDY TNX+1
 BNE tnc2
 LDY TNX
 JSR tnwall             \ That's on the left
 JSR TNDEP
 STY tnwk
 TAY
 JMP tnc4
.tnc2
 JSR TNDEP
 STY tnwk
 TAY
 JSR tnwall
.tnc4
 JSR tnwal2
.tnc3
 LDA TNI                \ Left and right again, for the floor and ceiling
 EOR #$7F
 JSR tnflr
 LDA TNI
 ORA #$80
 JSR tnflr
 LDA TNH
 SEC
 SBC #144
 STA TNH
 BCS P%+5
 DEC TNH+1
 LDA TNT
 SEC
 SBC #TROWS
 STA TNT
 BCS P%+5
 DEC TNT+1
 DEC TNI
 BMI P%+5
 JMP tnc1
 RTS

.tnwall

 STY tnws               \ Do column TNI on the left, from page Y. TNQ is how far to go for
                        \ each pixel
 LDA TNI
 EOR #$7F
 BPL tnw1

.tnwal2

 STY tnws               \ The same on the right, returning with the same Y
 LDA TNI
 ORA #$80
.tnw1
 JSR tncol
 LDA TNQ
 STA tnwf
 LDA TNQ+1
 STA tnwi
 LDA TNH+1
 ASL A
 STA tnwn
 LDA #72
 SEC
 SBC TNH+1
 JSR tnrow
 STA tnwd
 STX tnwd+1
 LDX #LO(dl_tnw)
 LDY #HI(dl_tnw)
 JSR DMALIST
 LDY tnws
 RTS

.tnflr

 JSR tncol              \ Copy from row TNB down to column A of the floor and ceiling
 LDA #72
 SEC
 SBC TNB
 BEQ tnf1               \ There might not be any of it left
 BCC tnf1
 STA tnfn
 STA tncn
 LDA TNT
 CLC
 ADC TNB
 STA tnfs
 STA tncs
 LDA TNT+1
 ADC #0
 STA tnfs+1
 STA tncs+1
 LDA #72
 CLC
 ADC TNB
 JSR tnrow
 STA tnfd
 STX tnfd+1
 LDA #71
 SEC
 SBC TNB
 JSR tnrow
 STA tncd
 STX tncd+1
 LDX #LO(dl_tnf)
 LDY #HI(dl_tnf)
 JMP DMALIST

.tncol

 PHA                    \ TNC = address of the top of column A of the screen
 LSR A
 LSR A
 LSR A
 TAX
 PLA
 AND #7
 ORA collo,X
 STA TNC
 LDA colhi,X
 STA TNC+1
.tnf1
 RTS

.tnrow

 LDX #0                 \ (X A) = TNC + 8 * A
 STX TNS
 ASL A
 ROL TNS
 ASL A
 ROL TNS
 ASL A
 ROL TNS
 ADC TNC
 PHA
 LDA TNS
 ADC TNC+1
 TAX
 PLA
 RTS

.tnfar

 LDA TNZ                \ Set the C flag if TNZ >= TNE
 CMP TNE
 LDA TNZ+1
 SBC TNE+1
 RTS

.tndiv

 PHA                    \ (X A) = (Y X) / A
 JSR REUIN
 STX $D770
 STY $D771
 LDX #5
 LDA #0
.tnd1
 STA $D772,X
 DEX
 BPL tnd1
 PLA
 STA $D774
 NOP
 NOP
.tnd2
 BIT $D70F
 BMI tnd2
 LDX $D76D
 LDA $D76C
 PHA
 JSR REUOUT
 PLA
 RTS

.TNDEP

 LDX #2                 \ X = which version of the texture to use, 0 to 2
 LDA TNZ+1
 BNE tne1
 LDA TNZ
 CMP #200
 BCS tne1
 DEX
 CMP #100
 BCS tne1
 DEX
.tne1
 LDA TNZ+1              \ Y = how bright it is, which is less when it's further away
 LSR A
 LDA TNZ
 ROR A
 LSR A
 LSR A
 LSR A
 LSR A
 EOR #$FF
 CLC
 ADC #12
 CMP #4
 BCS P%+4
 LDA #4
 TAY
 LDA TNZ                \ A = page of the texture
 CLC
 ADC TNP
 AND #63
 CPX #1
 BCC tne2
 LSR TNQ+1              \ Take smaller steps too
 ROR TNQ
 LSR A
 CPX #2
 BCC tne2
 LSR TNQ+1
 ROR TNQ
 LSR A
.tne2
 ORA tnpg,X
 RTS

.tnpg   EQUB $80, $C0, $E0

.dl_tnr EQUB $0B, $80, $85, $81, $FF
        EQUB $82
.tnrf   EQUB 0
        EQUB $83
.tnri   EQUB 0
        EQUB $85, TROWS, 0
        EQUB $10
.tnrn   EQUW 0
.tnrs   EQUW 0
.tnrb   EQUB 0
.tnrd   EQUW $1000
        EQUB 8
        EQUB 0
        EQUW 0

.dl_tnw EQUB $0B, $80, $85, $81, 0
        EQUB $82
.tnwf   EQUB 0
        EQUB $83
.tnwi   EQUB 0
        EQUB $85, 8, 0
        EQUB 0
.tnwn   EQUW 0
        EQUB 0
.tnws   EQUB 0
.tnwk   EQUB 0
.tnwd   EQUW 0
.tnwb   EQUB 0
        EQUB 0
        EQUW 0

.dl_tnf EQUB $0B, $80, $FF, $81, 0, $85, 8, 0
        EQUB 4
.tnfn   EQUW 0
.tnfs   EQUW 0
        EQUB 8
.tnfd   EQUW 0
.tnfb   EQUB 0
        EQUB 0
        EQUW 0
        EQUB $0B, $80, $FF, $81, 0, $85, 8, 0
        EQUB $20               \ Upwards
.tncn   EQUW 0
.tncs   EQUW 0
        EQUB 8
.tncd   EQUW 0
.tncb   EQUB 0
        EQUB 0
        EQUW 0

.TNHYP

 JSR REUIN              \ Eight rings
 LDA #0
 STA $D771
 STA $D772
 STA $D773
 STA $D775
 STA $D776
 STA $D777
 JSR REUOUT
 LDA #7
.thy1
 STA TNK
 ASL A
 ASL A
 ASL A
 ASL A
 ASL A
 CLC
 ADC TNPOS
 PHA
 LSR A
 LSR A
 LSR A
 LSR A
 STA PCOL
 LDA TNK
 AND #3
 TAX
 LDA PCOL
 CMP #3
 BCS P%+4
 LDA #3
 ORA thue,X
 STA PCOL
 PLA
 LSR A
 LSR A
 TAX
 LDA tsize,X
 STA TNW
 LDA #0
 STA TNI
 JSR ringat             \ Each has sixteen sides
.thy2
 LDX #3
.thy3
 LDA BXX,X
 STA BXO,X
 DEX
 BPL thy3
 INC TNI
 JSR ringat
 LDX #1
.thy4
 LDA BXO,X
 STA XX15,X
 LDA BXO+2,X
 STA XX15+2,X
 LDA BXX,X
 STA XX15+4,X
 LDA BXX+2,X
 STA XX12,X
 DEX
 BPL thy4
 JSR LL145
 BCS P%+5
 JSR LL30
 LDA TNI
 CMP #16
 BNE thy2
 DEC TNK
 LDA TNK
 BPL thy1

 LDA #15                \ And sixteen streaks of light
.thy5
 STA TNI
 TAX
 LDA tstrk,X
 CLC
 ADC TNPOS
 CLC
 ADC TNPOS
 STA TNK
 LSR A
 LSR A
 TAX
 LDA tsize,X
 STA TNW
 JSR ringat
 LDX #1
.thy6
 LDA BXX,X
 STA XX15,X
 LDA BXX+2,X
 STA XX15+2,X
 DEX
 BPL thy6
 LDA TNW                \ Each is a sixth as long as its distance from the middle
 LSR A
 LSR A
 LSR A
 ADC TNW
 BCC P%+4
 LDA #255
 STA TNW
 JSR ringat
 LDX #1
.thy7
 LDA BXX,X
 STA XX15+4,X
 LDA BXX+2,X
 STA XX12,X
 DEX
 BPL thy7
 LDA TNK
 LSR A
 LSR A
 LSR A
 LSR A
 ORA #$E0
 STA PCOL
 JSR LL145
 BCS P%+5
 JSR LL30
 LDA TNI
 SEC
 SBC #1
 BPL thy5
 RTS

.ringat

 JSR REUIN              \ BXX, BXX+2 = point TNI on a circle of radius TNW
 LDA TNI
 AND #15
 TAX
 LDA tring,X
 LDY #128
 LDX #0
 JSR trg1
 LDA TNI
 CLC
 ADC #12
 AND #15
 TAX
 LDA tring,X
 LDY #72
 LDX #2
 JSR trg1
 JMP REUOUT

.trg1

 STA TNX                \ BXX+X = Y + TNW * A, where A is sign-magnitude
 STY TNY
 ASL A
 PHP
 STA $D774
 LDA TNW
 STA $D770
 LDA $D779
 PLP
 BCS trg2
 ADC TNY
 STA BXX,X
 LDA #0
 ADC #0
 STA BXX+1,X
 RTS
.trg2
 STA TNX
 LDA TNY
 SBC TNX
 STA BXX,X
 LDA #0
 SBC #0
 STA BXX+1,X
 RTS

.tsize

FOR I%, 0, 63
 EQUB INT(4 * EXP(I% * LN(62) / 63) + 0.5)
NEXT

.tring

FOR I%, 0, 15           \ Cosines, with the sign in bit 7
 EQUB INT(127 * ABS(COS(I% * PI / 8)) + 0.5) + 128 * -(I% > 4 AND I% < 12)
NEXT

.tstrk

 EQUB 0, 150, 64, 220, 33, 180, 110, 10, 240, 90, 200, 50, 130, 20, 165, 77

.thue   EQUB $B0, $A0, $90, $80

 BILLBD = 300           \ How far along the billboard is

.TNLEFT EQUB 0
.TNPOS  EQUB 0
.TNC    EQUW 0
.TNS    EQUB 0
.TNI    EQUB 0
.TNJ    EQUB 0
.TNK    EQUB 0
.TNW    EQUW 0
.TNH    EQUW 0
.TNA    EQUB 0
.TNB    EQUB 0
.TNE    EQUW 0
.TNP    EQUW 0
.TNQ    EQUW 0
.TNT    EQUW 0
.TNZ    EQUW 0
.TNX    EQUW 0
.TNY    EQUW 0
.BXX    SKIP 4
.BXO    SKIP 4
