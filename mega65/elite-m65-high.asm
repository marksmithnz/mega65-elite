\ ******************************************************************************
\
\ ELITE FOR THE MEGA65: unpacker, which is copied to $F9A0
\
\ ******************************************************************************

 INCLUDE "1-source-files/main-sources/elite-boot-sizes.asm"

 ENTRY = $7596
 S% = $1D22
 SRC = $12              \ These three have to be in this order
 DST = $14
 FIN = $16
 PROB = $F700
 PROB2 = PROB + $600     \ and the ones that change slowly
 BITS = $02
 STATE = $03
 OFS = $04
 MS = $06
 INT = $08
 VAL = $0A
 THR = $0C
 PP = $0E
 NUM = $10
 CTX = $11
 QP = $18
 MASK = $1A

 ORG $F9A0

.begin

 LDA #LO(nmi)           \ Ignore any NMIs until the game takes over
 STA $FFFA
 LDA #HI(nmi)
 STA $FFFB
 JMP beg0
.nmi
 RTI
.beg0
 LDX #0                 \ Put gma4 in place and unpack it
 JSR load
 LDX #hookend-hook-1    \ The game's set-up code ends with a JMP to $CFF0
.beg1
 LDA hook,X
 STA $CFF0,X
 DEX
 BPL beg1
 JMP ENTRY

.hook

 SEI                    \ Page the ROMs out again and carry on
 LDA #$35
 STA $01
 JMP back

.hookend

.back

 LDX #blocka-blocks     \ Unpack the artwork to $6A00 and then copy it to where it goes
 JSR load
 LDX #LO(listb)
 LDY #HI(listb)
 JSR dma
 LDX #blockx-blocks     \ Do the same with the overlays
 JSR load
 LDX #LO(listd)
 LDY #HI(listd)
 JSR dma
 JSR TEXGEN             \ Make the textures
 LDX #block5-blocks     \ Unpack gma5 to $1D00
 JSR load
 LDX #block6-blocks     \ Unpack gma6 to $6A00
 JSR load
 JMP S%

.dma

 LDA #0
 STA $D702
 STA $D704
 STY $D701
 STX $D705
 RTS

.list4  EQUB $0A, $80, 0, $81, 0, 0
        EQUB 0
        EQUW SIZE4, 0
        EQUB 4
        EQUW TOP4-SIZE4
        EQUB 0
        EQUW 0
.lista  EQUB $0A, $80, $87, $81, 0, 0
        EQUB 0
        EQUW SIZEA, SIZE6+SIZE5
        EQUB 1
        EQUW TOPA-SIZEA
        EQUB 0
        EQUW 0
.listb  EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW $4600, $6A00      \ Dashboard to $59000
        EQUB 0
        EQUW $9000
        EQUB 5
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW $0400, $6A00+$4600 \ Struts to $1C100
        EQUB 0
        EQUW $C100
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 4
        EQUW $0A00, $6A00+$5B80 \ Console for the text screens to $5D600
        EQUB 0
        EQUW $D600
        EQUB 5
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 0
        EQUW $1180, $6A00+$4A00 \ Original dashboard to $5E000
        EQUB 0
        EQUW $E000
        EQUB 5
        EQUW 0
.listc  EQUB $0A, $80, $87, $81, 0, 0
        EQUB 0
        EQUW SIZEX, SIZE6+SIZE5+SIZEA
        EQUB 1
        EQUW TOPX-SIZEX
        EQUB 0
        EQUW 0
