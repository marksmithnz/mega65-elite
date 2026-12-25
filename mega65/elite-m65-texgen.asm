\ ******************************************************************************
\
\ ELITE FOR THE MEGA65: make the textures, which only happens once, at the start
\
\ ******************************************************************************
\
\ The DMA controller can't change the brightness of what it copies, so there's a copy
\ of the texture for every brightness, in bank 1 to 14 from $8100000. In each of them:
\
\   Page $00 to $3F      The 64 x 64 tile. Each row is a page, with four copies side by
\                        side so that we can start anywhere and carry on past the end
\   Page $40 to $5F      The 32 x 32 one, for when it's further away
\   Page $60 to $6F      The 16 x 16 one
\   Page $80 to $EF      The same again, but swapped so that the rows are the columns
\
\ And there's a set of those for each colour of ship: grey stations from $8100000, blue
\ Cobras from $8200000, and red ones from $8300000. See TEXSET

 INCLUDE "1-source-files/main-sources/elite-boot-sizes.asm"

 TEXRAW = TEXGEN - 4096   \ See texture.py: this is the station, and the Cobra is before it
 MIPS = $3000           \ The smaller versions of it: 32 x 32, and then 16 x 16
 SP = $FB
 LINE = $3900           \ Workspace
 TEXLUT = $3940         \ What colour to use for each value in the tile
 TPAGE = $3A00
 FONTM = $0B00 + 32*8    \ The second page of the font, which starts with @

 EDGES = $3800          \ The two faces of each edge of a ship
 NSIGN = EDGES + 4*48
 NORMS = NSIGN + 16
 LISTS = $2000
 DP = $FD
 BEFOFF = 8*40 + 48     \ Where those are in the unpacked blueprints

 ORG TEXGEN

.start

 LDA #5                 \ The border is green while we make the planets,
 STA $D020
 JSR PLANETGEN
 LDA #3                 \ and then cyan
 STA $D020
 JSR expand
 JSR make               \ The station
 JSR bay                \ The docking bay, which is made from that
 LDA #HI(TEXRAW-4096)
 STA tilhi+1
 STA rawhi
 LDA #$70
 JSR hue                \ The Cobra
 LDA #$10               \ And the pirates' one
 JSR hue
 LDA #4                 \ And purple for the rest of the unpacking
 STA $D020
 RTS

.hue

 STA huec+1
 INC listmb

 JMP make

.bay

 LDA #LO(TEXRAW)        \ Change the station's tile. X = distance down, Y = across
 STA SP
 LDA #HI(TEXRAW)
 STA SP+1
 LDX #0
.bay1
 LDY #63
.bay2
 CPY #8                 \ A rib to hold it all up
 BCS bay3
 LDA rib,Y
 BNE bay6
.bay3
 TXA                    \ Yellow and black stripes along the bottom
 SEC
 SBC #54
 CMP #8
 BCS bay4
 TYA
 STX level
 ADC level
 AND #8
 BEQ P%+4
 LDA #20
 ADC #3
 BNE bay6
.bay4
 TXA                    \ And a light near the top
 SBC #9
 CMP #4
 BCS bay7
 CPY #14
 BCC bay7
 CPY #58
 BCS bay7
 LDA #18
.bay6
 STA (SP),Y
.bay7
 DEY
 BPL bay2
 LDA SP
 CLC
 ADC #64
 STA SP
 BCC P%+4
 INC SP+1
 INX
 CPX #64
 BNE bay1

 LDX #0                 \ Now the billboard: page X is column X
.bil1
 LDA #0                 \ Which letter is this? They're from the game's font, in columns
 STA level              \ 16 to 111, and two columns for each pixel
 TXA
 SEC
 SBC #16
 CMP #96
 BCS bil2
 PHA
 LSR A
 LSR A
 LSR A
 LSR A
 TAY
 LDA word,Y
 STA DP
 CPY #4
 LDA #HI(FONTM)
 BCC P%+4
 SBC #1
 STA DP+1
 PLA
 LSR A
 AND #7
 TAY
 LDA #0
 SEC
.bil3
 ROR A
 DEY
 BPL bil3
 STA level              \ This is the bit to look at
.bil2
 LDY #63
