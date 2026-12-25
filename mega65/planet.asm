\ This is another overlay that goes at SMOOTHA. DRAWPLANET fetches it when it's needed

\ ******************************************************************************
\
\       Name: PLANETTEX
\       Type: Subroutine
\   Category: Drawing planets
\    Summary: Draw a planet with radius K at (K3, K4)
\
\ ------------------------------------------------------------------------------
\
\ We don't have time to work out a whole globe for every frame, but we don't need to. The
\ side of the planet that we can see only changes slowly, however much we turn, because
\ turning our ship just moves it and tilts it. So there's a picture of the globe with its
\ north pole at the top, and all that we have to do for each frame is to rotate and squash
\ it, which the DMA controller can do in two passes, as in TEXFACE:
\
\   * Each row of the picture is stretched across and moved sideways, into TBUF
\
\   * Each column of that is stretched up and down, on to the screen
\
\ While that's going on we paint the next picture, a few rows at a time, and swap to it when
\ it's ready, which is about once a second. It's a little further round, as the planet
\ turns. There's no waiting for that if the picture is too far out, which happens when we
\ arrive somewhere: it's all done at once.
\
\ This is the first part, which looks after the pictures. PLANETDRAW is the second.
\
\ See PLANETGEN for the tables that this uses.
\
\ ******************************************************************************

 MACRO TCON x, f, i     \ x = i + f / 256
  EQUB x+$80, f, i
 ENDMACRO

.PLANETTEX

 LDA #255               \ The tables go where the list of a ship's faces was
 STA SHTYPE
 LDX #LO(dl_pl1)        \ Fetch the tables
 LDY #HI(dl_pl1)
 JSR DMALIST
 JSR REUIN

\ ------------------------------------------------------------------------------
\ Which part of the planet is facing us, and which way is up?
\ ------------------------------------------------------------------------------

 LDX #8                 \ (lx, ly, lz) = the direction of the planet, scaled so that the
 \ largest part is between 0.25 and 0.5
.pla1
 LDA INWK,X
 STA TV,X               \ The three bytes of x, y and z go to TV, TV+3 and TV+6 for now
 DEX
 BPL pla1
 LDX #6
.pla2
 LDA TV+2,X
 AND #%01111111
 STA TV+2,X
 DEX
 DEX
 DEX
 BPL pla2
.pla3
 LDA TV+2
 ORA TV+5
 ORA TV+8
 AND #%11000000
 BNE pla5
 LDX #6
.pla4
 ASL TV,X
 ROL TV+1,X
 ROL TV+2,X
 DEX
 DEX
 DEX
 BPL pla4
 BMI pla3
.pla5
 LDY TV+8               \ Move them apart, starting with z
 LDA TV+7
 LDX #plz
 JSR psm
 LDA INWK+8
 JSR psgn
 LDY TV+5
 LDA TV+4
 LDX #ply
 JSR psm
 LDA INWK+5
 JSR psgn
 LDY TV+2
 LDA TV+1
 LDX #plx
 JSR psm
 LDA INWK+2
 JSR psgn

 LDX #9                 \ How far along each of the planet's axes are we? The last one
 LDA #pd2               \ goes through the poles
 JSR pdot
 LDX #21
 LDA #pd1
 JSR pdot
 LDX #15
 LDA #pdp
 JSR pdot
 LDX #LO(pops1)       \ Which way does that point on the screen?
 LDY #HI(pops1)
 JSR psq
 LDX #LO(pops2)
 LDY #HI(pops2)
 JSR prun
 LDX #LO(pops3)       \ And the latitude and longitude that are facing us
 LDY #HI(pops3)
 JSR psq
 LDX #LO(pops4)
 LDY #HI(pops4)
 JSR prun
 LDX #pdp
 JSR tneg
 LDX #3
.pla6
 LDA TV+pdp,X           \ sine
 STA pcsin,X
 DEX
 BPL pla6
 LDX #LO(pops5)
 LDY #HI(pops5)
 JSR psq
 LDX #3
