\ ******************************************************************************
\
\       Name: SOLIDX
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: Fill in the faces of a ship, shaded by which way they point
\
\ ------------------------------------------------------------------------------
\
\ This lives where the C64's screen is, which the space view doesn't use. The text
\ screens do, and clear it, so there's a copy in attic RAM. See SHGET.
\
\ Every face is a convex shape, so to fill one in we go down each of the edges round it,
\ noting the leftmost and rightmost points on each line of the screen, and then fill in
\ between them. Whole characters are done as vertical strips by the DMA controller.
\
\ ******************************************************************************

 SHLIST = $4E00         \ The list of faces for this type of ship, up to 768 bytes
 TTOP = $5100           \ Top and bottom of the face in each column
 TBOT = $5200
 SLF = $5400            \ Leftmost and rightmost pixel of the face on each line
 SRT = $5490
 XLO = $5300            \ The address of the top of each column of pixels
 XHI = $5520
 wx = XX15              \ x-coordinate (24 bits, the lowest eight are a fraction)
 fptr = XX12            \ Where we are in the list of faces

.SHSIG  EQUB $5A, $A5   \ If this is here then so is the rest

.SOLIDX

 LDA #%10000000
 STA SOLON
 LDX #solxe-solx        \ Some ships have edges that aren't part of the hull, such as gun
 LDA TYPE               \ barrels and fins, so make a note of those
.sol5
 DEX
 BEQ sol6
 CMP solx,X
 BNE sol5
.sol6
 LDA soll,X
 STA SKPL
 LDA solh,X
 STA SKPH

 LDA NEARF              \ Go round the ship's outline to see which stars it hides. We
 EOR #$80               \ can't do that if some of it is behind us, but STARDRAW will
 AND STARON             \ look at what is in the way
 BPL sol3
 LDY #0
.sol1
 CPY XX20
 BCS sol3
 CPY SKPL
 BCC sol7
 CPY SKPH
 BCC sol2
.sol7
 LDX BEF1,Y             \ We need at least one of its faces to be visible
 LDA XX2,X
 LDX BEF2,Y
 ORA XX2,X
 BEQ sol2
 JSR STAREDGE
.sol2
 INY
 BNE sol1
.sol3

 JSR getlist            \ Now for the faces
 LDA #255
 STA SY0A
 LDA #0
 STA SY1A
.fac1
 LDY #4
 LDA (fptr),Y
 STA fcnt
 LDY #0
 LDA (fptr),Y
 CMP #255
 BNE P%+5
 JMP fac9
 STA fnum
 AND #%00001111
 TAX
 LDA XX2,X
 BEQ fac2
 LDA fnum               \ If this is something that's drawn on the face, is it too far away?
 AND #%00010000
 BEQ fac3
 LDY #5
 LDA (fptr),Y
 TAY
 LDA BEVA,Y
 CMP XX4
 BCS fac3
.fac2
 JMP fac6               \ This one is facing away from us, so go on to the next
.fac3
 LDY FSHD,X
 LDA fnum
 AND #%00010000
 BEQ fac12
 TYA
 LSR A                  \ Yes, and it's darker than the face
 LDY #1
 PHA
 LDA (fptr),Y
 TAY
 PLA
 CPY #1
 BEQ fac5
 TYA                    \ Or it has its own colour
 JSR setf1
 JMP fac8
.fac12
 TYA
.fac5
 JSR setface
 LDA fnum
 AND #%00100000
 BEQ fac8
 BIT NEARF              \ It has a texture
 BVC P%+8
 JSR NEARTEX
 JMP P%+6
 JSR TEXFACE
 BCS fac8
 LDA #0
 STA SY0A
 LDA #143
 STA SY1A
 BNE fac6
.fac8
 LDA #255
 STA RY0
 LDA #0
 STA RY1
 LDY #5
.fac4
 STY fidx
 LDA (fptr),Y
 TAY
 JSR WALK
 LDY fidx
 INY
 DEC fcnt
 BNE fac4
 LDY #255               \ And there's one more if part of it is behind us
 JSR WALK
 LDA RY0
 CMP RY1
 BCS fac6
 CMP SY0A
 BCS P%+5
 STA SY0A
 LDA RY1
 CMP SY1A
 BCC P%+5
 STA SY1A
 JSR FACEFILL
.fac6
 JSR nextface
 JMP fac1
.fac9
 LDA SY1A               \ If it's tiny then draw its edges too, so we don't lose it
 SEC
 SBC SY0A
 BCC fac10
 CMP #7
 BCS fac11
