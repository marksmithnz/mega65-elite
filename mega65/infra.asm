\ ******************************************************************************
\
\       MEGA65 version: memory transfers and screen switching
\
\ ******************************************************************************
\
\ The game was first given an REU version, and this port keeps its structure. What
\ used to be in the REU is now in attic RAM at $8000000, and REUDO does what the
\ REU's hardware did. REC is just a block of memory. See frag_infra.asm in the C64
\ version for what is where.
\
\ Chip RAM:
\
\   $12000-$1AFFF   Background for the space view (text), one byte per pixel
\   $1B000, $1B800  Screen RAM for the two space view buffers
\   $40000-$48FFF   Space view buffer 0. One byte per pixel, in columns of characters
\   $49000-$4D5FF   Dashboard
\   $50000-$58FFF   Space view buffer 1

.REUIN

 LDA #%101              \ Page the I/O registers in, in a way that is safe if an
 STA L1M                \ interrupt arrives at any point
 LDA l1
 ORA #%00000001
 STA l1
 RTS

.REUOUT

 LDA #%100              \ Page the I/O registers out again
 STA L1M
 LDA l1
 AND #%11111110
 STA l1
 RTS

.REUGO

 JMP REUOUT             \ REUDO has already done the transfer

.SPDIN

 JMP REUIN

.SPDOUT

 JMP REUOUT

.SPDRST
.RWAIT

 RTS

.DMASET

 STX REC+3              \ Set up a transfer: X = high byte of C64 address, Y =
 STY REC+5              \ high byte of REU address, A = REU bank (low bytes = 0)
 STA REC+6
 LDA #0
 STA REC+2
 STA REC+4
 STA REC+10
 RTS

.DMAVIEW

 LDX #LO(640)           \ Transfer a whole space view (5760 bytes) in 9 chunks
 STX dmalen             \ of 640 bytes, using command A
 LDX #HI(640)
 STX dmalen+1
 LDX #9

.DMALOOP

 STA dmacmd             \ Transfer X chunks of dmalen bytes, using command A

.dmav1

 LDA dmalen
 STA REC+7
 LDA dmalen+1
 STA REC+8
 LDA dmacmd
 JSR REUDO
 DEX
 BNE dmav1
 RTS

.DBOFF

 LDA #0                 \ Go back to the C64's screen modes, for everything but the
 STA DBF                \ space view
 STA DRAWP
 STA PACE
 STA NREC
 STA NODRAW
 LDA #$A0
 STA RECPG
 LDA #$20
 STA PARP
 LDA #%10000001
 STA zebop
 LDA #%10
 STA vicbank
 LDA QQ11               \ If the next screen is a view then there's nothing more to do yet
 BEQ dbo1
 CMP #13
 BEQ dbo1
 JMP M65TXT
.dbo1
 LDA #0
 STA TXTON
 LDA #65
 STA $00
 RTS

.DBON

 LDA #$C0
 STA DBF
 LDA QQ11               \ Don't draw the first specks of stardust until we have a frame
 CMP #1                 \ to draw them in. (The title screen doesn't have any)
 LDA #0
 STA NODRAW
 BCS P%+4
 DEC NODRAW
 JMP M65ON

.BEGL9

 JSR BEGF               \ Start a frame, and choose a colour for this ship
 JMP SETCOL

.BEGF

 BIT DBF                \ Start drawing a frame of the space view, if we haven't
 BVC begf3              \ done so already
 LDA #$80
 STA DBF
 LDA NODRAW
 BNE begf3
 JMP CLEARVIEW

.begf3

 RTS

.ENDF

 BIT DBF                \ Finish a trip round the main loop
 BPL begf3
 JMP SMOOTH

.OVGET

 LDA #%10010001

.OVMOVE

 PHA                    \ Copy the memory at SMOOTHA from page Y in bank 0
 JSR REUIN
 LDX #HI(SMOOTHA)
 LDA #0
 STA dmalen
 JSR DMASET
 LDA #LO(SMOOTHA)
 STA REC+2
 LDX #1
 STX dmalen+1
 LDX #7
 PLA
 JSR DMALOOP
 JMP REUOUT