.pla7
 LDA TV+pr,X            \ cosine
 STA pccos,X
 DEX
 BPL pla7
 LDA #0
 STA za
 STA za+1
 LDA #$40
 STA za+2
 LDA #$08
 STA za+3
 LDA TV+pd2+2           \ nosev points towards us, unlike the others
 EOR #$7F
 STA za
 LDA TV+pd1+2
 LDX TV+pd1+3
 BPL P%+4
 EOR #$FF
 STA za+1
 ZLOAD 0
 FARLDA za
 TAY
 INC za+2
 FARLDA za
 LDX TV+pd1+3
 BPL pla8
 EOR #$FF
 TAX
 TYA
 EOR #$FF
 TAY
 TXA
.pla8
 STA pclon
 TYA
 CLC
 ADC QQ15+3             \ So that they don't all look the same
 STA pclon+1

\ ------------------------------------------------------------------------------
\ Is the picture that we have near enough? If not, paint it now
\ ------------------------------------------------------------------------------

 LDA pval
 BEQ pla10
 LDA pclon+1
 SEC
 SBC pflon
 CLC
 ADC #14
 CMP #29
 BCS pla10
 LDA pcsin+1
 SEC
 SBC pflat
 CLC
 ADC #16
 CMP #33
 BCC pla12
.pla10
 LDA #0
 STA prow
.pla11
 JSR paint
 LDA prow
 BNE pla11
.pla12

 LDA #PROWS             \ Get on with the next picture, unless this is the first frame of a
 STA ptop               \ step, as working out the step has already used some of the time
 STA SFILL
 STA pval
 LDX NEARP              \ Don't do any when there's a station close by either, as those take
 LDA #0                 \ a while to draw
 STA NEARP
 TXA
 BNE pla92
 LDA DRAWN
 CMP #2
 BCC pla92
.pla91
 JSR paint
 DEC ptop
 BNE pla91
.pla92
 LDX #LO(dl_pl3)
 LDY #HI(dl_pl3)
 JMP DMALIST

\ ------------------------------------------------------------------------------
\ Paint one row of the picture
\ ------------------------------------------------------------------------------

.paint

 LDX #LO(dl_pr0)        \ Start with something dark
 LDY #HI(dl_pr0)
 JSR DMALIST
 JSR REUIN
 LDA prow
 BEQ P%+5
 JMP pnt4
 LDX #3                 \ It's a new picture, so work out where to start
.pnt1
 LDA pcsin,X
 STA TV+pp,X
 STA psi,X
 LDA pccos,X
 STA TV+pq,X
 DEX
 BPL pnt1
 LDX #LO(pops9)
 LDY #HI(pops9)
 JSR prun
 LDX #3
.pnt2
 LDA TV+pd1,X           \ cos * 0.66
 STA pci,X
 LDA TV+pvx,X
 STA pvc,X
 LDA TV+pvy,X
 STA pvb,X
 DEX
 BPL pnt2
 LDX #pd2               \ -sin * 0.66
 JSR tneg
 LDX #0
.pnt3
 LDA TV+pvz+2           \ Rounded to the nearest one
 STA PWS,X
 LDA TV+pdp+2
 STA PWC,X
 STX prow
 LDX #pvz
 LDY #pd2
 JSR tadd
 LDX #pdp
 LDY #pq
 JSR tadd
 LDX prow
 INX
 CPX #98
 BNE pnt3
 LDA pclon+1
 STA pnlon
 LDA pspin              \ The planet turns by a quarter of a degree or so each time
 CLC
 ADC #40
 STA pspin
 BCC P%+5
 INC pspin+1
 CLC
 ADC pclon
 STA plon
 LDA pspin+1
 ADC pclon+1
 STA plon+1
 LDA pcsin+1
 STA pnlat
 LDA #192
 STA pdst
 LDA #0
 STA pdst+1
 LDA #1
 STA prow