.fac10
 LDA #%11000000
 STA SOLON
.fac11
 RTS

.solx   EQUB 0, 1, 11, 24, 22, 25, 19, 32
.solxe
.soll   EQUB 0, 16, 22, 22, 17, 27, 8, 15
.solh   EQUB 0, 24, 23, 23, 18, 28, 10, 17
.fcnt   EQUB 0
.fidx   EQUB 0
.fnum   EQUB 0
.SY0A   EQUB 0
.SY1A   EQUB 0

.setface

 STA T                  \ Set the colour for a face with brightness A (0 to 255), which
 LDA PCOL               \ is PCOL's hue and a brightness of up to PCOL's
 AND #%00001111
 STA U
 LDA #0
 LDX #4
.stf1
 LSR U
 BCC P%+5
 CLC
 ADC T
 ROR A
 DEX
 BNE stf1
 LSR A                  \ A = PCOL's brightness * T / 16, so that's 16 times too big
 LSR A
 LSR A
 LSR A
 BNE P%+4
 LDA #1
 STA T
 LDA PCOL
 AND #%11110000
 ORA T

.setf1

 STA FACECOL
 STA dl_fic+2
 RTS

.WALK

 JSR EDGESET            \ Go down edge Y
 BCC P%+3
.wlk9
 RTS
 LDA SY1
 CMP #144
 BCS wlk9
 LDX SY2
 CPX #144
 BCC P%+4
 LDX #144
 STX SEND
 CMP RY0
 BCS P%+5
 STA RY0
 CPX RY1
 BCC P%+5
 STX RY1
 JSR REUIN
 LDA #0                 \ SLP = slope = 65536 * width / height
 STA $D770
 STA $D771
 STA $D776
 STA $D777
 LDA SVY2
 STA $D774
 LDA SVY2+1
 STA $D775
 LDA SVX2+1
 BMI soe1
 STA $D773
 LDA SVX2
 STA $D772
 JMP soe2
.soe1
 LDA #0
 SEC
 SBC SVX2
 STA $D772
 LDA #0
 SBC SVX2+1
 STA $D773
.soe2
 BIT $D70F
 BMI soe2
 LDX #3
.soe3
 LDA $D76C,X
 STA SLP,X
 DEX
 BPL soe3
 LDA SVX2+1
 BPL soe5
 LDX #0
 LDY #4
 SEC
.soe4
 LDA #0
 SBC SLP,X
 STA SLP,X
 INX
 DEY
 BNE soe4
.soe5
 LDX #3                 \ Start with the x-coordinate in the middle of the first line, which
 LDA SLP+3              \ is half the slope * (twice the number of lines + 1)
 ASL A
.soe6
 LDA SLP,X
 ROR A
 STA $D770,X
 DEX
 BPL soe6
 LDA SY1
 SEC
 SBC SVY1
 STA $D774
 LDA #0
 SBC SVY1+1
 STA $D775
 SEC
 ROL $D774
 ROL $D775
 LDA $D779
 CLC
 ADC #$80
 STA wx
 LDA $D77A
 ADC SVX1
 STA wx+1
 LDA $D77B
 ADC SVX1+1
 STA wx+2
 JSR REUOUT
 LDA SLP+1              \ Put the slope and the last line into the loop
 STA wlks0+1
 LDA SLP+2
 STA wlks1+1
 LDA SLP+3
 STA wlks2+1
 LDA SEND
 STA wlks3+1
 LDY SY1
 LDX wx+2
.wlk1
 BNE wlk4               \ Is it off the side of the screen?
 LDA wx+1
.wlk2
 CMP SLF,Y
 BCS P%+5
 STA SLF,Y
 CMP SRT,Y
 BCC P%+5
 STA SRT,Y
 LDA wx
 CLC
.wlks0
 ADC #0
 STA wx
 LDA wx+1
.wlks1
 ADC #0
 STA wx+1
 TXA
.wlks2
 ADC #0
 TAX
 INY
.wlks3
 CPY #0
 BEQ wlk5
 CPX #0
 JMP wlk1
.wlk4
 BMI wlk6
 LDA #255
 BNE wlk2
.wlk6
 LDA #0
 BEQ wlk2
.wlk5
 RTS

.FACEFILL

 LDA #1                 \ OCL to OCR - 1 are the columns of the strips that we are in the
 STA SFILL              \ middle of, and CTOP is where they start
 LDA #0
 STA OCL
 STA OCR
 STA frow+1             \ frow = 8 * line, which is where the line is in each column
 LDA RY0
 TAY
 ASL A
 ROL frow+1
 ASL A
 ROL frow+1
 ASL A
 ROL frow+1
 STA frow