.bil4
 STY tsize
 LDA #$E9               \ A frame
 CPX #3
 BCC bil6
 CPX #125
 BCS bil6
 CPY #3
 BCC bil6
 CPY #61
 BCS bil6
 LDA #$94               \ The background
 CPY #56
 BCS bil6
 CPY #44
 BCC bil5
 CPX #16                \ Some stripes
 BCC bil6
 CPX #112
 BCS bil6
 TYA
 SBC #43
 LSR A
 TAY
 LDA bars,Y
 BNE bil6
.bil5
 CPY #40
 BCS bil6
 TYA
 SBC #7
 BCC bil7
 LSR A
 LSR A
 TAY
 LDA (DP),Y
 AND level
 BEQ bil7
 LDA #$0F
 EQUB $2C
.bil7
 LDA #$94
.bil6
 LDY tsize
 STA TPAGE,Y
 DEY
 BPL bil4
 STX dstp+1
 LDA #$0F
 STA dstb
 LDA #$85
 STA listmb
 LDA #0
 STA $D702
 STA $D704
 LDA #HI(list)
 STA $D701
 LDA #LO(list)
 STA $D705
 INX
 BMI P%+5
 JMP bil1
 JSR make
 LDA #$81
 STA listmb
 RTS

.rib    EQUB 14, 13, 12, 12, 12, 11, 8, 4
.word   EQUB LO(FONTM+13*8), LO(FONTM+5*8), LO(FONTM+7*8), LO(FONTM+8), LO(FONTM-10*8), LO(FONTM-11*8)
.bars   EQUB $1B, $1B, $2D, $3E, $4C, $8C

.make

 LDA #0
 STA $D771
 STA $D775
 LDA #LO(TEXRAW)        \ Make the smaller versions of the texture. Each pixel is the average
 STA SP                 \ of four, or a light if there are two or more of those
.tilhi
 LDA #HI(TEXRAW)
 STA SP+1
 LDA #LO(MIPS)
 STA DP
 LDA #HI(MIPS)
 STA DP+1
 LDA #64
 JSR shrink
 LDA #LO(MIPS)
 STA SP
 LDA #HI(MIPS)
 STA SP+1
 LDA #32
 JSR shrink

 LDA #0
 STA mip
.tg1
 LDA #0
 STA ori
.tg2
 LDA #0
 STA row
.tg3
 LDX mip
 LDA size,X
 STA tsize
                        \ SP = start of the row or column
 LDA rawlo,X
 STA SP
 LDA rawhi,X
 STA SP+1
 LDA #1
 STA stepx+1
 LDY row
 LDA ori
 BNE tg5
.tg4
 CPY #0                 \ Row: add row * size
 BEQ tg6
 LDA SP
 CLC
 ADC size,X
 STA SP
 BCC P%+4
 INC SP+1
 DEY
 BPL tg4
.tg5
 LDA size,X             \ Column: add row, and then go down in steps of size
 STA stepx+1
 TYA
 CLC
 ADC SP
 STA SP
 BCC P%+4
 INC SP+1
.tg6
 LDY #0
 LDX #0
.tg7
 LDA (SP),Y
 STA LINE,X
 LDA SP
 CLC
.stepx
 ADC #1
 STA SP
 BCC P%+4
 INC SP+1
 INX
 CPX tsize
 BNE tg7

.tg8                    \ Repeat it until it's 64 long
 CPX #64
 BCS tg9
 LDA LINE,Y
 STA LINE,X
 INY
 INX
 BNE tg8
.tg9
 LDA #1                 \ Now for each brightness
 STA level
.tg10
 LDX #23                \ Work out the colours: how bright it is * level / 12
.lut1
 TXA
 CPX #16
 BCC P%+5
 LDA lutb-16,X
 STA $D770
 LDA level
 STA $D774
 LDA $D778
 STA $D770
 LDA #21
 STA $D774
 LDA $D778
 ASL A
 LDA $D779
 ADC #0
 BNE P%+4
 LDA #1
 CMP #16
 BCC P%+4
 LDA #15
 CPX #16
 BCC huec
 ORA lutc-16,X
 EQUB $2C
.huec
 ORA #$E0
 STA TEXLUT,X
 DEX
 BPL lut1
 LDY #63
