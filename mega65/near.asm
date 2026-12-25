\ ******************************************************************************
\
\       Name: NEARCHK
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: See if this is a space station that we are very close to
\
\ ------------------------------------------------------------------------------
\
\ The usual way of drawing ships only works when all of the ship is in front of us. It
\ doesn't draw anything if the middle of the ship is behind us or a long way off to one
\ side, which is fine for something small, but stations are so big that they can still
\ fill the screen. So when we're near a station it gets drawn differently:
\
\   * NEARV works out where the corners are in space, including those behind us
\
\   * EDGEV cuts off the parts of the edges that are behind us
\
\   * NEARTEX does the textures in small pieces, each with the right perspective for
\     where it is
\
\ LL9 calls this. It doesn't return to LL9 if the station is near.
\
\ ******************************************************************************

.NEARCHK

 LDA #0
 STA NEARF
 LDA TYPE
 CMP #2
 BNE nck9
 BIT DBF
 BPL nck9
 LDA INWK+2
 ORA INWK+5
 ORA INWK+8
 AND #%01111111
 BNE nck9
 LDA INWK+1
 ORA INWK+4
 ORA INWK+7
 AND #%11111100
 BNE nck9
 LDA INWK+8             \ The usual way works if it's 640 or more away
 BMI nck2
 LDA INWK+6
 CMP #LO(640)
 LDA INWK+7
 SBC #HI(640)
 BCS nck9
.nck2
 LDA INWK+31
 AND #%00100000
 BNE nck9
 PLA
 PLA
 LDA NODRAW             \ If we're just making a note of where things are, then say that we
 BEQ nck3               \ don't know where its corners are, so MORPH won't draw it
 LDA INWK+8             \ TCALC still needs to know that it's there, as otherwise the game
 BPL nck4               \ speeds up. Count it as one ship with 1024 pixels of lines, which is
 LDA INWK+7             \ about what it is when it's just too far away to get here. Leave it
 BNE nck5               \ out if it's well behind us
.nck4
 INC NFAR
 LDA PXL+1
 CLC
 ADC #4
 STA PXL+1
.nck5
 JMP EE51
.nck3
 LDA #0
 STA XX4
 LDY #%11000000
 LDA INWK+1             \ If it's fairly straight ahead and 352 or more away then there's
 ORA INWK+4             \ no need for NEARTEX, as TEXFACE is quicker and near enough
 BNE nck1
 LDA INWK+8
 BMI nck1
 LDA INWK+6
 CMP #LO(352)
 LDA INWK+7
 SBC #HI(352)
 BCC nck1
 LDY #%10000000
.nck1
 STY NEARF
 STY NEARP
 JMP LL17

.nck9

 RTS

.NEARF  EQUB 0          \ Bit 7 is set if we're drawing a station that's near, and bit 6 if
                        \ it needs NEARTEX
.NEARP  EQUB 0          \ Set if there was one in the last frame, for PLANETTEX
.CUTN   EQUB 0          \ How many corners EDGEV has made for this face

\ ******************************************************************************
\
\       Name: EDGEV
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: Get the two ends of an edge, without the part that's behind us
\
\ ------------------------------------------------------------------------------
\
\ Arguments:
\
\   Y                   The number of the edge, or 255 for the gap that's left where we
\                       have cut the end off a face
\
\ Returns:
\
\   X, Y                Offsets of the two ends in XX3
\
\   C flag              Set if there's nothing to draw
\
\ ******************************************************************************

.EDGEV

 BIT NEARF
 BMI edv6
 CPY #255               \ Sets the C flag if there's no edge
 BCS edv7
 LDX BEA,Y
 LDA BEB,Y
 TAY
.edv7
 RTS
.edv6
 JMP NEDGE

\ ******************************************************************************
\
\       Name: nedgec
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: WALKC uses this to save time with edges that are off the screen
\
\ ------------------------------------------------------------------------------
\
\ If the edge from X to Y is above or below the screen for all of its length then all
\ there is to do is to note that the face goes off the top or bottom there, which is just
\ a matter of filling in part of TTOP or TBOT. The C flag is set if we have done that.
\
\ nedgs gets bit 0 set if there's an edge that isn't above the screen, and bit 1 if
\ there's one that isn't below it. We can't see the face unless there are both.
\
\ ******************************************************************************