.sof1
 LDX SRT,Y
 STX SPNR
 LDA SLF,Y
 STA SPNL
 LDA #255               \ Clear these for the next face
 STA SLF,Y
 LDA #0
 STA SRT,Y
 STA NCL
 STA NCR
 LDA SPNL
 CMP SPNR
 BCS sof8
 CPX #255               \ NCR = last whole column + 1
 BNE P%+6
 LDA #32
 BNE sof3
 TXA
 LSR A
 LSR A
 LSR A
.sof3
 STA NCR
 LDA SPNL               \ NCL = first whole column
 LSR A
 LSR A
 LSR A
 TAX
 STA NCL
 LDA SPNL
 AND #7
 BEQ sof5
 INC NCL                \ Do the pixels to the left of it
 CPX NCR
 BEQ sof4
 EQUB $4B               \ TAZ
 LDA #8
 JSR PIXELS
.sof5
 LDA SPNR               \ And the ones to the right of the last one
 CMP #255
 BEQ sof6
 AND #7
 BEQ sof6
 ZLOAD 0
 LDX NCR
 JSR PIXELS
.sof6
 LDA NCL
 CMP NCR
 BCC sof8
 LDA #0                 \ There aren't any whole columns
 STA NCL
 STA NCR
 BEQ sof8
.sof4
 EQUB $4B               \ TAZ: it starts and ends in the same column
 LDA SPNR
 AND #7
 JSR PIXELS
 JMP sof6
.sof8
 LDA NCL                \ Have the columns changed?
 CMP OCL
 BNE sof9
 LDA NCR
 CMP OCR
 BNE sof9
.sof10
 LDA frow
 CLC
 ADC #8
 STA frow
 BCC P%+5
 INC frow+1
 INY
 CPY RY1
 BEQ P%+5
 JMP sof1
 LDA #0                 \ That's all, so do any strips that are left
 STA NCL
 STA NCR
 JMP sclose

.sof9
 LDA OCL                \ If there's no overlap with the old ones then finish all of
 CMP NCR                \ those and start again
 BCS sof11
 LDA NCL
 CMP OCR
 BCC sof12
.sof11
 JSR sclose
 LDA NCL
 STA OCL
 STA OCR
.sof12
 LDX OCL                \ Otherwise just do the differences at each end
.sof13
 CPX NCL
 BCS sof14
 JSR STRIP
 INX
 BNE sof13
.sof14
 BEQ sof15
 DEX
 TYA
 STA CTOP,X
 CPX NCL
 JMP sof14
.sof15
 STX OCL
 LDX OCR
.sof16
 CPX NCR
 BEQ sof18
 BCS sof17
 TYA
 STA CTOP,X
 INX
 BNE sof16
.sof17
 DEX
 JSR STRIP
 JMP sof16
.sof18
 STX OCR
 JMP sof10

.sclose

 LDX OCL
.scl1
 CPX OCR
 BCS scl2
 JSR STRIP
 INX
 BNE scl1
.scl2
 RTS

.STRIP

 TYA                    \ Fill in column X from line CTOP to line Y - 1
 SEC
 SBC CTOP,X
 BEQ scl2
 STA dl_fic
 LDA #0
 ASL dl_fic
 ROL A
 ASL dl_fic
 ROL A
 ASL dl_fic
 ROL A
 STA dl_fic+1
 LDA #0
 STA dl_fid+1
 LDA CTOP,X
 ASL A
 ROL dl_fid+1
 ASL A
 ROL dl_fid+1
 ASL A
 ROL dl_fid+1
 CLC
 ADC collo,X
 STA dl_fid
 LDA dl_fid+1
 ADC colhi,X
 STA dl_fid+1
 STX SHX
 STY SEDY
 LDX #LO(dl_fil)
 LDY #HI(dl_fil)
 JSR DMALIST
 LDX SHX
 LDY SEDY
 RTS

.PIXELS

 STA pxl2+1             \ Fill in pixels Z to A - 1 of column X on this line
 LDA collo,X
 CLC
 ADC frow
 STA FP
 LDA colhi,X
 ADC frow+1
 STA FP+1
 LDA FACECOL
.pxl1
 FARSTA FP
 ZINC
.pxl2
 EQUB $C2, 0            \ CPZ #n
 BNE pxl1
 ZLOAD 0
 RTS