.RECSHIP

 LDA NNEAR              \ Draw a ship, and make a note of it for SMOOTH
 PHA
 JSR LL9T
 PLA
 BIT DBF
 BPL begf3
 LDX NREC
 LDY XSAV
 CMP NNEAR              \ Did we work out where its corners are?
 BEQ rec1
 LDA INWK+31
 AND #%00100000
 BEQ rec0
 INC NEXPL
 BNE rec1

.rec0

 LDA TYPE               \ Set bit 7 of RSLT if we also did last time
 CMP LASTN,Y
 STA LASTN,Y
 BNE rec2
 TYA
 ORA #%10000000
 BNE rec3

.rec1

 LDA #0
 STA LASTN,Y

.rec2

 TYA

.rec3

 STA RSLT,X
 LDA TYPE
 STA RTYP,X
 LDA PCOL
 STA RCOL,X
 TYA
 PHA
 JSR SHDIST
 PLA
 TAY
 LDX NREC
 LDA XX4
 STA XX3+156
 JSR REUIN
 LDA #$80
 LDX #%10010000
 JSR GIDMA
 LDA #1                 \ Save the corners in bank 1
 STA REC+6
 STY REC+4
 LDA #LO(XX3)
 STA REC+2
 LDA #HI(XX3)
 STA REC+3
 LDA #160
 STA REC+7
 LDA PARP
 ORA XSAV
 STA REC+5
 TXA
 JSR REUDO
 LDA #16                \ And the visibility of the faces
 STA REC+7
 LDA #XX2
 STA REC+2
 STY REC+3
 TXA
 JSR REUDO
 LDA #16                \ And how bright they are
 STA REC+7
 LDA #LO(FSHD)
 STA REC+2
 LDA #HI(FSHD)
 STA REC+3
 TXA
 JSR REUDO
 INC NREC
 INC RECPG
 JMP REUOUT

.CLOCK

 LDA CIA2+6             \ (Y A) = the time in units of 256 microseconds
 LDY CIA2+5
 CMP CIA2+6
 BNE CLOCK
 EOR #$FF
 STA BGT
 TYA
 EOR #$FF
 LDY BGT
 RTS

.SHOWIRQ

 INC FRCNT              \ Called by the interrupt handler, just after the space view
 BIT TXTON              \ has been drawn
 BPL shi1
 LDA #60                \ Look for changes, but do no more than 60 characters or so
 STA tmax
 LDA #12                \ in one half of the screen
 STA trows
 LDA thold
 BMI shi2
 JMP TXTCONV
.shi2
 STA tpend              \ There's a ship half drawn, so LL9T will do it
.shi1
 RTS

.GETBODY

 CMP BODYID             \ Fetch the unpacked blueprint for the ship whose page in
 BEQ gtb1               \ the REU is in A, unless it is already in the buffer
 STA BODYID
 STA T
 JSR REUIN
 LDX #HI(BODY%)
 LDY T
 LDA #0
 JSR DMASET
 LDA #LO(BODY%)
 STA REC+2
 LDA #LO(BODYL%)
 STA REC+7
 LDA #HI(BODYL%)
 STA REC+8
 LDA #%10000001
 JSR REUDO
 JMP REUOUT

.gtb1

 RTS

.dmacmd  EQUB 0
.dmalen  EQUW 0
.musreq  EQUB 0
.musnow  EQUB 0
.vicbank EQUB %10
         EQUB %10
.FRCNT   EQUB 0         \ Counts screen refreshes
.BODYID  EQUB $FF
.PACE    EQUB 0         \ Zero until the first frame has been shown
.sunw    EQUB 0
.suns    EQUW 0
.sunc1   EQUB 0
.sunc2   EQUB 0
.suny    EQUB 0
.sunysv  EQUB 0