.pnt4

 LDA #0                 \ Set up the addresses
 STA zw
 STA zs
 STA za+1
 STA zu
 LDA prow
 STA zs+1
 SEC
 SBC #96
 BCS P%+6
 EOR #$FF
 ADC #1
 ORA #$80
 STA zw+1
 LDA #$40
 STA zw+2
 STA za+2
 LDA #$42
 STA zs+2
 LDA #$43
 STA zt+2
 LDA #$08
 STA zw+3
 STA zs+3
 STA za+3
 STA zt+3
.pnt5
 ZLOAD 0
 FARLDA zw              \ How far does it stick out here?
 BMI pnt8
 TAX
 LDA PWS,X              \ The row of the surface
 CLC
 ADC pvc+2
 STA zt+1
 LDA PWC,X              \ The angle, from how far across and how far back it is
 CLC
 ADC pvb+2
 STA za
 FARLDA za
 STA zan
 INC za+2
 FARLDA za
 STA zaf
 DEC za+2
 LDX zu
 LDA plon               \ On the right
 SEC
 SBC zaf
 LDA plon+1
 SBC zan
 STA zt
 FARLDA zt
 EQUB $EA, $12, zs      \ ORA [zs],Z
 TAY
 LDA PLUTB,Y
 STA PROWB+96,X
 LDA plon               \ And on the left
 CLC
 ADC zaf
 LDA plon+1
 ADC zan
 STA zt
 FARLDA zt
 ZLOAD 128
 EQUB $EA, $12, zs
 TAY
 TXA
 EOR #$FF
 TAX
 LDA PLUTB,Y
 STA PROWB+97-256,X
 INC zw
 INC zs
 INC za+1
 INC zu
 BNE pnt5
.pnt8

 LDX #1                 \ Copy it to the picture, and to the other version of that
.pnt9
 LDA pdst,X
 STA pr1d,X
 DEX
 BPL pnt9
 LDA prow
 STA pr2d
 LDA pfront
 EOR #2
 CLC
 ADC #4
 STA pr1b
 ADC #1
 STA pr2b
 LDX #LO(dl_pr1)
 LDY #HI(dl_pr1)
 JSR DMALIST
 JSR REUIN
 LDA pdst
 CLC
 ADC #192
 STA pdst
 BCC P%+5
 INC pdst+1
 CLC
 LDX #0
.pnt10
 LDA pvc,X
 ADC pci,X
 STA pvc,X
 INX
 TXA
 EOR #4
 BNE pnt10
 CLC
 LDX #0
.pnt11
 LDA pvb,X
 ADC psi,X
 STA pvb,X
 INX
 TXA
 EOR #4
 BNE pnt11
 INC prow
 LDA prow
 CMP #192
 BNE pnt12
 LDA #0                 \ That's it, so use it from now on
 STA prow
 LDA pfront
 EOR #2
 STA pfront
 LDA pnlat
 STA pflat
 LDA pnlon
 STA pflon
.pnt12
 RTS

\ ------------------------------------------------------------------------------
\ Subroutines
\ ------------------------------------------------------------------------------

.psm

 STA TV,X               \ TV+X = (Y A) / 65536
 TYA
 STA TV+1,X
 LDA #0
 STA TV+2,X
 STA TV+3,X
 RTS

.psgn

 ASL A                  \ Negate TV+X if bit 7 of A is set
 BCC P%+5
 JMP tneg
 RTS

.pdot

 PHA                    \ TV+A = (lx, ly, lz) . the vector at INWK+X, times 8. Leaves the
 LDA #pvx               \ vector in (vx, vy, vz)
 JSR pdo2
 LDA #pvy
 JSR pdo2
 LDA #pvz
 JSR pdo2
 LDX #LO(pops10)
 LDY #HI(pops10)
 JSR prun
 PLA
 TAX
 LDY #0
.pdo3
 LDA TV+pp,Y
 STA TV,X
 INX
 INY
 CPY #4
 BNE pdo3
.pdo1
 RTS
