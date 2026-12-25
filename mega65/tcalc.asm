.TCALC

 LDA PXL+1              \ TT = pixels in lines * 3 / 8
 STA TT+1
 LDA PXL
 ASL A
 ROL TT+1
 CLC
 ADC PXL
 STA TT
 LDA TT+1
 ADC PXL+1
 STA TT+1
 LDX #3
.tca1
 LSR TT+1
 ROR TT
 DEX
 BNE tca1
 LDA NLN                \ + 4 for each line
 LDX #0
 STX T
 ASL A
 ROL T
 ASL A
 ROL T
 CLC
 ADC TT
 STA TT
 LDA TT+1
 ADC T
 STA TT+1
 LDX #4                 \ Add the time for each thing that we have counted
.tca2
 LDY SCLR1,X
 BEQ tca4
.tca3
 LDA TT
 CLC
 ADC timel,X
 STA TT
 LDA TT+1
 ADC timeh,X
 STA TT+1
 DEY
 BNE tca3
.tca4
 DEX
 BPL tca2
 LDA ALP1               \ Add the time for everything else, which includes a bit more
 ORA BET1               \ for each ship if we are turning
 BEQ tca6
 LDA NREC
 ASL A
 ASL A
 ASL A
 ASL A
.tca6
 CLC
 ADC #105
 BCC P%+5
 INC TT+1
 CLC
 ADC TT
 STA TT
 BCC P%+5
 INC TT+1
 LDA TT                 \ The original never took less than two screen refreshes
 CMP #LO(FRAMECAP*77+20)
 LDA TT+1
 SBC #HI(FRAMECAP*77+20)
 BCS tca5
 LDA #LO(FRAMECAP*77)
 STA TT
 LDA #HI(FRAMECAP*77)
 STA TT+1
.tca5
 JMP GLIDE

.timel  EQUB 22, 30, 70, 235, LO(634)
.timeh  EQUB 0, 0, 0, 0, HI(634)

.ZPDMA

 STX T                  \ Copy zero page to or from the REU, using command X
 JSR REUIN
 LDX #0
 LDY #$92
 LDA #0
 JSR DMASET
 LDA #2
 STA REC+2
 LDA #$C0
 STA REC+7
 LDA #0
 STA REC+8
 LDA T
 JSR REUDO
 JMP REUOUT

.NOW

 JSR SPDIN              \ (Y A) = the time
 JSR CLOCK
 PHA
 JSR SPDOUT
 PLA
 RTS

