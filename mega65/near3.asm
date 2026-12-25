\ This is another overlay that goes at SMOOTHA. SOLID fetches it when it's needed, and
\ STAREND puts things back as they were

 CAMA = SMOOTHA+$700-160 \ Corners in space: x and y (four bytes for each corner), and then
 CAMB = LSO              \ z, in units that are 1/12 of the usual ones
 CUT = 144              \ Where to put the corners that NEDGE makes
 NVEC = CAMA - 90       \ The station's orientation, then its position
 NPOS = NVEC + 18
 NIN = NPOS + 6
 NOUT = NIN + 6
 nvn = NOUT + 6
 nto = nvn + 1
 nri = nvn + 2
 nrj = nvn + 3
 edvx = nvn + 4
 edvy = nvn + 5
 edvc = nvn + 6
 edva = nvn + 7
 ntb = nvn + 8
 nti = nvn + 9
 ntl = nvn + 10
 ntr = nvn + 11
 ntxs = nvn + 12
 ntu = nvn + 13         \ (These two have to be together)
 ntv = nvn + 14
 ntw = nvn + 15
 nth = nvn + 16
 NFX = NVEC + 58         \ How far each face is turned to the side, and up or down
 NFY = NFX + 16

 tUx = 60               \ These go after the ones that the texture routine uses
 tVx = 64
 tPx = 68
 tUy = 72
 tVy = 76
 tPy = 80
 tUz = 84
 tVz = 88
 tPz = 92
 tex = tSU              \ And these are done with by the time that it needs the space
 tey = tR
 tdet = tK
 tu0 = tSV
 tv0 = tU
 tc = tV
 tf = tX
 ta = tA                \ These are minus the things in brackets. They turn into the slopes
 tb = tB
 td = tD
 te = tE

\ ******************************************************************************
\
\       Name: NEARV
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: Work out where the corners of a station are, and which faces we can see
\
\ ******************************************************************************

.NEARV

 JSR REUIN
 LDX #16                \ NVEC = the orientation, as signed numbers
.nev1
 LDA INWK+10,X
 BPL nev2
 AND #%01111111
 STA T
 SEC
 LDA #0
 SBC INWK+9,X
 STA NVEC,X
 LDA #0
 SBC T
 JMP nev3
.nev2
 LDY INWK+9,X
 PHA
 TYA
 STA NVEC,X
 PLA
.nev3
 STA NVEC+1,X
 DEX
 DEX
 BPL nev1

 LDX #7                 \ NPOS = (x, y, z) * 12
 LDA #0
.nev4
 STA $D770,X
 DEX
 BPL nev4
 LDA #12
 STA $D774
 LDX #0
 LDY #0
.nev5
 LDA INWK,X
 STA $D770
 LDA INWK+1,X
 STA $D771
 LDA INWK+2,X
 ASL A
 LDA $D778
 BCC nev6
 EOR #$FF
 ADC #0
 STA NPOS,Y
 LDA $D779
 EOR #$FF
 ADC #0
 JMP nev7
.nev6
 STA NPOS,Y
 LDA $D779
.nev7
 STA NPOS+1,Y
 INX
 INX
 INX
 INY
 INY
 CPY #6
 BNE nev5

 LDA #0                 \ Now for the corners
.nev8
 STA nvn
 JSR REUOUT
 LDA nvn
 ASL A
 ADC nvn
 ASL A
 LDY #8                 \ Six times the number of corners
 CMP (XX0),Y
 BCS nev12
 LDY nvn
 LDA BVFL,Y
 ASL A
 PHA
 LDA BVX,Y
 LDX #4
 JSR nevin
 PLA
 ASL A
 PHA
 LDA BVY,Y
 LDX #2
 JSR nevin
 PLA
 ASL A
 LDA BVZ,Y
 LDX #0
 JSR nevin
 JSR REUIN
 JSR NROT
 LDA nvn
 ASL A
 ASL A
 TAX
 CLC
 LDA NOUT
 ADC NPOS
 STA CAMA,X
 LDA NOUT+1
 ADC NPOS+1
 STA CAMA+1,X
 CLC
 LDA NOUT+2
 ADC NPOS+2
 STA CAMA+2,X
 LDA NOUT+3
 ADC NPOS+3
 STA CAMA+3,X
 CLC
 LDA NOUT+4
 ADC NPOS+4
 STA CAMB,X
 LDA NOUT+5
 ADC NPOS+5
 STA CAMB+1,X
 JSR NPROJ
 LDX nvn
 INX
 TXA
 JMP nev8
