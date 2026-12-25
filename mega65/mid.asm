.MIDDLE

 JSR GENTAB             \ Draw a frame that is A/256 of the way from the last state of
                        \ the game to the current one. ATL is now the table for
                        \ multiplying by A
 LDA #$C0
 STA DBF
 JSR BEGF
 JSR STARPOS
 LDX #0

.mid1

 STX SHI                \ Go through the ships and planets that were drawn, starting
                        \ with the furthest away
 CPX NREC
 BCC P%+5
 JMP mid9
 LDA ORDER,X
 TAX
 STX SHN
 TXA
 CLC
 ADC #$A0
 STA RECPG
 LDA RTYP,X
 STA TYPE
 BMI P%+7               \ If a ship has just been removed then the others' line heaps
 LDA HEAPOK             \ have moved, so we don't know where to find them. MORPH
 BEQ mid12              \ doesn't need them
 LDA RSLT,X             \ If we know where all its corners were on the screen in both
 BPL P%+8               \ states then there is a quicker way
 JSR MORPH
 JMP mid6
 LDA #0                 \ Fetch where it used to be, as seen in this view
 JSR FETCH
 JSR PLUT
 LDX #26
.mid2
 LDA INWK,X
 STA PV,X
 DEX
 BPL mid2
 LDA #$80               \ Fetch where it is now
 JSR FETCH

 LDX #6                 \ Interpolate the coordinates
.mid3
 JSR LERP24
 DEX
 DEX
 DEX
 BPL mid3
 LDX #16                \ Interpolate the orientation
.mid4
 STX CNT
 LDA PV+10,X
 LDY INWK+10,X
 JSR LERP8
 CPX #$30               \ A big change means that TIDY has turned the vector around, so
 LDX CNT                \ don't go through all the shapes in between
 BCS P%+4
 STA INWK+10,X
 DEX
 DEX
 BPL mid4

 LDA TYPE
 BMI mid5
 ASL A
 TAY
 LDA XX21-2,Y
 STA XX0
 LDA XX21-1,Y
 STA XX0+1
 LDA INWK+31            \ If it is exploding then use the same cloud, which means
 AND #%00100000         \ taking away the 4 that DOEXP is about to add
 BEQ mid5
 LDY #1
 LDA (XX19),Y
 PHA
 SEC
 SBC #4
 STA (XX19),Y
 JSR LL9
 LDY #1
 PLA
 STA (XX19),Y
 JMP mid6

.mid5

 JSR LL9

.mid6

 JSR STAREND
 LDX SHI
 INX
 JMP mid1

.mid12

 LDA RSLT,X
 BPL mid6
 JSR MORPH
 JMP mid6

.mid9

 LDA #$0F
 STA PCOL
 JSR STARDRAW

 LDA BOLT               \ Are there any laser bolts to draw?
 ORA BOLT+1
 BEQ mid13
 LDY #$F0               \ The code for those is with TUNNEL
 JSR OVGET
 JSR LASDR
 LDY #$84
 JMP OVGET
.mid13
 RTS

.FETCH

 PHA                    \ Copy a ship from REU address A in page RECPG to INWK
 JSR REUIN
 PLA
 LDX #%10010001
 JSR GIDMA
 JMP REUOUT

.LERP8

 EOR #%10000000         \ A = A + (Y - A) * fraction, for sign-magnitude numbers,
 BMI ler1               \ with the size of the difference in X. First convert both
 EOR #%01111111         \ to positive numbers, where 128 is zero
 CLC
 ADC #1
.ler1
 STA P
 TYA
 EOR #%10000000
 BMI ler2
 EOR #%01111111
 CLC
 ADC #1
.ler2
 SEC
 SBC P
 PHP
 BCS ler3
 EOR #$FF
 ADC #1
.ler3
 TAX
 LDA ATH,X              \ A = X * fraction
 PLP
 BCS ler4
 EOR #$FF
 SEC
 ADC P
 JMP ler5
.ler4
 CLC
 ADC P
.ler5
 EOR #%10000000         \ Convert back to sign-magnitude
 BPL ler6
 EOR #%01111111
 CLC
 ADC #1
.ler6
 RTS

.LERP24

 LDA PV+2,X             \ The same for the 24-bit coordinate at INWK+X, moving from
 ASL A                  \ the one at PV+X. First convert to two's complement
 LDA PV,X
 STA K
 LDA PV+1,X
 STA K+1
 LDA PV+2,X
 AND #%01111111
 STA K+2
 BCC let1
 JSR NEGK
.let1
 LDA K                  \ K3 = old coordinate
 STA K3
 LDA K+1
 STA K3+1
 LDA K+2
 STA K3+2
 LDA INWK+2,X
 ASL A
 LDA INWK,X
 STA K
 LDA INWK+1,X
 STA K+1
 LDA INWK+2,X
 AND #%01111111
 STA K+2
 BCC let2
 JSR NEGK
.let2
 LDA K                  \ K = |new - old|, with the sign in U
 SEC
 SBC K3
 STA K
 LDA K+1
 SBC K3+1
 STA K+1
 LDA K+2
 SBC K3+2
 STA K+2
 STA U
 BPL let3
 JSR NEGK
.let3
 STX CNT
 LDA K+2                \ If the difference is large, work on the top two bytes
 STA K+3
 BEQ let4
 LDA K+1
 STA K
 LDA K+2
 STA K+1
