\ ------------------------------------------------------------------------------
\
\ From here to LL145, the ship-drawing routine has been rewritten for the REU
\ version. The calculations and their results are the same as in the original, but
\ the blueprint is fetched from the REU into a buffer at BODY%, already split up
\ into one table per field, so it can be read with absolute indexed addressing
\ and there is no need to unpack nibbles.
\
\ ------------------------------------------------------------------------------

MACRO FASTMUL a, q       \ Set A = a * q / 256, just like FMLTU
 LDX q
 LDY a
 LDA logL,X
 CLC
 ADC logL,Y
 BMI fo
 LDA log,X
 ADC log,Y
 BCC fz
 TAX
 LDA antilog,X
 BCS fd
.fo
 LDA log,X
 ADC log,Y
 BCC fz
 TAX
 LDA antilogODD,X
 BCS fd
.fz
 LDA #0
.fd
ENDMACRO

MACRO ADDSIGN sg, r, q         \ Set (S A) = (S r) + (sg q), just like LL38
 LDA sg
 EOR S
 BMI am
 LDA r
 CLC
 ADC q
 BCC ad
 CLC
 BCC ad
.am
 LDA r
 SEC
 SBC q
 BCS ad
 EOR #$FF
 ADC #1
 TAX
 LDA S
 EOR #%10000000
 STA S
 TXA
.ad
ENDMACRO

MACRO MATMUL p                 \ Multiply the coordinate in LLO/LHI by the matrix
 LDA #0                        \ entry whose logarithms have been poked into the
 CLC                           \ two LDA instructions
 ADC LLO
 BMI mo
 LDA #0
 ADC LHI
 BCC mz
 TAX
 LDA antilog,X
 BCS md
.mo
 LDA #0
 ADC LHI
 BCC mz
 TAX
 LDA antilogODD,X
 BCS md
.mz
 LDA #0
.md
 STA p
ENDMACRO

MACRO ROWSUM p, m              \ Set (S A) = the dot product of row m of the matrix
 LDA VS1                       \ with the vertex
 EOR XX16+m*6+1
 STA S
 LDA VS2
 EOR XX16+m*6+3
 EOR S
 BMI r1
 LDA p
 CLC
 ADC p+3
 STA R
 JMP r2
.r1
 LDA p
 SEC
 SBC p+3
 BCS P%+14
 EOR #$FF
 ADC #1
 TAX
 LDA S
 EOR #%10000000
 STA S
 TXA
 STA R
.r2
 LDA VS3
 EOR XX16+m*6+5
 EOR S
 BMI r3
 LDA R
 CLC
 ADC p+6
 JMP r4
.r3
 LDA R
 SEC
 SBC p+6
 BCS r4
 EOR #$FF
 ADC #1
 TAX
 LDA S
 EOR #%10000000
 STA S
 TXA
.r4
ENDMACRO

.LL17

 LDY #3                 \ Fetch the ship's blueprint from the REU
 LDA (XX0),Y
 JSR GETBODY

@original 37913-37930

 LDY #16                \ Normalise the matrix by looking up 256 * A / 197

.LL21

 LDA XX16,Y
 ASL A
 LDA XX16+1,Y
 ROL A
 TAX
 LDA D197,X
 STA XX16,Y
@original 37979-38033
 LDA (XX0),Y            \ The ship is exploding, so all its faces are visible
@original 38062-38103
 LSR A
 LSR A
 STA XX20               \ XX20 = number of faces
@original 38108-38193

 LDX #0                 \ Work out which faces are visible

.LL86

 STX CNT
 LDA BFFL,X
 STA XX12+1
 AND #%00011111
 CMP XX4
 BCS LL87
 LDA #255               \ Too far away for this face to hide anything
 STA XX2,X
 JMP LL88

.LL87

 LDA XX12+1
 ASL A
 STA XX12+3
 ASL A
 STA XX12+5
 LDA BFFX,X
 STA XX12
 LDA BFFY,X
 STA XX12+2
 LDA BFFZ,X
 STA XX12+4
 LDX XX17
 CPX #4
 BCC LL92
@original 38295-38432

 FASTMUL XX12, XX15
 STA R
 LDA XX12+1
 EOR XX15+1
 STA S
 FASTMUL XX12+2, XX15+2
 STA Q
 LDA XX12+3
 EOR XX15+3
 STA T
 ADDSIGN T, R, Q
 STA R
 FASTMUL XX12+4, XX15+4
 STA Q
 LDA XX15+5
 EOR XX12+5
 STA T
 ADDSIGN T, R, Q
 BIT S
 BMI P%+4
 LDA #0
 LDX CNT
 STA XX2,X

.LL88

 INX
 CPX XX20
 BCS LL42
 JMP LL86

