\ ******************************************************************************
\
\       REU set-up (new in the REU version)
\
\ ******************************************************************************

 REC = $03F0            \ These must match the values in elite-source.asm
 REUDO = $0328
 INCLUDE "1-source-files/main-sources/elite-m65-addr.asm"
 BODY% = $D340          \ These must match the values in elite-source.asm
 HI1% = $D5B0
 BUF% = $C000           \ Workspace for building each unpacked blueprint
 PT = ZP                \ Pointer into the packed blueprint
 HP = ZP2               \ Pointer to the ship's new header

.REUSETUP

 LDA L1                 \ Page in the I/O registers
 AND #%11111000
 ORA #%00000101
 STA L1

 LDX #0                 \ Copy REUDO to page 3
.cor1
 LDA CORE,X
 STA REUDO,X
 INX
 CPX #COREEND-CORE
 BNE cor1
 JSR M65SETUP

 LDA #LO(DIALS)         \ Save the dashboard in bank 0 at $E000
 LDX #HI(DIALS)
 LDY #$E0
 JSR stash
 EQUW 2240

 LDA #LO(filler)        \ Save the byte for filling in the sun at $EF00
 LDX #HI(filler)
 LDY #$EF
 JSR stash
 EQUW 1

 LDA #LO(OVL2)          \ And the start-up code
 LDX #HI(OVL2)
 LDY #$8B
 JSR stash
 EQUW $700

 LDA #LO(OVL3)          \ And the tunnels
 LDX #HI(OVL3)
 LDY #$F0
 JSR stash
 EQUW $700

 LDA #LO(TUNE1)         \ Save the two tunes at $C000 and $D000
 LDX #HI(TUNE1)
 LDY #$C0
 JSR stash
 EQUW 2935
 LDA #LO(TUNE2)
 LDX #HI(TUNE2)
 LDY #$D0
 JSR stash
 EQUW 2935

 LDA L1                 \ Page out everything but RAM
 AND #%11111000
 ORA #%00000100
 STA L1

 LDX #0                 \ Copy the tables at the start of the ship data
.uns1
 LDA SHIPS,X
 STA D%,X
 INX
 CPX #$A5
 BNE uns1

 LDX #0                 \ Copy the code that lives under the I/O registers
.uns2
 LDA HI1,X
 STA HI1%,X
 LDA HI1+$100,X
 STA HI1%+$100,X
 LDA HI1+$200,X
 STA HI1%+$200,X
 LDA HI1+$300,X
 STA HI1%+$300,X
 LDA HI3,X
 STA $DEF0,X
 INX
 BNE uns2

 LDA #LO(E000)          \ Copy the MEGA65 code to $E000
 STA PT
 LDA #HI(E000)
 STA PT+1
 LDA #0
 STA HP
 LDA #$E0
 STA HP+1
 LDY #0
.uns3
 LDA (PT),Y
 STA (HP),Y
 INY
 BNE uns3
 INC PT+1
 INC HP+1
 LDA HP+1
 CMP #$F7
 BNE uns3
 LDA OLDPALL
 STA OLDPALA
 LDX #7                 \ And set up the sprite pointers
.uns4
 LDA sprptr,X
 STA $DFF8,X
 DEX
 BPL uns4

 LDA #LO(D%+$A5)        \ Now unpack the blueprints one at a time
 STA HP
 LDA #HI(D%+$A5)
 STA HP+1
 LDA #0
 STA shipno

.unl1

 LDA shipno
 ASL A
 TAX
 LDA SHIPS,X
 STA PT
 LDA SHIPS+1,X
 SEC
 SBC #HI(D%)
 CLC
 ADC #HI(SHIPS)
 STA PT+1
 LDA PT
 CLC
 ADC #LO(SHIPS)
 STA PT
 BCC P%+4
 INC PT+1

 LDA HP                 \ Point the lookup table to the new header
 STA D%,X
 LDA HP+1
 STA D%+1,X

 LDY #19                \ Copy the 20-byte header
.unl2
 LDA (PT),Y
 STA (HP),Y
 DEY
 BPL unl2

 LDY #3                 \ Calculate the addresses of the edges and faces
 LDA (PT),Y
 CLC
 ADC PT
 STA eptr
 LDY #16
 LDA (PT),Y
 ADC PT+1
 STA eptr+1
 LDY #4
 LDA (PT),Y
 CLC
 ADC PT
 STA fptr
 LDY #17
 LDA (PT),Y
 ADC PT+1
 STA fptr+1
 LDY #8
 LDA (PT),Y
 STA vcnt
 INY
 LDA (PT),Y
 STA ecnt
 LDY #12
 LDA (PT),Y
 LSR A
 LSR A
 STA fcnt

 LDY #3                 \ Replace the edge offset with the ship's page in the REU
 LDA shipno
 ASL A
 ASL A
 STA (HP),Y

 LDY #8                 \ Replace the high byte of the edge offset with the number of
 LDA (PT),Y             \ vertices
 LDX #0
 SEC
.unl4
 INX
 SBC #6
 BNE unl4
 TXA
 LDY #16
 STA (HP),Y

 LDA PT                 \ Unpack the vertices
 CLC
 ADC #20
 STA PT
 BCC P%+4
 INC PT+1
 LDX #0