.listd  EQUB $0A, $80, 0, $81, $80, 0
        EQUB 4
        EQUW $0700, $6A00      \ Loading and saving to $8009300
        EQUB 0
        EQUW $9300
        EQUB 0
        EQUW 0
        EQUB $0A, $80, 0, $81, $80, 0
        EQUB 4
        EQUW $0700, $6A00+$700+SIZES \ Stations that are near, to $800F700
        EQUB 0
        EQUW $F700
        EQUB 0
        EQUW 0
        EQUB $0A, $80, 0, $81, $84, 0
        EQUB 4
        EQUW $0700, $6A00+$E00+SIZES \ Planets, to $841F300
        EQUB 0
        EQUW $F300
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, $84, 0
        EQUB 4
        EQUW $0700, $6A00+$1500+SIZES \ and the second part, to $841E000
        EQUB 0
        EQUW $E000
        EQUB 1
        EQUW 0
        EQUB $0A, $80, 0, $81, $80, 0
        EQUB 0
        EQUW SIZES, $6A00+$700 \ Shading, and then the lists of faces, to $8040000
        EQUB 0
        EQUW $0000
        EQUB 4
        EQUW 0
.list5  EQUB $0A, $80, $87, $81, 0, 0
        EQUB 0
        EQUW SIZE5, SIZE6
        EQUB 1
        EQUW TOP5-SIZE5
        EQUB 0
        EQUW 0
.list6  EQUB $0A, $80, $87, $81, 0, 0
        EQUB 0
        EQUW SIZE6, 0
        EQUB 1
        EQUW TOP6-SIZE6
        EQUB 0
        EQUW 0

.blocks EQUW TOP4-SIZE4, $4000, END4   \ For each one: where the DMA puts the packed data, where to
        EQUW list4                 \ unpack it to, where that ends, and the DMA list
.blocka EQUW TOPA-SIZEA, $6A00, ENDA
        EQUW lista
.blockx EQUW TOPX-SIZEX, $6A00, ENDX
        EQUW listc
.block5 EQUW TOP5-SIZE5, $1D00, END5
        EQUW list5
.block6 EQUW TOP6-SIZE6, $6A00, END6
        EQUW list6

\ ------------------------------------------------------------------------------
\ Unpack block X. See pack.py for the format. PROB has the probabilities
\ ------------------------------------------------------------------------------

 PLIT = HI(PROB)        \ Pages for the probabilities of literals, and everything else
 PREST = PLIT + 2
 FLAG = 0
 REPEAT = 2
 LENGTH = 4
 RLENGTH = 20
 HIGHER = 36
 LOWER = 52

.load

 LDY #0
.loa1
 LDA blocks,X
 STA SRC,Y
 INX
 INY
 CPY #6
 BNE loa1
 LDY blocks+1,X
 LDA blocks,X
 TAX
 JSR dma
 SEI
 LDA #$35               \ Page out the ROMs
 STA $01
 LDX #0                 \ Start with everything equally likely, i.e. all the probabilities
.loa3                   \ are $8000
 TXA
 AND #1
 LSR A
 ROR A
 STA PROB,X
 STA PROB+$100,X
 STA PROB+$198,X
 STA PROB2,X
 STA PROB2+$100,X
 STA PROB2+$198,X
 INX
 BNE loa3
 LDX #7
 LDA #0
.loa2
 STA $D770,X
 DEX
 BPL loa2
 STA INT+1
 STA VAL
 STA VAL+1
 STA OFS
 STA OFS+1
 LDX #1
 STX INT
 LDA #%10000000
 STA BITS
 STX STATE

.unp1

 LDA DST                \ Have we finished?
 CMP FIN
 LDA DST+1
 SBC FIN+1
 BCC P%+3
 RTS
 LDA STATE
 JSR bit                \ Is it a match?
 BCS unp3
 INY                    \ No, so get a byte
 STY STATE
 STY NUM
.unp2
 LDA NUM
 LDX #PLIT
 JSR bitx
 ROL NUM
 BCC unp2
 LDA NUM
 STA (DST),Y
 INC DST
 BNE unp1
 INC DST+1
 BNE unp1

.unp3

 LDA STATE
 BEQ unp4
 LDA #REPEAT
 JSR bit
 LDA #RLENGTH
 BCS unp7

.unp4

 LDA #HIGHER            \ A match with a new offset. The high part comes first
 JSR number
 TAX
 DEX
 STX OFS+1
 LDX #6
 STX STATE              \ This is just somewhere to keep it
 LDA #1
 STA NUM