.LL42

 JSR SHADEF             \ Work out how bright its faces are

 BIT NEARF              \ If it's a station that we're close to then NEARV will do the
 BPL P%+5               \ rest
 JMP LL72

 INC NNEAR              \ Count ships for TCALC

 LDY XX16+2             \ Transpose the matrix
@original 38594-38618

 \ Look up the logarithms of all nine entries in the matrix and poke them into the
 \ multiplication code

 LDY XX16+0
 LDA log,Y
 STA LLM00+8
 STA LLM00+20
 LDA logL,Y
 STA LLM00+1
 LDY XX16+2
 LDA log,Y
 STA LLM01+8
 STA LLM01+20
 LDA logL,Y
 STA LLM01+1
 LDY XX16+4
 LDA log,Y
 STA LLM02+8
 STA LLM02+20
 LDA logL,Y
 STA LLM02+1
 LDY XX16+6
 LDA log,Y
 STA LLM10+8
 STA LLM10+20
 LDA logL,Y
 STA LLM10+1
 LDY XX16+8
 LDA log,Y
 STA LLM11+8
 STA LLM11+20
 LDA logL,Y
 STA LLM11+1
 LDY XX16+10
 LDA log,Y
 STA LLM12+8
 STA LLM12+20
 LDA logL,Y
 STA LLM12+1
 LDY XX16+12
 LDA log,Y
 STA LLM20+8
 STA LLM20+20
 LDA logL,Y
 STA LLM20+1
 LDY XX16+14
 LDA log,Y
 STA LLM21+8
 STA LLM21+20
 LDA logL,Y
 STA LLM21+1
 LDY XX16+16
 LDA log,Y
 STA LLM22+8
 STA LLM22+20
 LDA logL,Y
 STA LLM22+1

 LDX #PRODS+8-VLX       \ Zero the previous vertex and its products
 LDA #0

.LLM2

 STA VLX,X
 DEX
 BPL LLM2

 LDY #16
 LDA (XX0),Y
 STA XX20               \ XX20 = number of vertices
 LDA #0
 STA CNT
 STA VN

.LL48

 LDY VN
 LDA BVFL,Y
 STA VS1
 BIT DBF                \ The shading needs all of them
 BMI LL49
 AND #%00011111
 CMP XX4
 BCC LL49X
 LDX BVF1,Y             \ Skip this vertex if none of its faces are visible
 LDA XX2,X
 BNE LL49
 LDX BVF2,Y
 LDA XX2,X
 BNE LL49
 LDX BVF3,Y
 LDA XX2,X
 BNE LL49
 LDX BVF4,Y
 LDA XX2,X
 BNE LL49

.LL49X

 LDX CNT                \ Mark it as unknown, for MORPH
 LDA #$80
 STA XX3+3,X

 JMP LL50

.LL49

 LDA VS1                \ Extract the signs of the three coordinates
 ASL A
 STA VS2
 ASL A
 STA VS3

 LDX BVX,Y              \ Only do the multiplications for the coordinates that are
 CPX VLX                \ different to those of the last vertex, as ships are full
 BEQ LLVY               \ of symmetrical pairs
 STX VLX
 LDA logL,X
 STA LLO
 LDA log,X
 STA LHI
.LLM00
 MATMUL PRODS
.LLM10
 MATMUL PRODS+1
.LLM20
 MATMUL PRODS+2

.LLVY

 LDX BVY,Y
 CPX VLY
 BEQ LLVZ
 STX VLY
 LDA logL,X
 STA LLO
 LDA log,X
 STA LHI
.LLM01
 MATMUL PRODS+3
.LLM11
 MATMUL PRODS+4
.LLM21
 MATMUL PRODS+5

.LLVZ

 LDX BVZ,Y
 CPX VLZ
 BEQ LLVS
 STX VLZ
 LDA logL,X
 STA LLO
 LDA log,X
 STA LHI
.LLM02
 MATMUL PRODS+6
.LLM12
 MATMUL PRODS+7
.LLM22
 MATMUL PRODS+8

.LLVS

 ROWSUM PRODS, 0        \ x-coordinate
 STA T
 LDA XX1+2
 STA XX15+2
 EOR S
 BMI LL52
 CLC
 LDA T
@original 38832-38848
 SBC T
@original 38850-38875

 ROWSUM PRODS+1, 1      \ y-coordinate
 STA T
 LDA XX1+5
 STA XX15+5
 EOR S
 BMI LL54
 CLC
 LDA T
@original 38889-38905
 SBC T
@original 38907-38933

 ROWSUM PRODS+2, 2      \ z-coordinate
 BIT S
 BMI LL56
@original 38941-38971

 LDX Q                  \ Calculate (U R) = 256 * A / Q when A >= Q
@original 38974-39030

.LL56

 STA T
 LDA XX1+6
 SEC
 SBC T
@original 39121-39204

 LDX T
 STX Q
 LDA XX15
 CMP Q
 BCC LL69
 JSR LL61
 JMP LL65

