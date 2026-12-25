
\ Set up the parts of the MEGA65 that only need doing once. I/O is paged in

.M65SETUP

 LDA $D070              \ Load the palette into bank 1
 STA OLDPALL
 AND #%00111111
 ORA #%01000000
 STA $D070
 LDX #0
.mst1
 LDA palr,X
 STA $D100,X
 LDA palg,X
 STA $D200,X
 LDA palb,X
 STA $D300,X
 INX
 BNE mst1
 LDA OLDPALL
 STA $D070

 MAPB = $E000           \ This is not in use yet

 LDX #$10               \ Make the two screen maps, for banks 4 and 5
 LDA #$40
 JSR mapit
 LDX #$14
 LDA #$48
 JSR mapit
 INC mtext              \ And one for the text screens, which goes to $1D000
 LDX #$10
 LDA #$50
 JSR mapit
 LDA #HI(MAPB)          \ Copy them to $1B000 and $1B800, and clear the colour RAM,
 \ with a chain of DMA jobs
 LDA #0
 STA $D702
 STA $D704
 LDA #HI(dm1)
 STA $D701
 LDA #LO(dm1)
 STA $D705
 RTS

.mapit

 STX mapc+1             \ X = high byte of the first character number of the view, and
 STA mapd+1             \ A = high byte of where to put the map, less MAPB
 LDA #0
 STA mrow

.map1

 LDA #0
 STA mcol
 LDA mrow               \ PT = start of this row, which is 80 bytes long
 STA PT
 LDA #0
 STA PT+1
 LDX #4
.map2
 ASL PT
 ROL PT+1
 DEX
 BNE map2
 LDA PT
 STA HP
 LDA PT+1
 STA HP+1
 ASL PT
 ROL PT+1
 ASL PT
 ROL PT+1
 LDA PT
 CLC
 ADC HP
 STA PT
 LDA PT+1
 ADC HP+1
 CLC
.mapd
 ADC #0
 CLC
 ADC #HI(MAPB)-$40
 STA PT+1

.map3

 LDA mrow               \ (X A) = character
 CMP #18
 BCC map4
 CMP #24
 BEQ map5
 LDX mtext              \ The text screens have struts all the way down
 BEQ map5
 LDX mcol
 CPX #4
 BCC map4
 CPX #36
 BCC map5
.map4
 LDA mcol
 CMP #4
 BCC map6
 CMP #36
 BCS map7
 SBC #3                 \ (C is clear, so this takes away four)
 STA HP                 \ In the space view: column * 18 + row
 LDA #0
 STA HP+1
 LDA HP
 ASL A
 ASL A
 ASL A
 ROL HP+1
 CLC
 ADC HP
 BCC P%+4
 INC HP+1
 ASL A
 ROL HP+1
 CLC
 ADC mrow
 BCC P%+4
 INC HP+1
 PHA
 LDA HP+1
 CLC
.mapc
 ADC #0
 TAX
 PLA
 JMP map9
.map5
 SEC
 SBC #18                \ In the dashboard: $1240 + (row - 18) * 40 + column
 STA HP
 LDA #0
 STA HP+1
 LDA HP
 ASL A
 ASL A
 CLC
 ADC HP
 ASL A
 ASL A
 ASL A
 ROL HP+1
 CLC
 ADC mcol
 BCC P%+4
 INC HP+1
 CLC
 ADC #$40
 PHA
 LDA HP+1
 ADC #$12
 TAX
 PLA
 JMP map9
.map7
 SBC #32                \ Struts on either side, with a joint on every sixth row
.map6
 STA HP
 LDX mrow
 LDA mjoint,X
 CLC
 ADC HP
 LDX #$07
.map9
 PHA
 LDA mcol
 ASL A
 TAY
 PLA
 STA (PT),Y
 INY
 TXA
 STA (PT),Y
 INC mcol
 LDA mcol
 CMP #40
 BEQ P%+5
 JMP map3
 INC mrow
 LDA mrow
 CMP #25
 BEQ P%+5
 JMP map1
 RTS

.mjoint EQUB 12, 12, 4, 12, 12, 12, 12, 12, 4, 12, 12, 12, 12, 12, 4, 12, 12, 12, 12, 12, 4, 12, 12, 12
.mtext  EQUB 0
.mrow   EQUB 0
.mcol   EQUB 0

.OLDPALL EQUB 0

.dm1    EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW 2000, MAPB+$1000
        EQUB 0
        EQUW $D000
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW 4096, MAPB
        EQUB 0
        EQUW $B000
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW 192, TILES
        EQUB 0
        EQUW $C000
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, $FF, 0
        EQUB 3
        EQUW 2000, 0
        EQUB 0
        EQUW $0800
        EQUB 8
        EQUW 0

 INCLUDE "1-source-files/main-sources/elite-m65-data.asm"