.tg11
 LDX LINE,Y
 LDA TEXLUT,X
 STA TPAGE,Y
 STA TPAGE+64,Y
 STA TPAGE+128,Y
 STA TPAGE+192,Y
 DEY
 BPL tg11
 LDX mip
 LDA page,X
 CLC
 ADC row
 ORA ori
 STA dstp+1
 LDA level
 STA dstb
 LDA #0
 STA $D702
 STA $D704
 LDA #HI(list)
 STA $D701
 LDA #LO(list)
 STA $D705
 INC level
 LDA level
 CMP #15
 BEQ P%+5
 JMP tg10
 INC row
 LDX mip
 LDA row
 CMP size,X
 BEQ P%+5
 JMP tg3
 LDA ori
 EOR #$80
 STA ori
 BEQ P%+5
 JMP tg2
 INC mip
 LDA mip
 CMP #3
 BEQ P%+5
 JMP tg1
 RTS

\ ------------------------------------------------------------------------------
\ Make the lists of faces that SOLIDX uses. To save space in the program, most of the
\ lists of edges are left out: a count of 0 means any edge between this face and another
\ ------------------------------------------------------------------------------

.expand

 LDA #0
 STA $D702
 STA $D704
 STA ship
 STA DP
 LDA #HI(LISTS)
 STA DP+1
 LDA #LO(COMPACT)
 STA SP
 LDA #HI(COMPACT)
 STA SP+1
.exp1
 JSR next               \ The number of edges
 STA nedge
 LDA ship               \ The blueprints are four pages apart
 ASL A
 ASL A
 CLC
 ADC #HI(BEFOFF)
 STA edgs+1
 LDA #HI(edgl)
 STA $D701
 LDA #LO(edgl)
 STA $D705
.exp2
 JSR next
 STA level
 ORA #%01000000
 CMP #$FF
 BNE P%+8
 JSR put
 JMP exp9
 LDA level
 AND #%10111111
 JSR put
 AND #%00001111
 STA mip
 BIT level              \ Is there a normal, or a colour?
 BVS exp10
 JSR normal
 JMP exp11
.exp10
 LDX #3
 JSR copyx
.exp11
 JSR next
 TAX
 BEQ exp3
 JSR put
 JSR copyx
 JMP exp7
.exp3
 LDA DP                 \ We'll come back and fill in the number of them
 STA cntp+1
 LDA DP+1
 STA cntp+2
 JSR put
 LDX #0
.exp4
 LDA EDGES,X
 CMP EDGES+48,X
 BEQ exp6
 CMP mip
 BEQ exp5
 LDA EDGES+48,X
 CMP mip
 BNE exp6
.exp5
 TXA
 JSR put
 INC row
.exp6
 INX
 CPX nedge
 BNE exp4
 LDA row
.cntp
 STA $FFFF
 LDA #0
 STA row
.exp7
 LDA level
 AND #%00100000
 BNE P%+5
 JMP exp2
 LDX #1                 \ There are 7 bytes for each corner if it has a texture
 JSR copyx
 JSR next
 JSR put
 STA row
 ASL A
 ASL A
 ASL A
 SEC
 SBC row
 TAX
 LDA #0
 STA row
 JSR copyx
 JMP exp2
.exp9
 INC ship
 LDA ship
 CMP #33
 BEQ P%+5
 JMP exp1
 LDA #LO(lstl)
 STA $D705
 RTS

.normal

 LDX #7                 \ Work out a face's normal from the one in the blueprint, which could
 LDA #0                 \ be any length: we need one that's 127 long
 STA nsum
 STA nsum+1
 STA nsum+2
.nrm1
 STA $D770,X
 DEX
 BPL nrm1
 LDX #2
.nrm2
 LDY nofs,X             \ nsum = x^2 + y^2 + z^2
 TYA
 CLC
 ADC mip
 TAY
 LDA NORMS,Y
 STA nmag,X
 STA $D770
 STA $D774
 LDA nsum
 CLC
 ADC $D778
 STA nsum
 LDA nsum+1
 ADC $D779
 STA nsum+1
 BCC P%+5
 INC nsum+2
 DEX
 BPL nrm2
 LDX #1                 \ (Y X) = its square root
 LDY #0
