MACRO MLT lo, hi, tl, th       \ (P+2 P+1) = (hi lo) * table / 256
 LDX lo
 LDY hi
 LDA th,X
 CLC
 ADC tl,Y
 STA P+1
 LDA th,Y
 ADC #0
 STA P+2
ENDMACRO

.MLS2

 LDX XX
 STX R
 LDX XX+1
 STX S

.MLS1

 TAX                    \ Set (A P) = ALP1 * A
 AND #%10000000
 STA T
 TXA
 AND #%01111111
 BEQ MU6
 TAX
 LDA ATL,X
 STA P
 LDA ATH,X
 ORA T
 RTS

.MU6

 STA P+1
 STA P
 RTS

.MLSB

 TAX                    \ Set (A P) = BET1 * A
 AND #%10000000
 STA T
 TXA
 AND #%01111111
 BEQ MU6
 TAX
 LDA BTL,X
 STA P
 LDA BTH,X
 ORA T
 RTS

MACRO SMALLROT flip
 LDA INWK+1,X           \ (S R) = X * (1 - 1/512)
@original 9164-9188
 LDA INWK,Y             \ (U P) = |Y| / 16
 STA P
@original 9197-9207
 STA U
 LDA INWK+1,Y
IF flip
 EOR #%10000000
ENDIF
 EOR RAT2
 AND #%10000000
 STA T
 EOR S
 BMI sr1
 LDA R
 CLC
 ADC P
 STA P
 LDA S
 ADC U
 ORA T
 JMP sr3
.sr1
 LDA P
 SEC
 SBC R
 STA P
 LDA S
 AND #%01111111
 STA S
 LDA U
 SBC S
 BCS sr2
 STA U
 LDA #1
 SBC P
 STA P
 LDA #0
 SBC U
 ORA #%10000000
.sr2
 EOR T
.sr3
ENDMACRO

.MVS5

 SMALLROT FALSE
 STA K+1
 LDA P
 STA K
 STX Q                  \ Swap X and Y over
 STY T
 LDX T
 LDY Q
 SMALLROT TRUE
 STA INWK+1,X
 LDA P
 STA INWK,X
 LDA K
 STA INWK,Y
 LDA K+1
 STA INWK+1,Y
 STX T                  \ Swap them back again
 STY Q
 LDX Q
 LDY T
 RTS


.GIWAIT

 JMP REUIN

.GETINF

 JSR GIWAIT             \ Copy the ship's data block from K% to INWK via the REU,
 JSR GIINF              \ as this is much quicker than copying it with the CPU. This
 LDA #0                 \ also gives SMOOTH a record of where it was before it moved
 LDX #%10010000
 JSR GIDMA2
 LDX #%10010001
 LDA #0
 JSR GIDMA
 JMP REUOUT

.PUTINF

 JSR GIWAIT             \ Copy it back again
 LDA #$40
 LDX #%10010000
 JSR GIDMA
 JSR GIINF
 LDA #$40
 LDX #%10010001
 JSR GIDMA2
 JMP REUOUT

.GIINF

 LDA INF
 STA REC+2
 LDA INF+1
 STA REC+3
 RTS

.GIDMA

 LDY #INWK              \ Copy a data block between INWK and address A in page RECPG
 STY REC+2              \ of the REU, using command X
 LDY #0
 STY REC+3

.GIDMA2

 STA REC+4
 LDY RECPG
 STY REC+5
 LDY #NI%
 STY REC+7
 LDY #0
 STY REC+6
 STY REC+8
 STY REC+10
 TXA
 JMP REUDO


.GETDIALS

 JSR REUIN              \ Fetch a clean dashboard from the REU
 LDX #$56
 LDY #$E0
 LDA #0
 JSR DMASET
 LDA #$80
 STA REC+2
 LDA #LO(560)
 STA dmalen
 LDA #HI(560)
 STA dmalen+1
 LDX #4
 LDA #%10010001
 JSR DMALOOP
 JMP REUOUT

.GETMUS

 LDY musreq             \ Fetch the tune whose page in the REU is in musreq, if it
 CPY musnow             \ isn't already in the buffer
 BEQ gmu1
 STY musnow
 JSR REUIN
 LDY musnow
 LDX #HI(musicstart+1)
 LDA #0
 JSR DMASET
 LDA #LO(musicstart+1)
 STA REC+2
 LDA #LO(587)
 STA dmalen
 LDA #HI(587)
 STA dmalen+1
 LDX #5
 LDA #%10010001
 JSR DMALOOP
 JMP REUOUT

.gmu1

 RTS
