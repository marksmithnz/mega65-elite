\ ******************************************************************************
\
\       Name: NEARTEX
\       Type: Subroutine
\   Category: Drawing ships
\    Summary: Put the texture on a face that's near us
\
\ ------------------------------------------------------------------------------
\
\ This splits the face into tiles, and does each of them using a texture that's exactly
\ right in the middle of it. That's near enough to right in the rest of it, as long as the
\ tiles are small. How small depends on which way the face is turned: if it's straight
\ ahead then there's no perspective, so one tile will do.
\
\ If the texture's origin is at P in space, and u and v go up along U and V, then a point
\ on the face is at P + u * U + v * V, and it's at (ex, ey) on the screen if
\
\   x = ex * z  and  y = ey * z
\
\ so to find out what's in the middle of the tile we have to solve
\
\   u * (Ux - ex * Uz) + v * (Vx - ex * Vz) = ex * Pz - Px
\   u * (Uy - ey * Uz) + v * (Vy - ey * Vz) = ey * Pz - Py
\
\ The four things in brackets, over z at that point, are how fast x and y change as u and
\ v change, which is just what the texture routine needs.
\

\ Returns:
\
\   C flag              Set if we can't do it, so it needs to be filled in as usual
\
\ ******************************************************************************

.NEARTEX

 JSR TEXSET
 BCC ntx1
 RTS
.ntx9
 CLC
 RTS
.ntx1
 JSR REUIN
 LDX #tUx               \ Work out U, V and P from the corners
 LDA #0
.ntx2
 STA TV,X
 INX
 CPX #tPz+4
 BNE ntx2
 JSR txhead
.ntx3
 LDX #tUx
 STX ntb
 LDY txv
 INC txv
 LDA (fptr),Y
 STA nto
 TAX
 LDA CAMA,X
 STA $D770
 LDA CAMA+1,X
 JSR ntmac
 LDA CAMA+2,X
 STA $D770
 LDA CAMA+3,X
 JSR ntmac
 LDA CAMB,X
 STA $D770
 LDA CAMB+1,X
 JSR ntmac
 LDA txy
 CLC
 ADC #6
 STA txy
 DEC txn
 BNE ntx3
 LDX #tUx               \ Divide them by 16, so there's room to multiply them
.ntx4
 LDY #4
.ntx5
 JSR thalf
 DEY
 BNE ntx5
 INX
 INX
 INX
 INX
 CPX #tPz+4
 BNE ntx4
 JSR REUOUT

 JSR txedges
 BCS ntx9
 LDA nedgs              \ Is it above or below the screen?
 CMP #%11
 BEQ P%+6
 CLC
 JMP txclr
 LDA txl
 STA ntl
 STA ntxs
 LDA txr
 STA ntr
 LDA fnum               \ How big should the tiles be?
 AND #%00001111
 TAX
 LDA #255
 LDY NFX,X
 CPY #2
 BCC ntx6
 LSR A
 CPY #6
 BCC ntx6
 LSR A
.ntx6
 STA ntw
 LDA #144
 LDY NFY,X
 CPY #3
 BCC P%+3
 LSR A
 STA nth
.ntx10
 LDA #0
.ntx7
 JSR ntile
 BCS ntx12
 LDA tyb
 CMP #144
 BNE ntx7
 LDA ntxs               \ Go on to the next columns
 CLC
 ADC ntw
 BCS ntx11
 CMP ntr
 BCS ntx11
 ADC #1
 STA ntxs
 BNE ntx10
.ntx11
 CLC
.ntx12
 PHP
 LDA ntl
 STA txl
 LDA ntr
 STA txr
 JSR txclr
 PLP
 RTS

.ntmac

 JSR sexa
 LDX ntb
 LDA #3
 STA nti
.ntm1
 JSR txmac
 INX
 INX
 INX
 INX
 DEC nti
 BNE ntm1
 STX ntb
 LDA txy
 SEC
 SBC #6
 STA txy
 LDX nto
.nti9
 RTS

.ntile

 STA tyt                \ Do the tile starting at column ntxs and line A
 CLC
 ADC nth
 STA tyb
 LDA ntxs
 STA txl
 CLC
 ADC ntw
 BCS P%+7
 CMP ntr
 BCC P%+5
 LDA ntr
 STA txr
 LDY txl                \ Leave out the columns that the face isn't in
.nti1
 JSR ntcol
 BCC nti2
 CPY txr
 BEQ nti7a
 INY
 BNE nti1
.nti7a
 CLC
 RTS
.nti2
 STY txl
 LDY txr
.nti3
 JSR ntcol
 BCC nti4
 DEY
 JMP nti3
.nti4
 STY txr
 TYA                    \ Now for the middle of it
 CLC
 ADC txl
 ROR A
 TAY
 JSR ntcol
 ADC nto
 ROR A
 TAX
 LDA #0
 STA TV+tCX
 STA TV+tCY
 STA TV+tCX+3
 STA TV+tCY+3
 STA TV+tex+2
 STA TV+tex+3
 STA TV+tey+2
 STA TV+tey+3
 LDA #$80
 STA TV+tCX+1
 STA TV+tCY+1
 STA TV+tex
 STA TV+tey
 STY TV+tCX+2           \ (CX, CY) = the middle of that pixel
 STX TV+tCY+2
 STX nti
 TYA                    \ ex = (x - 128) / 256
 EOR #$80
 STA TV+tex+1
 BPL nti5
 LDA #$FF
 STA TV+tex+2
 STA TV+tex+3
.nti5
 LDA #71                \ ey = (72 - y) / 256
 SEC
 SBC nti
 STA TV+tey+1
 BCS nti6
 LDA #$FF
 STA TV+tey+2
 STA TV+tey+3
.nti6
 JSR REUIN
 LDY #0
 JSR ntrun
 STY nrj
 LDX #tdet              \ Give up if we're looking along the face
 JSR ttiny
 LDY nrj
 BCC nti8
 JSR REUOUT
 SEC
 RTS
.nti8
 JSR ntrun
 LDX #0
.nti7
 LDA TV+tP+1,X          \ Divide z by 256
 STA TV+tP,X
 INX
 CPX #3
 BNE nti7
 LDA #0
 STA TV+tP+3
 JSR ntrun
 LDX #tA
 JSR tneg
 LDX #tB
 JSR tneg
 LDA TV+tu0+2           \ Remember where the middle is, for ntfine
 STA ntu
 LDA TV+tv0+2
 STA ntv
 JSR txsolve
 BCS P%+6
 JSR txdraw
 CLC
 RTS

