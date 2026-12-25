\ ******************************************************************************
\
\       MEGA65 version: drawing and timing
\
\ This lives at $E000, where the C64 version's second screen buffer was. BeebAsm
\ doesn't know the 45GS02's extra instructions, so they are macros.
\
\ ******************************************************************************

MACRO FARSTA zp                 \ STA [zp],Z with a 32-bit address
 EQUB $EA, $92, zp
ENDMACRO
MACRO FARLDA zp                 \ LDA [zp],Z
 EQUB $EA, $B2, zp
ENDMACRO
MACRO ZLOAD n
 EQUB $A3, n
ENDMACRO
MACRO ZINC
 EQUB $1B
ENDMACRO

\ ------------------------------------------------------------------------------
\ Smooth motion. The C64 version fits one or two extra frames into each step of the
\ game. Here there is time to draw one for every refresh of the screen, so each step
\ is worked out without drawing anything, and then we show the ships moving from
\ where they were to where they are now, for as long as the original would have taken

.SMOOTH

 JSR DASHBOARD
 LDX #%10010000         \ Drawing uses zero page, so save it
 JSR ZPDMA
 LDA #0
 STA NODRAW
 JSR SHSORT
 LDA PACE
 BNE smo1
 INC PACE               \ If this is the first frame since the screen was cleared
 JSR REUIN              \ then start the clock: CIA 2's timer A counts cycles, and
 LDA #$FF               \ timer B counts how often that wraps around
 STA CIA2+4
 STA CIA2+5
 STA CIA2+6
 STA CIA2+7
 LDA #%00010001
 STA CIA2+14
 LDA #%01010001
 STA CIA2+15
 JSR REUOUT
 JMP smo4

.smo1

 JSR TCALC              \ TT = time for this step
 LDA DUE
 STA START
 CLC
 ADC TT
 STA DUE
 LDA DUE+1
 STA START+1
 ADC TT+1
 STA DUE+1
 LDA #0
 STA DRAWN

.smo2

 LDA SWPT               \ ELAPS = how far we are through it. This uses the time of the
 SEC                    \ last screen refresh, not the time now, so that the frames are
 SBC START              \ evenly spaced even if we start on some of them later than others
 STA ELAPS
 LDA SWPT+1
 SBC START+1
 STA ELAPS+1
 BPL smo5
 LDA #0
 STA ELAPS
 STA ELAPS+1
.smo5
 LDA ELAPS
 CMP TT
 LDA ELAPS+1
 SBC TT+1
 BCS smo3
 INC DRAWN
 JSR FRACTION
 JSR ONEFRAME
 JMP smo2

.smo3

 LDA DRAWN              \ Always draw at least one frame, even if we are late
 BNE smo9

.smo4

 LDA #255
 JSR ONEFRAME
 LDA SWPT
 STA DUE
 LDA SWPT+1
 STA DUE+1

.smo9

 LDX #77                \ Remember where the stardust is
.smo10
 LDA SX,X
 STA PSX,X
 DEX
 BPL smo10
 LDX #SCLR2-SCLR1-1     \ Reset the counters
 LDA #0
.smo11
 STA SCLR1,X
 DEX
 BPL smo11
 LDA #$A0
 STA RECPG
 STA HEAPOK
 STA NODRAW             \ Don't draw anything while working out the next step
 LDA PARP
 EOR #$10
 STA PARP
 LDA #$C0
 STA DBF
 RTS

.ONEFRAME

 JSR MIDDLE
 LDX #%10010001         \ Restore zero page
 JSR ZPDMA
 JMP SHOWVIEW

.FRACTION

 JSR REUIN              \ A = 256 * ELAPS / TT, using the hardware divider
 LDA #0
 STA $D772
 STA $D773
 STA $D776
 STA $D777
 LDA TT
 STA $D774
 LDA TT+1
 STA $D775
 LDA ELAPS
 STA $D770
 LDA ELAPS+1
 STA $D771
.fra1
 BIT $D70F
 BMI fra1
 LDA $D76B
 PHA
 JSR REUOUT
 PLA
 RTS

.GENTAB

 STA T                  \ Make a table at ATL for multiplying by A
 LDA #$FF
 STA ATNOW
 LDX #0
 STX P
 STX P+1
.gen1
 LDA P
 STA ATL,X
 CLC
 ADC T
 STA P
 LDA P+1
 STA ATH,X
 ADC #0
 STA P+1
 INX
 BNE gen1
 RTS

.TT     EQUW 0          \ Time for this step
.START  EQUW 0          \ When it started
.ELAPS  EQUW 0          \ How long ago that was
.DRAWN  EQUB 0
.SHN    EQUB 0
.SHI    EQUB 0
.CX     EQUB 0
.CY     EQUB 0
.LV     EQUB 0
.RCOL   SKIP 16         \ The colours of the ships
.HBANK  EQUB 5          \ The bank of the buffer we are drawing in
.FRLAST EQUB 0
.OLDPAL EQUB 0          \ The normal value of $D070, set by the loader
.DASHALL EQUB 1         \ Non-zero to convert the whole dashboard

\ ------------------------------------------------------------------------------
\ Screen modes

.M65ON

 LDA #0                 \ Show the full-colour space view
 STA TXTON
 LDY #$B0
 JSR M65REG
 JSR CLEARBG
 LDX #LO(dl_art)        \ Show the dashboard with everything switched off
 LDY #HI(dl_art)
 JSR DMALIST
 LDA #4                 \ Clear the view that we are showing, and draw in the other one
 STA HBANK
 JSR CLEARVIEW
 LDA #5
 STA HBANK
 LDA #1
 STA DASHALL
 RTS