.unp5
 LDA NUM
 CMP #16
 BCC P%+6
 LDA STATE
 ORA #16
 CLC
 ADC #LOWER
 JSR bit
 ROL NUM
 DEC STATE
 BPL unp5
 LDA NUM
 ASL A                  \ Put the two parts together
 LSR OFS+1
 ROR A
 STA OFS
 LDA #LENGTH
 JSR number
 INC NUM
 JMP unp8
.unp7
 JSR number
.unp8

 LDA DST                \ OFS is one less than the offset
 CLC
 SBC OFS
 STA MS
 LDA DST+1
 SBC OFS+1
 STA MS+1

.unp9

 LDA (MS),Y
 STA (DST),Y
 INY
 DEC NUM
 BNE unp9
 TYA
 LDY #0
 STY STATE
 CLC
 ADC DST
 STA DST
 BCC P%+4
 INC DST+1
 JMP unp1

.number

 STA CTX                \ A = NUM = number, where A is the first of its probabilities
 LDA #1
 STA NUM

.num1

 LDA CTX
 JSR bit
 BCS num2
 LDA CTX
 ADC #1
 JSR bit
 ROL NUM
 INC CTX
 INC CTX
 BNE num1

.num2

 LDA NUM
 RTS

.bit

 LDX #PREST             \ C = the next bit, which has the probability in entry A of page X.
.bitx                   \ Returns with Y = 0
 ASL A
 STA PP
 TXA
 ADC #0
 STA PP+1
 ADC #HI(PROB2-PROB)
 STA QP+1
 LDA PP
 STA QP
 LDY #0

.bit1

 LDA INT+1
 BMI bit3
 ASL BITS               \ INT is less than half of what it can be, so get another bit
 BNE bit2
 LDA (SRC),Y
 INC SRC
 BNE P%+4
 INC SRC+1
 ROL A
 STA BITS
.bit2
 ROL VAL
 ROL VAL+1
 ASL INT
 ROL INT+1
 JMP bit1

.bit3

 STA $D771
 LDA INT
 STA $D770
 CLC                    \ Use the average of the two probabilities
 LDA (PP),Y
 ADC (QP),Y
 STA $D774
 INY
 LDA (PP),Y
 ADC (QP),Y
 ROR A
 STA $D775
 ROR $D774
 LDX $D77A              \ (T+1 T) = INT * probability. The answer is 1 if VAL is less
 STX THR
 LDA $D77B
 STA THR+1
 SEC
 LDA VAL
 SBC THR
 TAX
 LDA VAL+1
 SBC THR+1
 BCC bit4

 STX VAL                \ It's 0
 STA VAL+1
 LDA INT
 SBC THR
 STA INT
 LDA INT+1
 SBC THR+1
 STA INT+1
 LDA #0                 \ Make 1 less likely
 BEQ bit5
.bit4
 LDA THR                \ It's 1
 STA INT
 LDA THR+1
 STA INT+1
 LDA #$FF               \ Make 1 more likely
.bit5
 STA MASK
 LDA #$20               \ Take away 1/8 of the first probability. If MASK is $FF then
 STA $D771              \ this is all upside down, so it adds
 LDY #1
 LDA (PP),Y
 EOR MASK
 STA $D775
 DEY
 STY $D770
 LDA (PP),Y
 EOR MASK
 STA $D774
 SEC
 SBC $D77A
 EOR MASK
 STA (PP),Y
 INY
 LDA $D775
 SBC $D77B
 EOR MASK
 STA (PP),Y
 LDA (QP),Y             \ And take away 1/256 of the second one
 EOR MASK
 STA THR
 DEY
 LDA (QP),Y
 EOR MASK
 SEC
 SBC THR
 EOR MASK
 STA (QP),Y
 BCS bit6
 INY
 LDA THR
 SBC #0
 EOR MASK
 STA (QP),Y
 DEY
.bit6
 LDA MASK               \ C = the answer
 ASL A
 RTS

 PRINT "HIGH ends at ", ~P%
 ASSERT P% <= $FD00
 SAVE "3-assembled-output/high.bin", $F9A0, P%, $F9A0