.nev12

 JSR getlist
 JSR REUIN              \ We can see a face if it's pointing towards us, i.e. if the
.nev9                   \ vector to one of its corners goes the other way
 LDY #0
 STY NIN
 STY NIN+2
 STY NIN+4
 LDA (fptr),Y
 STA nvn
 CMP #255
 BNE P%+5
 JMP nev11
 AND #%00010000
 BEQ P%+5
 JMP nev10
 INY
 LDA (fptr),Y
 STA NIN+5
 INY
 LDA (fptr),Y
 STA NIN+3
 INY
 LDA (fptr),Y
 STA NIN+1
 JSR NROT
 LDA nvn
 AND #%00001111
 TAX
 LDA NOUT+1
 JSR nevab
 STA NFX,X
 LDA NOUT+3
 JSR nevab
 STA NFY,X
 LDY #4                 \ Which side of it are we on? Work out p1 . ((p2 - p1) x (p3 - p1)),
 LDA (fptr),Y           \ where those are three of its corners, which always go round the
 CLC                    \ same way. The normal isn't quite good enough for this, as the
 ADC #7                 \ station's orientation isn't very accurate
 STA nri
 LDA #0
.nev13
 STA nrj
 LDY nri
 INC nri
 LDA (fptr),Y
 TAX
 LDA CAMA,X
 LDY CAMA+1,X
 JSR nword
 LDA CAMA+2,X
 LDY CAMA+3,X
 JSR nword
 LDA CAMB,X
 LDY CAMB+1,X
 JSR nword
 LDA nrj
 CMP #36
 BNE nev13
 LDY #nvops-ntops
 JSR ntrun
 LDA nvn
 AND #%00001111
 TAX
 LDA TV+44+3
 AND #%10000000
 STA XX2,X
.nev10
 JSR nextface
 JMP nev9
.nev11
 LDA #0
 STA CUTN
 JMP REUOUT

.nevab

 ORA #0                 \ A = |A|, or thereabouts
 BPL P%+4
 EOR #$FF
 RTS

.nevin

 PHP                    \ NIN+X = A * 32, or minus that if the C flag is set
 LSR A
 ROR NIN,X
 LSR A
 ROR NIN,X
 LSR A
 ROR NIN,X
 STA NIN+1,X
 LDA NIN,X
 AND #%11100000
 PLP
 BCC nvi1
 EOR #$FF
 ADC #0
 STA NIN,X
 LDA NIN+1,X
 EOR #$FF
 ADC #0
 STA NIN+1,X
 RTS
.nvi1
 STA NIN,X
 RTS

.nword

 STX nto                \ TV+nrj = (Y A) / 256, and go on to the next one
 LDX nrj
 STA TV+1,X
 TYA
 STA TV+2,X
 LDA #0
 STA TV,X
 CPY #%10000000
 BCC P%+4
 LDA #$FF
 STA TV+3,X
 INX
 INX
 INX
 INX
 STX nrj
 LDX nto
 RTS

.NROT

 LDX #0                 \ NOUT = (NIN * the orientation) / 65536
.nro1
 LDA #0
 STA TV+tP
 STA TV+tP+2
 STA TV+tP+3
 LDA #$80
 STA TV+tP+1
 STX nrj
 TXA
 TAY
 LDX #0
.nro2
 LDA NIN,X
 STA $D770
 LDA NIN+1,X
 JSR sexa
 LDA NVEC,Y
 STA $D774
 LDA NVEC+1,Y
 JSR sexb
 STX nri
 LDX #tP
 JSR txma2
 LDX nri
 TYA
 CLC
 ADC #6
 TAY
 INX
 INX
 CPX #6
 BNE nro2
 LDX nrj
 LDA TV+tP+2
 STA NOUT,X
 LDA TV+tP+3
 STA NOUT+1,X
 INX
 INX
 CPX #6
 BNE nro1
 RTS

.NPROJ

 LDA CAMA,X             \ Work out where corner X is on the screen
 LDY CAMA+1,X
 JSR npr1
 LDA TV+tP+2
 ADC #128
 STA XX3,X
 LDA TV+tP+3
 ADC #0
 STA XX3+1,X
 LDA CAMA+2,X
 LDY CAMA+3,X
 JSR npr1
 LDA TV+tP+2
 ADC #0
 STA TV+tP+2
 LDA TV+tP+3
 ADC #0
 STA TV+tP+3
 LDA #72
 SEC
 SBC TV+tP+2
 STA XX3+2,X
 LDA #0
 SBC TV+tP+3
 STA XX3+3,X
 RTS