.nedgec

 LDA #%11
 STA T
 LDA XX3+3,X            \ Are both ends above the screen?
 AND XX3+3,Y
 BPL ndc1
 DEC T
 LDA #0
 STA nedgv
 LDA #HI(TTOP)
 BNE ndc3
.ndc1
 LDA XX3+2,X            \ Or are they both below it?
 CMP #144
 LDA XX3+3,X
 SBC #0
 BVS P%+4
 EOR #$80
 BPL ndc4
 LDA XX3+2,Y
 CMP #144
 LDA XX3+3,Y
 SBC #0
 BVS P%+4
 EOR #$80
 BPL ndc4
 LSR T
 LDA #144
 STA nedgv
 LDA #HI(TBOT)
.ndc3
 STA nedgd+1
 LDA wcs
 STA nedgd
 LDA wce+1              \ The number of columns, where 0 is 256
 SEC
 SBC wcs
 STA nedgn
 LDA #0
 STA nedgn+1
 LDA nedgn
 BNE P%+5
 INC nedgn+1
 LDA nedgs
 ORA T
 STA nedgs
 LDX #LO(dl_ned)
 LDY #HI(dl_ned)
 JSR DMALIST
 SEC
 RTS
.ndc4
 LDA #%11
 STA nedgs
 CLC
 RTS

.nedgs  EQUB 0
.dl_ned EQUB $0B, $80, 0, $81, 0, 0
        EQUB 3
.nedgn  EQUW 0
.nedgv  EQUW 0
        EQUB 0
.nedgd  EQUW TTOP
        EQUB 0, 0
        EQUW 0

\ This is part of NEARTEX

.ntcol

 LDA TTOP,Y             \ nto to A - 1 = the part of column Y that the face is in, and
 CMP tyt                \ the C flag is set if there isn't any
 BCS P%+5
 LDA tyt
 STA nto
 LDA TBOT,Y
 CMP tyb
 BCC P%+5
 LDA tyb
 CLC
 STA nri
 LDA nto
 CMP nri
 LDA nri
.nti10
 RTS

\ And this is part of TEXFACE

.ttiny

 LDY #tP                \ Set the C flag if the size of TV+X is less than 1/8
 JSR tabs
 LDA TV+tP+3
 ORA TV+tP+2
 BNE tti1
 LDA #$1F
 CMP TV+tP+1
 RTS
.tti1
 CLC
 RTS

.tround

 JSR tabs               \ TV+Y = the size of TV+X, rounded to eight binary places. Y has to
 PHP                    \ be tP. The C flag is set if TV+X was negative
 ASL TV+tP
 BCC tst1
 INC TV+tP+1
 BNE tst1
 INC TV+tP+2
.tst1
 PLP
 RTS

\ ******************************************************************************
\
\       Name: GLIDE
\       Type: Subroutine
\   Category: Main loop
\    Summary: Stop the pace of the game from changing suddenly
\
\ ------------------------------------------------------------------------------
\
\ The game goes at the pace of the original, which took longer over each step when there
\ was more to draw. You could see that in the original, but it's odd when everything is
\ this smooth: a station's spin could nearly double when some of its lines went off the
\ screen. So only go an eighth of the way to the new pace in each step.
\
\ ******************************************************************************

.GLIDE

 SEC                    \ (A T) = (TT - GPACE) / 8
 LDA TT
 SBC GPACE
 STA T
 LDA TT+1
 SBC GPACE+1
 LDX #3
.gli1
 CMP #%10000000
 ROR A
 ROR T
 DEX
 BNE gli1
 TAX                    \ GPACE = GPACE + (A T), and that's the time for this step
 LDA T
 CLC
 ADC GPACE
 STA GPACE
 STA TT
 TXA
 ADC GPACE+1
 STA GPACE+1
 STA TT+1
 RTS

.GPACE   EQUW 500