.nrm3
 STX $D770
 STX $D774
 STY $D771
 STY $D775
 LDA $D778
 CMP nsum
 LDA $D779
 SBC nsum+1
 LDA $D77A
 SBC nsum+2
 BCS nrm4
 INX
 BNE nrm3
 INY
 BNE nrm3
.nrm4
 STX nroot
 STY nroot+1
 LDX mip                \ Go through x, y and z
 LDA NSIGN,X
 STA nsum
 LDX #2
.nrm5
 LDA #0
 STA $D771
 STA $D775
 LDA nmag,X
 STA $D770
 LDA #127
 STA $D774
 LDA $D778
 LDY $D779
 STA $D770
 STY $D771
 LDA nroot
 STA $D774
 LDA nroot+1
 STA $D775
 LDY #20
.nrm6
 DEY
 BNE nrm6
 LDA $D76B
 ASL A
 LDA $D76C
 ADC #0
 ASL nsum
 BCC nrm7
 EOR #$FF
 ADC #0
.nrm7
 JSR put
 DEX
 BPL nrm5
 RTS

.nofs   EQUB 32, 16, 0  \ z, y, x
.nmag   EQUB 0, 0, 0
.nsum   EQUB 0, 0, 0
.nroot  EQUW 0

.shrink

 STA tsize
 LSR A
 STA row
.shr1
 LDA tsize
 LSR A
 TAX
.shr2
 LDA #0
 STA nsum
 STA nsum+1
 TAY
 JSR shr5
 INY
 JSR shr5
 LDY tsize
 JSR shr5
 INY
 JSR shr5
 LDA nsum+1
 CMP #2
 LDA nsum+2
 BCS shr3
 LDA nsum
 ADC #2
 LSR A
 LSR A
.shr3
 JSR put
 LDA SP
 CLC
 ADC #2
 STA SP
 BCC P%+4
 INC SP+1
 DEX
 BNE shr2
 LDA SP
 CLC
 ADC tsize
 STA SP
 BCC P%+4
 INC SP+1
 DEC row
 BNE shr1
 RTS
.shr5
 LDA (SP),Y
 CMP #16
 BCC shr6
 STA nsum+2
 INC nsum+1
 LDA #14
 CLC
.shr6
 ADC nsum
 STA nsum
 RTS

.copyx

 JSR next
 JSR put
 DEX
 BNE copyx
 RTS

.next

 LDY #0
 LDA (SP),Y
 INC SP
 BNE P%+4
 INC SP+1
 RTS

.put

 LDY #0
 STA (DP),Y
 INC DP
 BNE P%+4
 INC DP+1
 RTS

.edgl   EQUB $0A, $80, $80, $81, 0, 0
        EQUB 0
        EQUW 256
.edgs   EQUW LO(BEFOFF)
        EQUB 0
        EQUW EDGES
        EQUB 0
        EQUW 0
.lstl   EQUB $0A, $80, 0, $81, $80, 0
        EQUB 0
        EQUW $1000, LISTS
        EQUB 0
        EQUW $0E00             \ They go after SOLIDX
        EQUB 4
        EQUW 0
.ship   EQUB 0
.nedge  EQUB 0

.list   EQUB $0A, $80, 0, $81
.listmb EQUB $81, 0
        EQUB 0
        EQUW $100, TPAGE
        EQUB 0
.dstp   EQUW 0
.dstb   EQUB 0
        EQUW 0

                        \ Values from 16 in the tile have their own colours. The first three are
                        \ lights, which are always as bright as each other
.lutb   EQUB 0, 0, 0, 6, 11, 12, 12, 12
.lutc   EQUB $3C, $2D, $0F, $90, $80, $00, $20, $30
.size   EQUB 64, 32, 16
.page   EQUB $00, $40, $60
.rawlo  EQUB LO(TEXRAW), LO(MIPS), LO(MIPS+1024)
.rawhi  EQUB HI(TEXRAW), HI(MIPS), HI(MIPS+1024)
.mip    EQUB 0
.tsize  EQUB 0
.ori    EQUB 0
.row    EQUB 0
.level  EQUB 0

 INCLUDE "1-source-files/main-sources/elite-m65-planet.asm"

 SAVE "3-assembled-output/texgen.bin", TEXGEN, P%, TEXGEN