.npr1
 STA TV+tP+2
 STY TV+tP+3
 LDA CAMB,X
 STA TV+tX+1
 LDA CAMB+1,X
 STA TV+tX+2
 LDA #0
 STA TV+tP
 STA TV+tP+1
 STA TV+tX
 STA TV+tX+3
 STX nto
 LDX #tP
 LDY #tX
 LDA #tP
 JSR tdiv
 LDX nto
 LDA TV+tP+1            \ C = rounding
 ASL A
 RTS

\ ******************************************************************************
\
\       Name: NEDGE
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: The part of EDGEV that's for stations that are near
\
\ ******************************************************************************

.NEDGE

 CPY #255
 BNE edv1
 LDA CUTN               \ There are always two cuts if there are any
 CMP #2
 LDA #0
 STA CUTN
 LDX #CUT
 LDY #CUT+4
 BCS edv5
.edv8
 SEC
 RTS
.edv1
 LDX BEA,Y
 LDA BEB,Y
 TAY
 LDA CAMB+1,X           \ In front of us means that z is at least 256 / 12
 BMI edv2
 BNE edv3
.edv2
 LDA CAMB+1,Y
 BMI edv8
 BEQ edv8
 STX T                  \ Swap them, so X is the one that's in front
 TYA
 TAX
 LDY T
 JMP edv4
.edv3
 LDA CAMB+1,Y
 BMI edv4
 BEQ edv4
.edv5
 CLC
 RTS

.edv4
 STX edvx               \ How far along is the cut?
 JSR REUIN
 LDA #0
 STA TV+tP
 STA TV+tP+1
 STA TV+tQ
 STA TV+tQ+1
 LDA CAMB,X             \ (z1 - 256) / (z1 - z2)
 STA TV+tP+2
 SEC
 SBC CAMB,Y
 STA TV+tQ+2
 LDA CAMB+1,X
 STA TV+tP+3
 DEC TV+tP+3
 SBC CAMB+1,Y
 STA TV+tQ+3
 STY edvy
 LDX #tP
 LDY #tQ
 LDA #tV
 JSR tdiv
 LDA CUTN
 INC CUTN
 AND #1
 ASL A
 ASL A
 ADC #CUT
 STA edvc
 LDA #0
 JSR edvi
 LDA #2
 JSR edvi
 LDX edvc
 LDA #0
 STA CAMB,X
 LDA #1
 STA CAMB+1,X
 JSR NPROJ
 JSR REUOUT
 LDX edvx
 LDY edvc
 CLC
 RTS

.edvi

 STA edva               \ Interpolate x (A = 0) or y (A = 2)
 ORA edvx
 TAX
 LDA edva
 ORA edvy
 TAY
 LDA #0
 STA TV+tP
 STA TV+tP+1
 LDA CAMA,Y
 SEC
 SBC CAMA,X
 STA TV+tP+2
 LDA CAMA+1,Y
 SBC CAMA+1,X
 STA TV+tP+3
 LDX #tP
 LDY #tV
 LDA #tP
 JSR tmuls
 LDA edva
 ORA edvx
 TAX
 LDA edva
 ORA edvc
 TAY
 LDA CAMA,X
 CLC
 ADC TV+tP+2
 STA CAMA,Y
 LDA CAMA+1,X
 ADC TV+tP+3
 STA CAMA+1,Y
 RTS


\ ------------------------------------------------------------------------------
\ The sums for NEARTEX, which explains what they are for
\ ------------------------------------------------------------------------------

 MACRO TMUL x, y, d
  EQUB x, y, d
 ENDMACRO
 MACRO TDIV x, y, d
  EQUB x+1, y, d
 ENDMACRO
 MACRO TSUB x, y
  EQUB x+2, y
 ENDMACRO
 MACRO TADD x, y
  EQUB x+3, y
 ENDMACRO

.ntfine

 LDX tmip               \ If the texture has been stretched a lot, then have 2, 4 or 8 rows in
 BEQ P%+3               \ TBUF for each of its rows, so slanted lines don't have big steps in
 RTS                    \ them. There's no room to do all of it like that, just the part near
 LDX #tQ                \ the middle of the tile. First work out how much of it we need
 LDY #tP
 JSR tabs
 LDA txr
 SEC
 SBC txl
 LSR A
 LDX #tP
 JSR ntsz
 LDX #tSV
 LDY #tD
 JSR tabs
 LDX #tD
 LDA nth
 JSR ntsz
 LDX #tP
 LDY #tD
 JSR tadd
 LDA TV+tP+3
 BNE ntf9
 LDY #0
 LDA TV+tP+2