\ ******************************************************************************
\
\       Name: DRAWPLANET
\       Type: Subroutine
\   Category: Drawing planets
\    Summary: Fetch PLANETTEX and call it
\
\ ******************************************************************************

 PROWS = 5              \ How many rows to paint for each frame

 PLUTB = $4E00          \ From $841F000: the colours
 PWS = $4F00            \ Tables for each distance that the globe sticks out: how much it
 PWC = PWS + $80        \ changes the row of the surface, and how far behind the edge it is
 PCIR = $5000           \ The circle table, or a row of the picture while we're painting
 PROWB = PCIR

 pcsin = PWS + 98       \ The sine and cosine of the latitude that we can see best
 pccos = pcsin + 4
 pclon = pccos + 4      \ And the longitude (two bytes)
 pval = pclon + 2       \ Non-zero if there is a picture that we can use
 pfront = pval + 1      \ Which one, 0 or 2
 pflat = pfront + 1     \ The latitude and longitude that it's for, more or less
 pflon = pflat + 1
 prow = pflon + 1       \ The next row to paint, or zero to start a new picture
 pspin = prow + 1       \ How far the planet has turned
 pvc = PWC + 98         \ For this row: 64 - v * cos * 2/3, and 128 - v * sin
 pvb = pvc + 4
 pci = pvb + 4          \ and how much to add to them for the next one
 psi = pci + 4
 plon = psi + 4         \ The longitude to use for this picture
 pnlat = plon + 2       \ pflat and pflon for this picture
 pnlon = pnlat + 1
 pdst = pnlon + 1       \ Where the row goes

 zw = $6B               \ Attic addresses: how far it sticks out, the light, the angle
 zs = $6F               \ and the surface
 za = $73
 zt = $85

 plx = 0                \ Offsets in TV, for the first part
 ply = 4
 plz = 8
 pvx = 12
 pvy = 16
 pvz = 20
 pdp = 24
 pd1 = 28
 pd2 = 32
 psx = 36
 psy = 40
 pp = 44
 pq = 48
 pn = 52
 pr = 56

 aA = 0                 \ And for the second
 aB = 4
 aD = 8
 aE = 12
 aSU = 16
 aR = 20
 aSV = 24
 aQ = 28
 aT = 32
 aP = 56                \ This has to be the same as tP, for tround
 aO = 48
 aW = 52
 aH = 44
 aK = 60
 aM = 64
 aX = 68
 aU = 72
 aV = 76
 aWI = 80
 aI = 84

.DRAWPLANET

 JSR SHGET
 LDA #$F3
 JSR drp1
 JSR PLANETTEX
 LDA #$E0
 JSR drp1
 JSR PLANETDRAW
 LDY #$84
 JMP OVGET
.drp1
 STA dl_plp
 LDX #LO(dl_plo)
 LDY #HI(dl_plo)
 JMP DMALIST

.dl_plo EQUB $0B, $80, $84, $81, 0, 0
        EQUB 0
        EQUW $700
        EQUB 0
.dl_plp EQUB $F3
        EQUB 1
        EQUW SMOOTHA
        EQUB 0
        EQUB 0
        EQUW 0

\ These are for both parts

.pint

 STA TV+2,X             \ TV+X = (Y A)
 TYA
 STA TV+3,X
 LDA #0
 STA TV,X
 STA TV+1,X
 RTS

.prun

 STX zw                 \ Do the sums at (Y X)
 STY zw+1
 LDY #0
.prn8
 LDA (zw),Y             \ The bottom two bits of the first byte say
 INY                    \ which: 0 = *, 1 = /, 2 = -, 3 = +, or if bit 7 is set then it's
 CMP #255               \ a number
 BEQ prn6
 STA prk
 AND #%00000011
 STA prj
 LDA prk
 AND #%01111100
 TAX
 LDA prk
 BPL prn1
 LDA #0
 STA TV,X
 STA TV+3,X
 LDA (zw),Y
 STA TV+1,X
 INY
 LDA (zw),Y
 STA TV+2,X
 INY
 BNE prn8
.prn1
 LDA (zw),Y
 INY
 STA pto
 LDA prj
 CMP #2
 BCS prn2
 LDA (zw),Y
 INY
 STA tdst
.prn2
 STY pri
 LDY pto
 LDA prj
 BEQ prn3
 LSR A
 BEQ prn4
 BCS prn5
 JSR tsub
 JMP prn7
.prn5
 JSR tadd
 JMP prn7
.prn3
 LDA tdst
 JSR tmuls
 JMP prn7
.prn4
 LDA tdst
 JSR tdiv
.prn7
 LDY pri
 JMP prn8
.prn6
 RTS

.ptop   EQUB 0
.pta    EQUB 0
.ptb    EQUB 0
.pto    EQUB 0
.pri    EQUB 0
.prj    EQUB 0
.prk    EQUB 0
.zu     EQUB 0
.zan    EQUB 0
.zaf    EQUB 0