.frow   EQUW 0

.FACECOL EQUB 0

\ ------------------------------------------------------------------------------
\ Work out how brightly lit each face of the ship at INWK is. The light comes from over
\ our left shoulder. LVEC is a vector towards it, with a length of 64. First turn it round
\ to be relative to the ship, and then FSHD = 60 + the cosine of the angle * 190 for the
\ faces that are lit, and a bit less than 60 for the others
\ ------------------------------------------------------------------------------

.SHADEX

 JSR REUIN
 LDX #0
.shx1
 STX fidx
 LDA shvec,X            \ Take the dot product with sidev, roofv and nosev
 STA fcnt
 LDA #0
 STA P
 STA P+1
 LDY #0
.shx2
 LDX fcnt
 LDA INWK,X
 BPL shx3               \ Convert it to two's complement
 EOR #%01111111
 CLC
 ADC #1
.shx3
 LDX LVEC,Y
 JSR muls
 INC fcnt
 INC fcnt
 INY
 CPY #3
 BNE shx2
 ASL P
 ROL P+1
 ASL P
 ROL P+1
 LDX fidx
 LDA P+1
 STA svec,X
 INX
 CPX #3
 BNE shx1

 JSR REUOUT
 JSR getlist
 JSR REUIN
.shx4
 LDY #0
 STY P
 STY P+1
 LDA (fptr),Y
 CMP #255
 BEQ shx9
 PHA
 AND #%00001111
 STA fidx
 PLA
 AND #%00010000
 BNE shx10
.shx5
 LDX svec,Y
 INY
 LDA (fptr),Y
 JSR muls
 CPY #3
 BNE shx5
 LDX fidx
 LDA P+1
 BPL shx7
 CPX #15                \ An alloy plate has two sides
 BNE shx6
 EOR #$FF
 BPL shx7
.shx6
 CLC
 ADC #60
 BNE shx8
.shx7
 ASL P
 ROL A
 ASL P
 ROL A
 CLC
 ADC #60
 BCC shx8
 LDA #255
.shx8
 STA FSHD,X
.shx10
 JSR nextface
 JMP shx4
.shx9
 JMP REUOUT

.muls

 STA $D770              \ P = P + A * X, all signed
 ASL A
 LDA #0
 BCC P%+4
 LDA #$FF
 STA $D771
 STA $D772
 STA $D773
 STX $D774
 TXA
 ASL A
 LDA #0
 BCC P%+4
 LDA #$FF
 STA $D775
 STA $D776
 STA $D777
 LDA $D778
 CLC
 ADC P
 STA P
 LDA $D779
 ADC P+1
 STA P+1
 RTS

.shvec  EQUB 22, 16, 10 \ The high bytes of the vectors in INWK
.svec   SKIP 3
.LVEC   EQUB 256-28, 42, 256-39

.nextface

 LDY #0                 \ Go on to the next face in the list
 LDA (fptr),Y
 AND #%00100000
 PHP
 LDY #4
 LDA (fptr),Y
 CLC
 ADC #5
 PLP
 BEQ nxf1
 TAY                    \ If it has a texture then there are 7 bytes for each corner
 INY
 LDA (fptr),Y
 STA nxfn+1
 ASL A
 ASL A
 ASL A
 SEC
.nxfn
 SBC #0
 STY nxfn+1
 SEC
 ADC nxfn+1
.nxf1
 CLC
 ADC fptr
 STA fptr
 BCC P%+4
 INC fptr+1
 RTS

.getlist

 LDA #LO(SHLIST)        \ Fetch the list of faces for ships of this type
 STA fptr
 LDA #HI(SHLIST)
 STA fptr+1
 LDA BODYID             \ Go by the blueprint and not the type, as there are two sorts of
 LSR A                  \ station with the same type. They are four pages apart
 LSR A
 CMP SHTYPE
 BEQ gtl1
 STA SHTYPE
 TAX
 LDA shtlo,X
 STA dl_shls
 LDA shthi,X
 STA dl_shls+1
 LDX #LO(dl_shl)
 LDY #HI(dl_shl)
 JMP DMALIST
.gtl1
 RTS

.SHTYPE EQUB 255

.dl_shl EQUB $0A, $80, $80, $81, 0, 0
        EQUB 0
        EQUW $300
.dl_shls EQUW 0
        EQUB 4
        EQUW SHLIST
        EQUB 0
        EQUW 0

 INCLUDE "1-source-files/main-sources/elite-m65-ships.asm"