.ntf1
 ASL A
 BCS ntf2
 CMP #45
 BCS ntf2
 INY
 CPY #3
 BNE ntf1
.ntf2
 LDA TV+tP+2
 CMP #45
 BCS ntf9
 LDX #0                 \ X = 1 if u and v have been swapped
 LDA tori
 BNE P%+3
 INX
 LDA ntu,X
 STA txvs
 STA txr0
 ASL A
 BCC P%+5
 DEC txvs+1
 LDA TV+tV+2            \ V = (V - middle) * 2, 4 or 8
 SEC
 SBC txvs
 STA TV+tV+2
 LDA TV+tV+3
 SBC txvs+1
 STA TV+tV+3
 LDA #48
 STA nri
 TYA
 BEQ ntf4
.ntf3
 LDX #tV
 JSR ntdbl
 LDX #tQ
 JSR ntdbl
 LDX #tSV
 JSR ntdbl
 LDX #tR
 JSR thalf
 ASL txvs
 ROL txvs+1
 SEC
 ROL txsm
 LSR nri
 DEY
 BNE ntf3
.ntf4
 LDA txr0
 SEC
 SBC nri
 STA txr0
.ntf9
 RTS

.ntsz

 ADC #1                 \ TV+X = TV+X * A, or slightly more
 STA TV+tE+2
 LDA #0
 STA TV+tE
 STA TV+tE+1
 STA TV+tE+3
 TXA
 LDY #tE
 JMP tmuls

.ntdbl

 ASL TV,X
 ROL TV+1,X
 ROL TV+2,X
 ROL TV+3,X
 RTS

.ntrun

 LDA ntops,Y            \ Do a list of sums. The bottom two bits of the first byte say
 INY                    \ which: 0 = *, 1 = /, 2 = -, 3 = +
 CMP #255
 BEQ ntr6
 PHA
 AND #%11111100
 TAX
 LDA ntops,Y
 INY
 STA nto
 PLA
 AND #%00000011
 STA nrj
 CMP #2
 BCS ntr1
 LDA ntops,Y
 INY
 STA tdst
.ntr1
 STY nri
 LDY nto
 LDA nrj
 BEQ ntr2
 LSR A
 BEQ ntr3
 BCS ntr4
 JSR tsub
 JMP ntr5
.ntr4
 JSR tadd
 JMP ntr5
.ntr2
 LDA tdst
 JSR tmuls
 JMP ntr5
.ntr3
 LDA tdst
 JSR tdiv
.ntr5
 LDY nri
 JMP ntrun
.ntr6
 RTS

.ntops

 TMUL tex, tUz, ta
 TSUB ta, tUx
 TMUL tex, tVz, tb
 TSUB tb, tVx
 TMUL tex, tPz, tc
 TSUB tc, tPx
 TMUL tey, tUz, td
 TSUB td, tUy
 TMUL tey, tVz, te
 TSUB te, tVy
 TMUL tey, tPz, tf
 TSUB tf, tPy
 TMUL ta, te, tdet
 TMUL tb, td, tP
 TSUB tdet, tP
 EQUB 255
 TMUL tb, tf, tu0
 TMUL tc, te, tP
 TSUB tu0, tP
 TDIV tu0, tdet, tu0
 TMUL tc, td, tv0
 TMUL ta, tf, tP
 TSUB tv0, tP
 TDIV tv0, tdet, tv0
 TMUL tUz, tu0, tP
 TMUL tVz, tv0, tQ
 TADD tP, tQ
 TADD tP, tPz
 EQUB 255
 TDIV ta, tP, tA
 TDIV tb, tP, tB
 TDIV td, tP, tD
 TDIV te, tP, tE
 TMUL tA, tu0, tQ
 TADD tCX, tQ
 TMUL tB, tv0, tQ
 TADD tCX, tQ
 TMUL tD, tu0, tQ
 TSUB tCY, tQ
 TMUL tE, tv0, tQ
 TSUB tCY, tQ
 EQUB 255

.nvops

 TSUB 12, 0
 TSUB 24, 0
 TSUB 16, 4
 TSUB 28, 4
 TSUB 20, 8
 TSUB 32, 8
 TMUL 16, 32, 44
 TMUL 20, 28, 40
 TSUB 44, 40
 TMUL 44, 0, 44
 TMUL 20, 24, 36
 TMUL 12, 32, 40
 TSUB 36, 40
 TMUL 36, 4, 36
 TADD 44, 36
 TMUL 12, 28, 36
 TMUL 16, 24, 40
 TSUB 36, 40
 TMUL 36, 8, 36
 TADD 44, 36
 EQUB 255
