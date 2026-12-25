.LASLI

 LDA GNTMP              \ Add 8 to the laser temperature
 CLC
 ADC #8
 STA GNTMP
 LDA LSIDE              \ Fire from the other side this time. LASDR draws it
 EOR #1
 STA LSIDE
 TAX
 LDA #8
 STA BOLT,X
 JMP DENGY              \ This takes 1 from our energy

.LASND

 LDX #$40               \ The interrupt handler calls this once a frame, to slide the
 LDY LSND+1             \ pitch of the laser sounds down
 BEQ lsn1
 DEC LSND+1
 JSR lsn2
.lsn1
 LDX #0
 LDY LSND
 BEQ LASLI2
 DEC LSND
.lsn2
 LDA lsfq-1,Y
 STA $D421,X
 STA $D428,X
 STA $D42F,X

.LASLI2

 RTS

.lsfq   EQUB 7, 9, 12, 16, 21, 28, 37, 50, 67, 90, 125, 170

.LSIDE  EQUB 0          \ 0 = left, 1 = right
.LTYPE  EQUB 0          \ Which sort of laser
.BOLT   EQUB 0, 0       \ See LASDR
.LSND   EQUB 0, 0       \ How many more frames the sound has to go