.M65REG

 JSR REUIN
 LDA #65                \ 40 MHz
 STA $00
 LDA $D05D              \ Stop writes to the old VIC registers from affecting the new
 AND #%01111111         \ ones
 STA $D05D
 LDA #$1B
 STA VIC+$11
 LDA #$C8
 STA VIC+$16
 LDA #80                \ Full width, 320 pixels
 STA $D05C
 LDA $D05D
 AND #%11000000
 STA $D05D
 LDA $D054              \ Full-colour characters with 16-bit numbers
 ORA #%00000101
 STA $D054
 LDA #80
 STA $D058
 LDA #0
 STA $D059
 STA $D020              \ We've made it, so the border can be black from now on
 STA $D060
 STA $D063
 STA $D064
 STA $D06E
 LDA #40
 STA $D05E
 LDA #$01
 STA $D062
 LDA #$08               \ Colour RAM for this mode is 2K further on
 STA $D065
 LDA #$F8               \ Sprite pointers at $67F8
 STA $D06C
 LDA #$67
 STA $D06D
 LDA OLDPAL             \ Use palette 1 for the characters
 AND #%11001111
 ORA #%00010000
 STA $D070
  STY $D061              \ Y = high byte of the address of the screen map
 JMP REUOUT

\ ------------------------------------------------------------------------------
\ Text screens. The game draws these on the C64's screen, and the interrupt handler looks
\ for anything that has changed and copies it to the full-colour one

.M65TXT

 LDA #0                 \ Clear both screens
 STA TXTON
 STA trow
 STA tship
 STA tpend
 LDX #$F1               \ Dark blue, or black if the game is over
 LDA QQ11
 CMP #6
 BNE P%+4
 LDX #0
 STX txbg+1
 STX dl_t1
 STX dl_t2
 LDY #$D0
 JSR M65REG
 LDX #LO(dl_txt)
 LDY #HI(dl_txt)
 JSR DMALIST
 LDA QQ11               \ Charts are drawn in cyan
 AND #%11000000
 BEQ P%+4
 LDA #$7C
 BNE P%+4
 LDA #$8E
 STA tbody
 LDA #$80
 STA TXTON
 LDA #64                \ 1 MHz, to keep everything at the right speed
 STA $00
 RTS

 TSR = 241              \ These share BG to FP, which only the space view uses
 TSH = 245
 TDS = 249

.TXTON  EQUB 0
.trow   EQUB 0
.tbody  EQUB 0

.TXTCONV

 LDA #65                \ Called once a frame by the interrupt handler
 STA $00
 EQUB $6B               \ TZA
 PHA
 LDX #11                \ Make some room in zero page: TSH points to what we have already
.txc1                   \ copied, TSR to the C64's screen, and TDS to the new one
 LDA TSR,X
 STA tsave,X
 DEX
 BPL txc1
 LDA #0
 STA TSR+2
 STA TSR+3
 STA TSH+3
 STA TDS+3
 STA tdone
 LDA #5
 STA TSH+2
 LDA #4
 STA TDS+2
 LDA trows
 STA tleft