.unv1

 LDY #0
 LDA (PT),Y
 STA BUF%,X
 INY
 LDA (PT),Y
 STA BUF%+40,X
 INY
 LDA (PT),Y
 STA BUF%+80,X
 INY
 LDA (PT),Y
 STA BUF%+120,X
 INY
 LDA (PT),Y
 AND #15
 STA BUF%+160,X
 LDA (PT),Y
 LSR A
 LSR A
 LSR A
 LSR A
 STA BUF%+200,X
 INY
 LDA (PT),Y
 AND #15
 STA BUF%+240,X
 LDA (PT),Y
 LSR A
 LSR A
 LSR A
 LSR A
 STA BUF%+280,X
 LDA PT
 CLC
 ADC #6
 STA PT
 BCC P%+4
 INC PT+1
 INX
 LDA vcnt
 SEC
 SBC #6
 STA vcnt
 BEQ unv2
 BCS unv1

.unv2

 LDA eptr               \ Unpack the edges
 STA PT
 LDA eptr+1
 STA PT+1
 LDX #0

.une1

 CPX ecnt
 BCS une2
 LDY #0
 LDA (PT),Y
 STA BUF%+320,X
 INY
 LDA (PT),Y
 AND #15
 STA BUF%+368,X
 LDA (PT),Y
 LSR A
 LSR A
 LSR A
 LSR A
 STA BUF%+416,X
 INY
 LDA (PT),Y
 STA BUF%+464,X
 INY
 LDA (PT),Y
 STA BUF%+512,X
 LDA PT
 CLC
 ADC #4
 STA PT
 BCC P%+4
 INC PT+1
 INX
 BNE une1

.une2

 LDA fptr               \ Unpack the faces
 STA PT
 LDA fptr+1
 STA PT+1
 LDX #0

.unf1

 CPX fcnt
 BCS unf2
 LDY #0
 LDA (PT),Y
 STA BUF%+560,X
 INY
 LDA (PT),Y
 STA BUF%+576,X
 INY
 LDA (PT),Y
 STA BUF%+592,X
 INY
 LDA (PT),Y
 STA BUF%+608,X
 LDA PT
 CLC
 ADC #4
 STA PT
 BCC P%+4
 INC PT+1
 INX
 BNE unf1

.unf2

 LDA L1                 \ Save it in the REU, 1K per ship
 ORA #%00000001
 STA L1
 LDA shipno
 ASL A
 ASL A
 TAY
 LDA #LO(BUF%)
 LDX #HI(BUF%)
 JSR stash
 EQUW 624
 LDA L1
 AND #%11111110
 STA L1

 LDA HP
 CLC
 ADC #20
 STA HP
 BCC P%+4
 INC HP+1
 INC shipno
 LDA shipno
 CMP #33
 BEQ unl3
 JMP unl1

.unl3

 LDA L1                 \ Finally, build the multiplication tables in bank 1: for
 ORA #%00000001         \ each Q from 0 to 31, 256 low bytes and 256 high bytes
 STA L1
 LDA #0
 STA shipno

.multab

 LDX shipno             \ The last five are for fractions
 TXA
 CPX #32
 BCC P%+5
 LDA fractab-32,X
 STA mtb2+1
 LDA #0
 STA BUF%
 STA BUF%+$100
 TAX

.mtb1

 LDA BUF%,X
 CLC
.mtb2
 ADC #0
 STA BUF%+1,X
 LDA BUF%+$100,X
 ADC #0
 STA BUF%+$101,X
 INX
 CPX #255
 BNE mtb1
 LDA #1
 STA stbank+1
 LDA shipno
 ASL A
 ORA #$C0
 LDX shipno
 CPX #32
 BCC P%+4
 EOR #$A0               \ The tables for fractions start at $6000
 TAY
 LDA #LO(BUF%)
 LDX #HI(BUF%)
 JSR stash
 EQUW 512
 INC shipno
 LDA shipno
 CMP #37
 BNE multab
 LDA L1
 AND #%11111110
 STA L1

 RTS

.stash

 STA REC+2              \ Save the memory at (X A) to page Y in bank 0. The length
 STX REC+3              \ follows the JSR instruction
 STY REC+5
 PLA
 STA stsh1+1
 PLA
 STA stsh1+2
 LDY #0
 STY REC+4
 STY REC+10
.stbank
 LDA #0
 STA REC+6
 LDX #7
.stsh2
 INC stsh1+1
 BNE stsh1
 INC stsh1+2
.stsh1
 LDA $FFFF
 STA REC,X
 INX
 CPX #9
 BNE stsh2
 LDA #%10010000
 JSR REUDO
 LDA stsh1+2
 PHA
 LDA stsh1+1
 PHA
 RTS

.fractab EQUB 64, 85, 128, 170, 192
.filler EQUB $FF
.shipno EQUB 0
.eptr   EQUW 0
.fptr   EQUW 0
.vcnt   EQUB 0
.ecnt   EQUB 0
.fcnt   EQUB 0
.sprptr EQUB $68, $6C, $6D, $6E, $6D, $6E, $6D, $6E

.HI1
 INCBIN "3-assembled-output/HI1.bin"
.HI1END
 SKIP $400 - (HI1END - HI1)

.CORE
 INCBIN "3-assembled-output/CORE.bin"
.COREEND

.E000
 INCBIN "3-assembled-output/E000.bin"
.E000END

.HI3
 INCBIN "3-assembled-output/HI3.bin"

.TUNE1
 INCBIN "1-source-files/music/gma/C.COMUDAT.bin"
 SKIP 2935 - 2615
.TUNE2
 INCBIN "1-source-files/music/gma/C.THEME.bin"
 SKIP 4

.OVL2
 INCBIN "3-assembled-output/OVL2.bin"
.OVL3
 INCBIN "3-assembled-output/OVL3.bin"

 INCLUDE "1-source-files/main-sources/elite-m65-setup.asm"