.let4
 LDX K                  \ (K+1 K) = (K+1 K) * fraction
 LDY K+1
 LDA ATH,X
 CLC
 ADC ATL,Y
 STA K
 LDA ATH,Y
 ADC #0
 STA K+1
 LDA #0
 STA K+2
 LDA K+3                \ Put the top two bytes back where they belong
 BEQ let6
 LDA K+1
 STA K+2
 LDA K
 STA K+1
.let6
 BIT U
 BPL P%+5
 JSR NEGK
 LDX CNT
 LDA K                  \ K = old coordinate + K
 CLC
 ADC K3
 STA K
 LDA K+1
 ADC K3+1
 STA K+1
 LDA K+2
 ADC K3+2
 STA K+2
 PHP
 BPL P%+5
 JSR NEGK
 PLA                    \ Convert back to sign-magnitude, using the saved N flag
 AND #%10000000
 ORA K+2
 STA INWK+2,X
 LDA K
 STA INWK,X
 LDA K+1
 STA INWK+1,X
 RTS

.MORPH

 PHA
 LDA RCOL,X
 STA PCOL
 PLA
 AND #%00001111         \ Fetch the screen coordinates of the ship's corners, and
 STA T1                 \ which faces are visible
 LDA #LO(XX3)
 LDX #HI(XX3)
 LDY #0
 JSR mor7
 LDA #16
 STA REC+7
 LDA #XX2
 STA REC+2
 LDA #0
 STA REC+3
 LDA #%10010001
 JSR REUDO
 LDA #LO(FSHD)          \ And how bright they are
 LDX #HI(FSHD)
 JSR mor8
 LDA #LO(OX3)           \ And where the corners were before that
 LDX #HI(OX3)
 LDY #$10
 JSR mor7
 LDA #176
 STA REC+4
 LDA #LO(FSHO)
 LDX #HI(FSHO)
 JSR mor8
 JSR REUOUT
 JSR SHLERP
 LDA XX3+156
 STA XX4
 LDA TYPE
 ASL A
 TAY
 LDA XX21-2,Y
 STA XX0
 LDA XX21-1,Y
 STA XX0+1
 LDY #3
 LDA (XX0),Y
 JSR GETBODY
 LDY #16
 LDA (XX0),Y
 ASL A
 ASL A
 STA CNT
 LDA XX3                \ Until we find a corner that we can track, any others stay put
 STA CX
 LDA XX3+2
 STA CY
 LDX #0
 STX LV
 STX INWK+31

.mor1

 LDA XX3+3,X            \ Skip corners that aren't on any visible face
 CMP #$80
 BEQ mor3
 LDA OX3+3,X
 CMP #$80
 BEQ mor4
 STX LV
 LDA XX3,X
 STA CX
 LDA XX3+2,X
 STA CY
 JSR LERPC
 INX
 INX
 JSR LERPC
 INX
 INX
 BNE mor2

.mor3

 INX
 INX
 INX
 INX

.mor2

 CPX CNT
 BCC mor1
 LDA #%00001000         \ Draw the edges
 JMP LL74

.mor4

 LDY LV                 \ We don't know where this corner used to be, as it was out
 LDA CX                 \ of sight, so move it by the same amount as the last one
 SEC
 SBC XX3,Y
 JSR mor5
 LDA CY
 LDY LV
 SEC
 SBC XX3+2,Y
 JSR mor5
 JMP mor2

.mor5

 STA T                  \ XX3+X = XX3+X - A, where A is signed
 LDY #0
 ASL A
 BCC P%+3
 DEY
 STY U
 LDA XX3,X
 SEC
 SBC T
 STA XX3,X
 INX
 LDA XX3,X
 SBC U
 STA XX3,X
 INX
 RTS

.mor8

 STA REC+2
 STX REC+3
 LDA #16
 STA REC+7
 LDA #%10010001
 JMP REUDO

.mor7

 STA P                  \ Fetch 160 bytes to (X A) for the ship in slot T1, from this
 STY P+1                \ time round the loop (Y = 0) or the last (Y = $10)
 STX P+2
 JSR REUIN
 LDA P
 STA REC+2
 LDA P+2
 STA REC+3
 LDA PARP
 EOR P+1
 ORA T1
 STA REC+5
 LDY #1
 STY REC+6
 DEY
 STY REC+4
 STY REC+8
 STY REC+10
 LDA #160
 STA REC+7
 LDA #%10010001
 JSR REUDO
 RTS

.LERPC

 LDA XX3,X              \ XX3+X = OX3+X + (XX3+X - OX3+X) * fraction, for 16-bit
 SEC                    \ screen coordinates
 SBC OX3,X
 TAY
 LDA XX3+1,X
 SBC OX3+1,X
 BNE ler7
 LDA ATH,Y
 CLC
 ADC OX3,X
 STA XX3,X
 LDA OX3+1,X
 ADC #0
 STA XX3+1,X
 RTS
.ler7
 CMP #$FF               \ If it has moved a very long way then leave it where it is
 BNE ler8
 TYA
 EOR #$FF
 TAY
 LDA OX3,X
 CLC                    \ This takes away one too many, to make up for the one we
 SBC ATH,Y              \ didn't add to Y
 STA XX3,X
 LDA OX3+1,X
 SBC #0
 STA XX3+1,X
.ler8
 RTS

.NEGK

 LDA #0                 \ (K+2 K+1 K) = -(K+2 K+1 K)
 SEC
 SBC K
 STA K
 LDA #0
 SBC K+1
 STA K+1
 LDA #0
 SBC K+2
 STA K+2
 RTS