.txc2

 LDA trow               \ TSR = TSH = $4020 + row * 320
 STA TSR+1
 LDA #0
 LSR TSR+1
 ROR A
 LSR TSR+1
 ROR A
 ADC #$20
 STA TSR
 STA TSH
 LDA TSR+1
 ADC trow
 ADC #$40
 STA TSR+1
 ORA #$20
 STA TSH+1
 LDX tbody              \ Titles are gold, with a line under them
 LDA trow
 CMP #3
 BCS txc14
 BIT tship              \ (unless there's a ship up there)
 BMI txc14
 LDX #$3D
.txc14
 STX tfg
 CMP #18
 BCS txc3
 STA TDS+1              \ TDS = row * 64
 LDA #0
 LSR TDS+1
 ROR A
 LSR TDS+1
 ROR A
 STA TDS
 LDA #LO(1152)
 LDX #HI(1152)
 BNE txc4
.txc3
 SBC #18                \ TDS = $9100 + (row - 18) * 2560
 STA TDS+1
 ASL A
 ASL A
 ADC TDS+1
 ASL A
 ADC #$91
 STA TDS+1
 LDA #0
 STA TDS
 LDA #64
 LDX #0
.txc4
 STA tstep+1
 STX tstep2+1
 LDA #32
 STA tcol

.txc5

 LDY #0                 \ Has this character changed? (CMPQ would be the obvious way to
 ZLOAD 0                \ do this, but it isn't reliable in Xemu)
.txc15
 LDA (TSR),Y
 EQUB $EA, $D2, TSH     \ CMP [TSH],Z
 BNE txc7
 ZINC
 INY
 CPY #8
 BNE txc15

.txc6

 LDA TSR                \ Go on to the next character
 CLC
 ADC #8
 STA TSR
 STA TSH
 BCC P%+6
 INC TSR+1
 INC TSH+1
 LDA TDS
 CLC
.tstep
 ADC #0
 STA TDS
 LDA TDS+1
.tstep2
 ADC #0
 STA TDS+1
 DEC tcol
 BNE txc5
 LDX trow
 INX
 CPX #24
 BNE P%+4
 LDX #0
 STX trow
 DEC tleft
 BEQ txc9
 LDA tdone              \ Leave the rest until next time if we have done enough
 CMP tmax
 BCS P%+5
 JMP txc2
.txc9
 LDX #11
.txc10
 LDA tsave,X
 STA TSR,X
 DEX
 BPL txc10
 PLA
 EQUB $4B               \ TAZ
 LDA #64
 STA $00
 RTS

.txc7

 INC tdone              \ This character has changed
 LDY #0
.txc11
 TYA
 EQUB $4B               \ TAZ
 FARLDA TSR
 STA tbits
 FARSTA TSH
 LDA tfg
 SEC
 SBC tshade,Y
 STA txfg+1
 TYA
 ASL A
 ASL A
 ASL A
 EQUB $4B               \ TAZ
 LDX #8
.txc12
 ASL tbits
.txbg
 LDA #0
 BCC txc13
.txfg
 LDA #0
.txc13
 FARSTA TDS
 ZINC
 DEX
 BNE txc12
 INY
 CPY #8
 BNE txc11
 JMP txc6

.tshade EQUB 0, 0, 0, 1, 1, 2, 2, 3
.tsave  SKIP 12
.tdone  EQUB 0
.tleft  EQUB 0
.tcol   EQUB 0
.tfg    EQUB 0
.tbits  EQUB 0

.dl_txt EQUB $0A, $80, 0, $81, 0, 0
        EQUB 7
        EQUW 36864
.dl_t1  EQUW 0
        EQUB 0
        EQUW 0
        EQUB 4
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 7
        EQUW $3C00
.dl_t2  EQUW 0
        EQUB 0
        EQUW $9000
        EQUB 4
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0     \ The console along the bottom
        EQUB 4
        EQUW $0A00, $D600
        EQUB 5
        EQUW $CC00
        EQUB 4
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 7
        EQUW $2000, 0
        EQUB 0
        EQUW $4000
        EQUB 0
        EQUW 0
        EQUB $0A, $80, 0, $81, 0, 0
        EQUB 3
        EQUW $2000, 0
        EQUB 0
        EQUW $6000
        EQUB 5
        EQUW 0

.HFSM65

 LDY #$F0               \ The code for drawing tunnels is kept in attic RAM, as there
 JSR OVGET              \ isn't room for everything at once
 JSR TUNNEL
 LDY #$84
 JMP OVGET

.ESCDRAW

 LDA #0                 \ Draw a frame of the escape pod sequence
 STA NODRAW
 JSR LL9
 JMP TSHOW

.TIDYF

 LDA INWK+22            \ Tidy a ship's orientation vectors. When this is first done to a
 PHA                    \ new ship, it turns sidev around to point the other way. That
 LDA INWK+24            \ can't be seen in the original, as ships are symmetrical, but it
 PHA                    \ would make a mess of the frames in between, so if it happens
 LDA INWK+26            \ then tell RECSHIP not to use MORPH
 PHA
 JSR TIDY
 LDY #0
 LDX #4
.tdf1
 PLA
 EOR INWK+22,X
 BPL tdf2
 LDA INWK+22,X
 AND #%01111111
 CMP #$18
 BCC tdf2
 INY
.tdf2
 DEX
 DEX
 BPL tdf1
 LDX XSAV
 CPX #10
 BCS tdf3
 TYA
 BEQ tdf3
 LDA #0
 STA LASTN,X
.tdf3
 RTS

.DIVHW

 JSR REUIN              \ The same as DVID3B, but exact. The original only works to seven
 LDA P                  \ bits or so, which makes the planet shake as it moves
 ORA #1
 STA $D770
 LDA P+1
 STA $D771
 LDA P+2
 AND #%01111111
 STA $D772
 LDA #0
 STA $D773
 STA $D777
 LDA P+2
 EOR S
 AND #%10000000
 STA T
 LDA Q
 STA $D774
 LDA R
 STA $D775
 LDA S
 AND #%01111111
 STA $D776
.qdhw1
 BIT $D70F
 BMI qdhw1
 LDA $D76A              \ Round to the nearest
 ASL A
 LDA $D76B
 ADC #0
 STA K
 LDA $D76C
 ADC #0
 STA K+1
 LDA $D76D
 ADC #0
 STA K+2
 LDA $D76E
 ADC #0
 ORA T
 STA K+3
 JMP REUOUT

\ ------------------------------------------------------------------------------
\ Hiding the stars behind things. STARPOS works out where they all are, and then as each
\ object is drawn we find out which ones it covers

.STARPOS

 LDY NOSTM
.qstp1
 LDA #0
 STA SPAR,Y
 STA SHID,Y
 LDA #$FF               \ $FF means that this one isn't on the screen
 STA SSY,Y
 STY CNT
 LDA PSX,Y
 PHA
 LDA SX,Y
 TAY
 PLA
 JSR LERP8
 STA X1
 CPX #64                \ If it has moved a long way then it must be a new particle
 BCS qstp2
 LDY CNT
 LDA PSX+SY-SX,Y
 PHA
 LDA SY,Y
 TAY
 PLA
 JSR LERP8
 STA Y1
 CPX #64
 BCS qstp2
 LDY CNT                \ This is the same as PIXEL2
 LDA X1
 BPL qstp3
 EOR #%01111111
 CLC
 ADC #1
.qstp3
 EOR #%10000000
 STA SSX,Y
 LDA Y1
 AND #%01111111
 CMP #Y
 BCS qstp2
 LDA Y1
 BPL qstp4
 EOR #%01111111
 CLC
 ADC #1
.qstp4
 STA T
 LDA #Y+1
 SEC
 SBC T
 STA SSY,Y
.qstp2
 LDY CNT
 DEY
 BNE qstp1
 LDA #$80
 STA STARON
 RTS

.STARDRAW

 LDA SFILL              \ If we have filled anything in, put the text back on top
 BEQ sfi1
 JSR OVERLAY
 LDA #0
 STA SFILL
.sfi1

 LDY NOSTM              \ Draw the ones that can be seen
.qsta1
 LDA SHID,Y
 BNE qsta2
 LDA SSY,Y
 CMP #$FF
 BEQ qsta2
 STY CNT
 LDX SSX,Y              \ Is there something in front of it?
 TAY
 JSR FADDR
 ZLOAD 0
 FARLDA FP
 BNE qsta3
 LDY CNT
 LDA SSY,Y
 LDX SZ,Y
 STX ZZ
 LDX SSX,Y
 JSR PIXEL
.qsta3
 LDY CNT
.qsta2
 DEY
 BNE qsta1
 STY STARON
 RTS

.SHDIST

 STX SHX                \ Work out how far away ship number X is, for SHSORT. This is
 LDA #0                 \ x^2 + y^2 + z^2 for ships, and planets and suns are further away
 STA SDI0,X             \ than any ship
 STA SDI1,X
 STA SDI2,X
 STA SDI3,X
 LDA TYPE
 BMI shd4
 JSR REUIN
 LDA #0
 STA $D772
 STA $D773
 STA $D776
 STA $D777
 LDY #0
.shd1
 LDX INWK,Y
 STX $D770
 STX $D774
 LDX INWK+1,Y
 STX $D771
 STX $D775
 LDX SHX
 LDA $D779
 CLC
 ADC SDI0,X
 STA SDI0,X
 LDA $D77A
 ADC SDI1,X
 STA SDI1,X
 LDA $D77B
 ADC SDI2,X
 STA SDI2,X
 BCC P%+5
 INC SDI3,X
 LDA INWK+2,Y
 AND #%01111111
 BEQ shd2
 ORA #%01000000
 STA SDI3,X
.shd2
 INY
 INY
 INY
 CPY #9
 BNE shd1
 JMP REUOUT
.shd4
 LDA #$FF
 STA SDI3,X
 LDY #0
.shd5
 LDA INWK+2,Y
 AND #%01111111
 CLC
 ADC SDI2,X
 STA SDI2,X
 INY
 INY
 INY
 CPY #9
 BNE shd5
 RTS

.SHSORT

 LDX #0                 \ Put the ships in order, with the furthest away first
.shs1
 CPX NREC
 BCS shs9
 TXA
 STA SHX
 TAY                    \ Insert ship X into the first X entries of ORDER
.shs2
 CPY #0
 BEQ shs4
 LDX ORDER-1,Y          \ Is it further away than the one before?
 STX T
 LDA SHX
 TAX
 LDA SDI0,X
 STA SCM
 LDA SDI1,X
 STA SCM+1
 LDA SDI2,X
 STA SCM+2
 LDA SDI3,X
 STA SCM+3
 LDX T
 LDA SDI0,X
 CMP SCM
 LDA SDI1,X
 SBC SCM+1
 LDA SDI2,X
 SBC SCM+2
 LDA SDI3,X
 SBC SCM+3
 BCS shs4
 LDA T
 STA ORDER,Y
 DEY
 JMP shs2
.shs4
 LDA SHX
 STA ORDER,Y
 LDX SHX
 INX
 JMP shs1
.shs9
 RTS

\ ------------------------------------------------------------------------------
\ Making ships solid. The code for this is with the shading, in SOLIDX

.SOLID

 LDA #0                 \ Fill in a ship's faces, if we're drawing in full colour
 STA SOLON
 BIT DBF
 BPL sol9
 LDA NODRAW
 BNE sol9
 JSR SHGET
 BIT NEARF
 BPL P%+10
 LDY #$F7
 JSR OVGET
 JSR NEARV
 JMP SOLIDX

.SHADEF

 BIT DBF                \ Work out the brightness of a ship's faces
 BPL sol9
 JSR SHGET
 JMP SHADEX

.SHGET

 LDA SHSIG              \ Fetch the code, if a text screen has replaced it
 CMP #$5A
 BNE shg1
 LDA SHSIG+1
 CMP #$A5
 BEQ sol9
.shg1
 LDX #LO(dl_shc)
 LDY #HI(dl_shc)
 JSR DMALIST
 LDX #144               \ And make sure that the outline of the face is empty
.shg2
 LDA #255
 STA SLF-1,X
 LDA #0
 STA SRT-1,X
 DEX
 BNE shg2
.shg3
 LDA #255
 STA TTOP,X
 LDA #0
 STA TBOT,X
 TXA
 LSR A
 LSR A
 LSR A
 TAY
 LDA colhi,Y
 STA XHI,X
 TXA
 AND #7
 ORA collo,Y
 STA XLO,X
 INX
 BNE shg3
.sol9
 RTS

.EDGEOK

 BIT SOLON              \ Set the C flag if we shouldn't draw edge Y, because it's between
 BPL edk1               \ two faces that are filled in
 BVS edk1
 LDA BEF1,Y
 CMP BEF2,Y
 BNE edk3
 LDA TYPE               \ The extra lines on a Python are just the joins between faces
 CMP #12
 BEQ edk2
 CMP #26
 BNE edk1
.edk3
 CPY SKPL
 BCC edk2
 CPY SKPH
 BCC edk1
.edk2
 SEC
 RTS
.edk1
 CLC
 RTS

.SHLERP

 LDX #15                \ For MORPH, FSHD = FSHO + (FSHD - FSHO) * fraction
.shl1
 LDA FSHD,X
 SEC
 SBC FSHO,X
 BCC shl2
 TAY
 LDA ATH,Y
 CLC
 ADC FSHO,X
 JMP shl3
.shl2
 EOR #$FF
 ADC #1
 TAY
 LDA FSHO,X
 SEC
 SBC ATH,Y
.shl3
 STA FSHD,X
 DEX
 BPL shl1
 RTS

.SOLON  EQUB 0          \ Bit 7 is set if we've filled in this ship, and bit 6 if it's tiny
.SKPL   EQUB 0
.SKPH   EQUB 0
.FSHD   SKIP 16         \ The brightness of its faces
.FSHO   SKIP 16

.SHX    EQUB 0
.SFILL  EQUB 0
.RY0    EQUB 0
.RY1    EQUB 0
.SEND   EQUB 0
.SLP    EQUD 0
.OCL    EQUB 0
.OCR    EQUB 0
.NCL    EQUB 0
.NCR    EQUB 0
.SPNL    EQUB 0
.SPNR    EQUB 0
.SPNX    EQUB 0
.SCM    EQUD 0
.CTOP   SKIP 32
.ORDER  SKIP 16         \ The order to draw ships in
.SDI0   SKIP 16         \ How far away they are
.SDI1   SKIP 16
.SDI2   SKIP 16
.SDI3   SKIP 16

.STAREND

 BIT NEARF              \ Put things back if NEARV has been here
 BPL P%+7
 LDY #$84
 JSR OVGET
 LDA #0
 STA NEARF
 LDY NOSTM              \ We have finished drawing a ship. A star is inside it if there
.qste1                   \ are an odd number of edges on both sides of it
 LDA SPAR,Y
 CMP #3
 BNE qste2
 STA SHID,Y
.qste2
 LDA #0
 STA SPAR,Y
 DEY
 BNE qste1
 RTS

.STARCIRC

 BIT STARON             \ Hide the stars behind a planet or sun at (K3, K4), radius K
 BMI P%+3
 RTS
 LDA TYPE               \ The sun is solid, so the text needs to go back on top of it
 LSR A
 BCC P%+5
 STA SFILL
 JSR REUIN
 LDA K
 JSR ssq
 STA SVX2
 STX SVX2+1
 LDY NOSTM
.qstc1
 LDA SSY,Y
 CMP #$FF
 BEQ qstc2
 SEC
 SBC K4
 STA SVX1
 LDA #0
 SBC K4+1
 JSR sabs
 BCS qstc2
 JSR ssq
 STA SVX1
 STX SVX1+1
 LDA SSX,Y
 SEC
 SBC K3
 STA SVY1
 LDA #0
 SBC K3+1
 LDX SVY1
 JSR qsab2
 BCS qstc2
 JSR ssq
 CLC
 ADC SVX1
 STA SVX1
 TXA
 ADC SVX1+1
 BCS qstc2
 STA SVX1+1
 LDA SVX1
 CMP SVX2
 LDA SVX1+1
 SBC SVX2+1
 BCS qstc2
 LDA #3
 STA SHID,Y
.qstc2
 DEY
 BNE qstc1
 JMP REUOUT

.sabs

 LDX SVX1
.qsab2
 CMP #0                 \ A = |A X|, with C set if it is K or more
 BEQ qsab3
 CMP #$FF
 BNE qsab4
 TXA
 EOR #$FF
 CLC
 ADC #1
 BEQ qsab4
 CMP K
 RTS
.qsab3
 TXA
 CMP K
 RTS
.qsab4
 SEC
 RTS

.ssq

 STA $D770              \ (X A) = A * A
 STA $D774
 LDA #0
 STA $D771
 STA $D772
 STA $D773
 STA $D775
 STA $D776
 STA $D777
 LDX $D779
 LDA $D778
 RTS

.STAREDGE

 LDX BEF1,Y             \ Edge Y of a ship is about to be drawn. If it is on the ship's
 LDA XX2,X              \ outline, i.e. we can see the face on just one side of it, then
 BEQ qsed1               \ see which stars are level with it, and which side they are on
 LDX BEF2,Y
 LDA XX2,X
 BEQ qsed1
 LDA TYPE               \ An alloy plate is flat, so all its edges are on the outline
 CMP #4
 BEQ qsed1
 RTS
.qsed1
 STY SEDY
 JMP qstg

.EDGESET

 JSR EDGEV              \ Get ready to go down edge Y. The C flag is set if it isn't on
 BCC P%+3               \ any of the lines of the screen
 RTS
 LDA XX3+2,X            \ Put the end with the lowest y-coordinate first
 CMP XX3+2,Y
 LDA XX3+3,X
 SBC XX3+3,Y
 BVC P%+4
 EOR #$80
 BMI qsed2
 STX T
 TYA
 TAX
 LDY T
.qsed2
 LDA XX3+3,Y            \ SY1 to SY2 - 1 = lines that this covers
 BPL P%+5
 JMP edg9
 BEQ qsed3
 LDA #$FE
 BNE qsed4
.qsed3
 LDA XX3+2,Y
.qsed4
 STA SY2
 LDA XX3+3,X
 BMI qsed5
 BEQ qsed6
 JMP edg9
.qsed5
 LDA #0
 BEQ qsed7
.qsed6
 LDA XX3+2,X
.qsed7
 STA SY1
 CMP SY2
 BCC P%+5
 JMP edg9
 LDA XX3,X
 STA SVX1
 LDA XX3+1,X
 STA SVX1+1
 LDA XX3+2,X
 STA SVY1
 LDA XX3+3,X
 STA SVY1+1
 LDA XX3,Y              \ (SVX2, SVY2) = vector from one end to the other
 SEC
 SBC SVX1
 STA SVX2
 LDA XX3+1,Y
 SBC SVX1+1
 STA SVX2+1
 LDA XX3+2,Y
 SEC
 SBC SVY1
 STA SVY2
 LDA XX3+3,Y
 SBC SVY1+1
 STA SVY2+1
 CLC
 RTS
.edg9
 SEC
 RTS

.qstg

 JSR EDGESET
 BCC P%+5
 JMP qsed9
 JSR REUIN
 LDY NOSTM
.qsed8
 LDA SSY,Y
 CMP SY1
 BCC qsed10
 CMP SY2
 BCS qsed10
 SEC                    \ First the length across * how far down it the star is
 SBC SVY1
 STA $D770
 LDA #0
 SBC SVY1+1
 JSR sexa
 LDA SVX2
 STA $D774
 LDA SVX2+1
 JSR sexb
 LDX #3
.qsed11
 LDA $D778,X
 STA SPRD,X
 DEX
 BPL qsed11
 LDA SSX,Y              \ Then the distance of the star across from the end * height
 SEC
 SBC SVX1
 STA $D770
 LDA #0
 SBC SVX1+1
 JSR sexa
 LDA SVY2
 STA $D774
 LDA SVY2+1
 JSR sexb
 LDA SPRD
 CMP $D778
 LDA SPRD+1
 SBC $D779
 LDA SPRD+2
 SBC $D77A
 LDA SPRD+3
 SBC $D77B
 ASL A
 LDA #1                 \ Flip bit 0 or 1 of SPAR for an edge to the right or left
 ADC #0
 EOR SPAR,Y
 STA SPAR,Y
.qsed10
 DEY
 BNE qsed8
 JSR REUOUT
.qsed9
 LDY SEDY
 RTS

.sexa

 STA $D771              \ Store the top of a signed number
 ASL A
 LDA #0
 BCC P%+4
 LDA #$FF
 STA $D772
 STA $D773
 RTS

.sexb

 STA $D775
 ASL A
 LDA #0
 BCC P%+4
 LDA #$FF
 STA $D776
 STA $D777
 RTS

.STARON EQUB 0          \ Bit 7 is set while drawing a frame that has stars
.SEDY   EQUB 0
.SY1    EQUB 0
.SY2    EQUB 0
.SVX1    EQUW 0
.SVY1    EQUW 0
.SVX2    EQUW 0
.SVY2    EQUW 0
.SPRD   EQUD 0
.SSX    SKIP 26         \ Where the stars are on the screen
.SSY    SKIP 26
.SPAR   SKIP 26
.SHID   SKIP 26         \ Non-zero for the ones that are hidden

.CLEARBG

 LDA #0                 \ Clear the background layer
 LDX #LO(dl_clr)
 LDY #HI(dl_clr)
 JSR DMALIST
 LDX #17                \ There's no text on it now
.clb2
 LDA #255
 STA OVL,X
 LDA #0
 STA OVR,X
 DEX
 BPL clb2
 STA OVL                \ But there will be a line on the top row
 LDA #31
 STA OVR
 LDX #LO(dl_top)        \ And draw a line along the top
 LDY #HI(dl_top)
 LDA #32
 STA SC
 LDA #LO($2000)
 STA dl_topd
 LDA #HI($2000)
 STA dl_topd+1
.clb1
 LDX #LO(dl_top)
 LDY #HI(dl_top)
 JSR DMALIST
 LDA dl_topd
 CLC
 ADC #LO(1152)
 STA dl_topd
 LDA dl_topd+1
 ADC #HI(1152)
 STA dl_topd+1
 DEC SC
 BNE clb1
 RTS

.DMALIST

 PHP                    \ Run the DMA list at (Y X)
 SEI
 JSR REUIN
 LDA #0
 STA $D702
 STA $D704
 STY $D701
 STX $D705
 JSR REUOUT
 PLP
 RTS

.dl_clr EQUB $0A, $80, 0, $81, 0, 0
        EQUB 3
        EQUW 36864, 0
        EQUB 0
        EQUW $2000
        EQUB 1
        EQUW 0
.dl_top EQUB $0A, $80, 0, $81, 0, 0
        EQUB 3
        EQUW 8, $3A
        EQUB 0
.dl_topd EQUW $2000
        EQUB 1
        EQUW 0
.dl_art EQUB $0A, $80, 0, $81, 0, 0
        EQUB 0
        EQUW $4600, $9000
        EQUB 5
        EQUW $9000
        EQUB 4
        EQUW 0
.dl_ov  EQUB $0B, $80, 0, $81, 0, $86, 0, $07, 0
        EQUB 0
        EQUW 64
.dl_ovs EQUW 0
        EQUB 1
.dl_ovd EQUW 0
.dl_ovb EQUB 5
        EQUB 0
        EQUW 0
.dl_fil EQUB $0A, $80, 0, $81, 0, 0
        EQUB 3
.dl_fic EQUW 0, 0
        EQUB 0
.dl_fid EQUW 0
.dl_fib EQUB 5
        EQUW 0

.dl_shc EQUB $0A, $80, $80, $81, 0, 0
        EQUB 0
        EQUW SHEND-$4000, 0
        EQUB 4
        EQUW $4000
        EQUB 0
        EQUW 0

.dl_bg  EQUB $0A, $80, 0, $81, 0, 0
        EQUB 3
        EQUW 36864, 0
        EQUB 0
        EQUW 0
.dl_bgb EQUB 5
        EQUW 0

.CLEARVIEW

 LDA HBANK              \ Clear the hidden buffer and copy the text into it
 STA dl_bgb
 STA dl_ovb
 STA dl_fib
 STA FP+2
 LDA #0
 STA FP+3
 LDX #LO(dl_bg)
 LDY #HI(dl_bg)
 JSR DMALIST

.OVERLAY

 JSR REUIN              \ Copy the text to the hidden buffer. OVL and OVR are the first
 LDY #0                 \ and last columns that have any on each row
 STY $D702
 STY $D704
.ovr1
 LDA OVR,Y
 CMP OVL,Y
 BCC ovr3
 STA ovr4+1
 LDX OVL,Y
.ovr2
 TYA                    \ There are 64 bytes for each character
 LSR A
 LSR A
 STA ovrh+1
 TYA
 ASL A
 ASL A
 ASL A
 ASL A
 ASL A
 ASL A
 CLC
 ADC collo,X
 STA dl_ovs
 STA dl_ovd
.ovrh
 LDA #0
 ADC colhi,X
 STA dl_ovd+1
 ADC #$20
 STA dl_ovs+1
 SEI
 LDA #HI(dl_ov)
 STA $D701
 LDA #LO(dl_ov)
 STA $D705
 CLI
 INX
.ovr4
 CPX #0
 BCC ovr2
 BEQ ovr2
.ovr3
 INY
 CPY #18
 BNE ovr1
 JMP REUOUT

.OVL    SKIP 18
.OVR    SKIP 18

.SHOWVIEW

 LDA FRCNT              \ Show the hidden buffer. First wait for a refresh that we
 CMP FRLAST             \ haven't already used
 BEQ SHOWVIEW
 JSR REUIN
.shv1
 LDA VIC+$11            \ And then for the VIC to leave the screen
 BMI shv2
 LDA VIC+$12
 CMP #48
 BCC shv2
 CMP #250
 BCC shv1
.shv2
 LDA FRCNT
 STA FRLAST
 LDA HBANK
 EOR #1
 STA HBANK
 LSR A                  \ If the hidden one is now 5 then show 4, and so on
 LDA #$B0
 BCS P%+4
 LDA #$B8
 STA $D061
 LDA #$C0               \ The next frame has yet to be started
 STA DBF
 JSR REUOUT
 JSR NOW                \ Remember when this happened
 STA SWPT
 STY SWPT+1
 RTS

.SWPT   EQUW 0

.TSHOW

 BIT DBF                \ Show a frame of the title screen, at 25 frames a second
 BPL tsh1
 LDA BRKD65
 BNE tsh2
.tsh2
 JSR SHOWVIEW
.tsh3
 LDA FRCNT
 CMP FRLAST
 BEQ tsh3
 STA FRLAST
.tsh1
 RTS

.BRKD65 EQUB 0

\ ------------------------------------------------------------------------------
\ Colours. The high nibble is the hue and the low nibble is the brightness

.SETCOL

 LDX TYPE               \ PCOL = colour for the current ship, dimmer with distance
 BMI stc2
 LDA INWK+31
 AND #%00100000
 BNE stc3
 LDA INWK+7
 LSR A
 CMP #8
 BCC P%+4
 LDA #8
 STA T
 LDA coltab,X
 SEC
 SBC T
 STA PCOL
 RTS
.stc2
 LDA #$7D               \ Planet with a crater
 CPX #128
 BNE P%+4
 LDA #$5D               \ Planet with meridians
 CPX #129
 BNE P%+4
 LDA #$3E               \ Sun
 STA PCOL
 RTS
.stc3
 LDA #$2F               \ Explosion
 STA PCOL
 RTS

.coltab

 EQUB $0F, $2F, $EF, $3F, $0F, $2F, $DF, $DF, $DF, $8F
 EQUB $8F, $7F, $5F, $4F, $6F, $DF, $8F, $1F, $AF, $2F
 EQUB $3F, $BF, $6F, $4F, $1F, $CF, $2F, $AF, $6F, $4F
 EQUB $4F, $7F, $3F, $EF

\ ------------------------------------------------------------------------------
\ Drawing

.FADDR

 TXA                    \ Point FP to the pixel at (X, Y)
 AND #7
 STA FP
 TYA
 ASL A
 ASL A
 ASL A
 ORA FP
 STA FP
 TYA
 LSR A
 LSR A
 LSR A
 LSR A
 LSR A
 STA FP+1
 TXA
 LSR A
 LSR A
 LSR A
 TAX
 LDA collo,X
 CLC
 ADC FP
 STA FP
 LDA colhi,X
 ADC FP+1
 STA FP+1
 RTS

.collo

FOR I%, 0, 31
 EQUB LO(I%*1152)
NEXT

.colhi

FOR I%, 0, 31
 EQUB HI(I%*1152)
NEXT

.M65PIX

 STY T1                 \ Draw a particle at (X, A), of a size and brightness that
 TAY                    \ depend on its distance in ZZ
 LDA NODRAW
 BNE pix9
 CPY #144
 BCS pix9
 TXA
 AND #7
 STA T
 JSR FADDR
 LDA ZZ
 LSR A
 LSR A
 LSR A
 LSR A
 LSR A
 EOR #$FF
 SEC
 ADC PCOL
 ZLOAD 0
 FARSTA FP
 LDX ZZ
 CPX #144
 BCS pix9
 LDX T
 CPX #7
 BEQ pix1
 ZLOAD 1
 FARSTA FP
.pix1
 LDX ZZ
 CPX #80
 BCS pix9
 CPY #143
 BCS pix9
 ZLOAD 8
 FARSTA FP
 LDX T
 CPX #7
 BEQ pix9
 ZLOAD 9
 FARSTA FP
.pix9
 ZLOAD 0
 LDY T1
 RTS

.M65LINE

 LDA NODRAW             \ Draw a line from (X1, Y1) to (X2, Y2). P2 and Q2 are the
 BEQ P%+5               \ width and height, and YSAV is the value of Y to return
 JMP lin9
 LDX X1
 LDY Y1
 LDA #0
 STA R2                 \ R2 = 0 to go down, or $FF to go up
 LDA X2
 CMP X1
 BCS lin1
 LDX X2                 \ Always draw from left to right
 LDY Y2
 LDA Y1
 CMP Y2
 BCS lin2
 DEC R2
 BNE lin2
.lin1
 LDA Y2
 CMP Y1
 BCS lin2
 DEC R2
.lin2
 TXA
 AND #7
 EOR #7
 STA T2                 \ T2 = pixels left in this column of characters
 JSR FADDR
 ZLOAD 0
 LDA P2
 CMP Q2
 BCC lin5

 TAX                    \ Wider than it is tall: X = pixels left to draw
 LSR A
 STA S2                 \ S2 = how far off the line we are
.lin3
 LDA PCOL
 FARSTA FP
 DEX
 CPX #$FF
 BEQ lin9
 JSR linx
 LDA S2
 SEC
 SBC Q2
 STA S2
 BCS lin3
 ADC P2
 STA S2
 JSR liny
 JMP lin3

.lin5

 LDX Q2                 \ Taller than it is wide
 TXA
 LSR A
 STA S2
.lin6
 LDA PCOL
 FARSTA FP
 DEX
 CPX #$FF
 BEQ lin9
 JSR liny
 LDA S2
 SEC
 SBC P2
 STA S2
 BCS lin6
 ADC Q2
 STA S2
 JSR linx
 JMP lin6

.lin9

 LDY YSAV
 RTS

.linx

 DEC T2                 \ Move FP right by a pixel
 BMI lnx1
 INC FP
 BNE P%+4
 INC FP+1
 RTS
.lnx1
 LDA #7
 STA T2
 LDA FP
 CLC
 ADC #LO(1152-7)
 STA FP
 LDA FP+1
 ADC #HI(1152-7)
 STA FP+1
 RTS

.liny

 LDA FP                 \ Move FP down or up by a pixel
 BIT R2
 BMI lny1
 CLC
 ADC #8
 STA FP
 BCC P%+4
 INC FP+1
 RTS
.lny1
 SEC
 SBC #8
 STA FP
 BCS P%+4
 DEC FP+1
 RTS

.mhl0

 LDY YSAV
 RTS

.M65HL

 STY YSAV               \ Draw a horizontal line from X1 to X2 - 1, for the sun
 LDA NODRAW
 BNE mhl0
 LDX X1
 LDA X2
 SEC
 SBC X1
 BEQ mhl0
 BCS mhl1
 LDX X2
 EOR #$FF
 ADC #1
.mhl1
 STA P2
 LDY Y1
 CPY #144
 BCS mhl0
 TXA
 AND #7
 EOR #7
 STA T2
 JSR FADDR
 LDA Y1                 \ Make it darker towards the top and bottom
 SEC
 SBC K4
 BCS P%+6
 EOR #$FF
 ADC #1
 LSR A
 LSR A
 LSR A
 LSR A
 EOR #$FF
 SEC
 ADC #$3E
 STA mhlc+1
 LDA T2                 \ Pixels up to the next character, if we're not at the start
 CMP #7                 \ of one
 BEQ mhl3
 CLC
 ADC #1
 CMP P2
 BCC P%+4
 LDA P2
 JSR mhlp
.mhl3
 LDA P2                 \ Whole characters, four pixels at a time
 LSR A
 LSR A
 LSR A
 BEQ mhl5
 STA mhln
 LDX mhlc+1
 TXA
 TAY
 EQUB $4B               \ TAZ
.mhl4
 EQUB $42, $42, $EA, $92, FP    \ STQ [FP]
 LDA FP
 ORA #4
 STA FP
 TXA
 EQUB $42, $42, $EA, $92, FP
 LDA FP                 \ The next character is 1152 bytes on
 CLC
 ADC #$7C
 STA FP
 LDA FP+1
 ADC #$04
 STA FP+1
 TXA
 DEC mhln
 BNE mhl4
.mhl5
 LDA P2                 \ And the ones left over
 AND #7
 BEQ mhl9
 LDX #7
 STX T2
 JSR mhlp
 JMP mhl9

.mhln   EQUB 0

.mhlp

 TAX                    \ Draw A pixels
 EOR #$FF
 SEC
 ADC P2
 STA P2
 ZLOAD 0
.mhl2
.mhlc
 LDA #0
 FARSTA FP
 JSR linx
 DEX
 BNE mhl2
 RTS

.mhl9

 LDY YSAV
 RTS

.BGCHAR

 LDX XC                 \ Remember where there's some text
 DEX
 CPX #32
 BCS bgc4
 LDY YC
 CPY #18
 BCS bgc4
 TXA
 CMP OVL,Y
 BCS P%+5
 STA OVL,Y
 CMP OVR,Y
 BCC P%+5
 STA OVR,Y
.bgc4
 LDA XC                 \ Print the character at P+1 into the background layer, by
 SEC                    \ flipping bits so that printing it again removes it
 SBC #1
 ASL A
 ASL A
 ASL A
 TAX
 LDA YC
 ASL A
 ASL A
 ASL A
 TAY
 JSR FADDR
 LDA FP+1
 CLC
 ADC #$20
 STA FP+1
 LDA #1
 STA FP+2
 LDA #0
 STA FP+3
 LDA #$3E               \ Titles are yellow
 LDX YC
 CPX #2
 BCC P%+4
 LDA #$0F
 STA T2
 LDY #0
 ZLOAD 0
.bgc1
 LDA (P+1),Y
 STA R2
 LDX #8
.bgc2
 ASL R2
 BCC bgc3
 FARLDA FP
 EOR T2
 FARSTA FP
.bgc3
 ZINC
 DEX
 BNE bgc2
 INY
 CPY #8
 BNE bgc1
 ZLOAD 0
 JMP RR4

\ ------------------------------------------------------------------------------
\ The dashboard is still drawn at $5680, as a multicolour bitmap. This converts it
\ to full colour. A copy of what it looked like last time is at $1E000, so we only
\ need to do the parts that have changed

.DASHBOARD

 JSR REUIN
 LDA #$80               \ SC = bitmap
 STA SC
 LDA #$56
 STA SC+1
 LDA #0
 STA dcell
 STA dcell+1
 STA FP
 STA FP+3
 STA K+3
 LDA #$90
 STA FP+1
 LDA #4
 STA FP+2
 LDA #0                 \ K(3 2 1 0) = copy
 STA K
 LDA #$E0
 STA K+1
 LDA #1
 STA K+2

.das1

 LDA #$D0               \ Get the colours
 CLC
 ADC dcell
 STA P
 LDA #$66
 ADC dcell+1
 STA P+1
 LDY #0
 LDA (P),Y
 STA dcols
 LDA P+1
 CLC
 ADC #$DA-$66
 STA P+1
 LDA (P),Y
 AND #15
 STA dcols+1

 LDA DASHALL            \ Has anything changed?
 BNE das3
 ZLOAD 0
 LDY #0
.das2
 FARLDA K
 CMP (SC),Y
 BNE das3
 ZINC
 INY
 CPY #8
 BNE das2
 FARLDA K
 CMP dcols
 BNE das3
 ZINC
 FARLDA K
 CMP dcols+1
 BNE das3
 JMP das8

.das3

 ZLOAD 0                  \ Yes, so copy it
 LDY #0
.das4
 LDA (SC),Y
 FARSTA K
 ZINC
 INY
 CPY #8
 BNE das4
 LDA dcols
 FARSTA K
 ZINC
 LDA dcols+1
 FARSTA K
 LDA dcols              \ And work out the four colours
 LSR A
 LSR A
 LSR A
 LSR A
 TAX
 LDA c64hue,X
 STA dcv+1
 LDA dcols
 AND #15
 TAX
 LDA c64hue,X
 STA dcv+2
 LDX dcols+1
 LDA c64hue,X
 STA dcv+3
 LDA #0
 STA dcz
 LDY #0
.das5
 LDA (SC),Y             \ T = pixels, and U = which ones the game has changed
 STA T
 TYA
 EQUB $4B               \ TAZ
 LDA #5
 STA K+2
 FARLDA K
 EOR T
 STA U
 LDA #1
 STA K+2
 LDA dcz
 EQUB $4B               \ TAZ
 LDX #3                 \ Shade them for this row, to make everything look rounded
.das6
 LDA dcv,X
 BEQ das7
 SEC
 SBC dshade,Y
.das7
 STA dcr,X
 DEX
 BPL das6
 LDA #4
 STA dcn
.das9
 LDA #0                 \ X = next pixel
 ASL T
 ROL A
 ASL T
 ROL A
 TAX
 BIT U                  \ If it is the same as the original, or it's black, then use
 BMI das12              \ the new artwork, which is in bank 5
 BVC das13
.das12
 LDA dcr,X
 BEQ das13
 FARSTA FP
 ZINC
 FARSTA FP
 JMP das14
.das13
 LDX #5
 STX FP+2
 FARLDA FP
 LDX #4
 STX FP+2
 FARSTA FP
 ZINC
 LDX #5
 STX FP+2
 FARLDA FP
 LDX #4
 STX FP+2
 FARSTA FP
.das14
 ZINC
 ASL U
 ASL U
 DEC dcn
 BNE das9
 LDA dcz
 CLC
 ADC #8
 STA dcz
 INY
 CPY #8
 BEQ P%+5
 JMP das5

.das8

 LDA SC                 \ Next cell
 CLC
 ADC #8
 STA SC
 BCC P%+4
 INC SC+1
 LDA FP
 CLC
 ADC #64
 STA FP
 BCC P%+4
 INC FP+1
 LDA K
 CLC
 ADC #16
 STA K
 BCC P%+4
 INC K+1
 INC dcell
 BNE P%+5
 INC dcell+1
 LDA dcell+1
 BEQ das10
 LDA dcell
 CMP #LO(280)
 BCS das11
.das10
 JMP das1
.das11
 ZLOAD 0
 LDA #0
 STA DASHALL
 JMP REUOUT

.dcz    EQUB 0
.dcn    EQUB 0
.dcell  EQUW 0
.dcols  EQUW 0
.dcv    EQUB 0, 0, 0, 0
.dcr    EQUB 0, 0, 0, 0
.dshade EQUB 3, 1, 0, 0, 1, 2, 4, 5
.c64hue EQUB $00, $0F, $1D, $7D, $AD, $5E, $9E, $3F
        EQUB $2E, $DB, $1F, $05, $09, $4F, $8E, $0C