.pdo2
 STX pta                \ One part of it
 STA ptb
 LDA INWK+1,X
 PHA
 AND #%01111111
 TAY
 LDA INWK,X
 LDX ptb
 JSR psm
 PLA
 JSR psgn
 LDX pta
 INX
 INX
 RTS

.psq

 JSR prun               \ Do the sums at (Y X), and then r = SQRT(n)
 LDA #1
 LDY #0
 LDX #pr
 JSR pint
 LDA #8
 STA pta
.psq1
 LDX #LO(pops11)
 LDY #HI(pops11)
 JSR prun
 LDX #pr
 JSR thalf
 DEC pta
 BNE psq1
 RTS

.pops1
 TMUL pvx, plz, psx     \ (sx, sy) = where the pole points on the screen, times 8
 TMUL pvz, plx, pp
 TSUB psx, pp
 TADD psx, psx
 TADD psx, psx
 TADD psx, psx
 TMUL pvy, plz, psy
 TMUL pvz, ply, pp
 TSUB psy, pp
 TADD psy, psy
 TADD psy, psy
 TADD psy, psy
 TMUL psx, psx, pn
 TMUL psy, psy, pp
 TADD pn, pp
 EQUB 255
.pops2
 TDIV psx, pr, psx
 TDIV psy, pr, psy
 EQUB 255
.pops3
 TMUL pdp, pdp, pn
 TMUL pd1, pd1, pp
 TADD pn, pp
 TMUL pd2, pd2, pp
 TADD pn, pp
 EQUB 255
.pops4
 TCON pp, 0, 95
 TDIV pdp, pr, pdp      \ This is minus the sine
 TDIV pd1, pr, pd1
 TMUL pd1, pp, pd1
 TDIV pd2, pr, pd2
 TMUL pd2, pp, pd2
 EQUB 255
.pops5
 TCON pn, 0, 1
 TMUL pdp, pdp, pp
 TSUB pn, pp
 EQUB 255
.pops9
 TCON pn, 168, 0        \ v = 95 for the first row
 TMUL pq, pn, pd1
 TMUL pp, pn, pd2
 TCON pn, 0, 95
 TMUL pd1, pn, pr
 TCON pvx, 128, 64
 TSUB pvx, pr
 TMUL pp, pn, pr
 TCON pvy, 128, 128
 TSUB pvy, pr
 TCON pvz, 128, 0
 TCON pdp, 128, 0
 EQUB 255
.pops10
 TMUL plx, pvx, pp
 TMUL ply, pvy, pq
 TADD pp, pq
 TMUL plz, pvz, pq
 TADD pp, pq
 TADD pp, pp
 TADD pp, pp
 TADD pp, pp
 EQUB 255
.pops11
 TDIV pn, pr, pq
 TADD pr, pq
 EQUB 255

.dl_pl1 EQUB $0B, $80, $84, $81, 0, 0   \ $841F000 to PLUTB
        EQUB 0
        EQUW 512, $F000
        EQUB 1
        EQUW PLUTB
        EQUB 0
        EQUB 0
        EQUW 0
.dl_pl3 EQUB $0B, $80, 0, $81, $84, 0
        EQUB 0
        EQUW 256, PWS
        EQUB 0
        EQUW $F100
        EQUB 1
        EQUB 0
        EQUW 0
.dl_pr0 EQUB $0B, $80, 0, $81, 0, 0
        EQUB 3
        EQUW 192, $D1
        EQUB 0
        EQUW PROWB
        EQUB 0
        EQUB 0
        EQUW 0
.dl_pr1 EQUB $0B, $80, 0, $81, $84, 0
        EQUB 4
        EQUW 192, PROWB
        EQUB 0
.pr1d   EQUW 0
.pr1b   EQUB 0
        EQUB 0
        EQUW 0
        EQUB $0B, $80, 0, $81, $84, $85, 192, 0
        EQUB 0
        EQUW 192, PROWB
        EQUB 0
.pr2d   EQUW 0
.pr2b   EQUB 0
        EQUB 0
        EQUW 0