.LL62A

 LDA #0                 \ The result of a division is zero
 BEQ LL69C

.LL62B

 LDA #255
 BNE LL69C

.LL62

 LDA log,Y              \ Odd half of the division
 SBC log,X
 BCS LL62B
 TAX
 LDA antilogODD,X
 JMP LL69C

.LL69

 TAY                    \ Calculate R = 256 * A / Q when A < Q
 BEQ LL62A
 LDA logL,Y
 SEC
 SBC logL,X
 BMI LL62
 LDA log,Y
 SBC log,X
 BCS LL62B
 TAX
 LDA antilog,X

.LL69C

 LDX CNT                \ The quick version, as U is zero
 BIT XX15+2
 BMI LL69D
 CLC
 ADC #128
 STA XX3,X
 LDA #0
 ADC #0
 STA XX3+1,X
 JMP LL66

.LL69D

 STA R
 LDA #128
 SEC
 SBC R
 STA XX3,X
 LDA #0
 SBC #0
 STA XX3+1,X
 JMP LL66

.LL65

 LDX CNT
 LDA XX15+2
 BMI LL65A
 LDA R
 CLC
 ADC #128
 STA XX3,X
 LDA U
 ADC #0
 STA XX3+1,X
 JMP LL66

.LL65A

 LDA #128
 SEC
 SBC R
 STA XX3,X
 LDA #0
 SBC U
 STA XX3+1,X

.LL66

 LDA #0
 STA U
 LDX T
 STX Q
 LDA XX15+3
 CMP Q
 BCC LL67
 JSR LL61
 JMP LL68

.LL67A

 LDA #0
 BEQ LL67C

.LL67B

 LDA #255
 BNE LL67C

.LL67D

 LDA log,Y
 SBC log,X
 BCS LL67B
 TAX
 LDA antilogODD,X
 JMP LL67C

.LL67

 TAY
 BEQ LL67A
 LDA logL,Y
 SEC
 SBC logL,X
 BMI LL67D
 LDA log,Y
 SBC log,X
 BCS LL67B
 TAX
 LDA antilog,X

.LL67C

 STA R

.LL68

 LDX CNT
 LDA XX15+5
 BMI LL70
 LDA #Y
 SEC
 SBC R
 STA XX3+2,X
 LDA #0
 SBC U
 STA XX3+3,X
 JMP LL50

.LL70

 LDA #Y
 CLC
 ADC R
 STA XX3+2,X
 LDA #0
 ADC U
 STA XX3+3,X

.LL50

 INC VN                 \ Move on to the next vertex
 LDA CNT
 CLC
 ADC #4
 STA CNT
 LDA VN
@original 39404-39446
 BIT DBF                \ Only erase the old ship if we are single-buffered
 BMI LL74
@original 39449-39474
 LDY #5
 LDA (XX0),Y
 STA T1
 BIT XX1+31
 BVC LL170
 LDA XX1+31             \ The ship is firing its laser at us
@original 39487-39555
 JSR LLDRAW

.LL170

 LDY XX17

.LL75

 LDA BEVA,Y
 CMP XX4
 BCC LL78A
 LDX BEF1,Y
 LDA XX2,X
 BNE LL79
 LDX BEF2,Y
 LDA XX2,X
 BEQ LL78A

.LL79

 JSR EDGEOK
 BCC P%+5               \ Don't draw it if it's between two faces
.LL78A
 JMP LL78

 STY XX17
 JSR EDGEV
 BCS LL79D
 BIT dontclip
 BMI LL79B
 LDA XX3+1,X            \ If both ends are on-screen then there is no need to clip
 ORA XX3+3,X
 ORA XX3+1,Y
 ORA XX3+3,Y
 BNE LL79B
 LDA XX3+2,X
 CMP #Y*2
 BCS LL79B
 STA Y1
 LDA XX3+2,Y
 CMP #Y*2
 BCS LL79B
 STA Y2
 LDA XX3,X
 STA X1
 LDA XX3,Y
 STA X2

.LL79C

 JSR LLDRAW

.LL79D

 LDY XX17

.LL78

 INY
 CPY XX20
 BCC LL75

.LL81

 BIT DBF
 BMI LL81A
 LDA U

.LL81B

 LDY #0
 STA (XX19),Y
 JMP LL155

.LL81A

 RTS

.LL79B

@original 39706-39716
 LDA XX3,Y
 STA XX15+4
 LDA XX3+3,Y
 STA XX12+1
 LDA XX3+2,Y
 STA XX12
 LDA XX3+1,Y
 STA XX15+5
 JSR LL147
 BCC LL79C
 BCS LL79D

.LLDRAW

 BIT DBF                \ If we are double-buffered then draw the line now
 BPL P%+5
 JMP LL30
 LDY U                  \ Otherwise add it to the ship line heap
 CPY T1
 BCS LL81A
@original 40287-40307
 RTS

