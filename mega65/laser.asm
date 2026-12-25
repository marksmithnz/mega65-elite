
\ ******************************************************************************
\
\       Name: LASDR
\       Type: Subroutine
\   Category: Drawing lines
\    Summary: Draw our laser bolts. There can be one from each side, and BOLT is how
\             many frames each has left. They start at the bottom corners, and get
\             thinner and slower as they get further away
\
\ ******************************************************************************

.LASDR

 LDX #1
.lsd1
 LDY BOLT,X
 BEQ lsd4
 STX lside
 CPY #8
 BNE P%+5
 JSR LASFIRE            \ It's a new one, so make a noise
 DEC BOLT,X
 LDA lsxt-1,Y           \ (X1, lsty) is the back end and (X2, Y2) is the front
 STA X1
 LDA lsxh-1,Y
 STA X2
 TXA
 BEQ lsd2
 LDA X1                 \ The other side is a mirror image
 EOR #$FF
 STA X1
 LDA X2
 EOR #$FF
 STA X2
.lsd2
 LDA lsyt-1,Y
 STA lsty
 LDA lsyh-1,Y
 STA Y2
 LDA lswd-1,Y
 STA lsoff
.lsd3
 LDX lsoff              \ Work inwards from the dim edges to a white middle
 LDA LTYPE
 AND #7
 TAY
 LDA lsbr,X
 CPX #0
 BEQ P%+5
 ORA lscl,Y
 STA PCOL
 LDA lsty
 CLC
 ADC lsoff
 JSR lsln
 LDA lsty
 SEC
 SBC lsoff
 JSR lsln
 DEC lsoff
 BPL lsd3
 LDX lside
.lsd4
 DEX
 BPL lsd1
 RTS

.lsln

 STA Y1
 JMP LL30

.LASFIRE

 LDA DNOIZ              \ Is the sound on?
 BNE lsf3
 JSR REUIN
 STX lsoff              \ The left one uses the SID at $D420 and the right one uses
 LDY #24                \ the one at $D460, as the rest of the game's sounds and music
 LDA #$18               \ use the one at $D400
 DEX
 BMI P%+4
 LDA #$58
 TAX
.lsf1
 LDA lssid,Y
 STA $D420,X
 DEX
 DEY
 BPL lsf1
 INX
 LDA #$21               \ Start all three voices: a sawtooth, a square wave that's
 STA $D424,X            \ slightly out of tune with it, and a crackle
 LDA #$41
 STA $D42B,X
 LDA #$81
 STA $D432,X
 JSR REUOUT
 LDA LTYPE              \ LASND does the rest
 AND #7
 TAY
 LDX lsoff
 LDA lsln2,Y
 STA LSND,X
.lsf3
 LDX lside
 LDY #8
 RTS

.lssid  EQUB $00, $60, $00, $00, $20, $07, $00
        EQUB $90, $60, $00, $05, $40, $06, $00
        EQUB $00, $60, $00, $00, $80, $04, $00
        EQUB $00, $00, $00, $0B

                        \ These are in order of how many frames are left
.lsxt   EQUB 122, 116, 108, 99, 85, 67, 45, 30
.lsxh   EQUB 128, 126, 123, 118, 112, 103, 89, 67
.lsyt   EQUB 76, 80, 85, 92, 101, 113, 128, 138
.lsyh   EQUB 72, 73, 75, 79, 83, 89, 98, 113
.lswd   EQUB 1, 1, 2, 2, 3, 4, 5, 5
.lsbr   EQUB $0F, $0F, $0E, $0B, $08, $05

                        \ These are in order of type: pulse, not used, beam, military
                        \ and mining
.lscl   EQUB $10, 0, $50, $80, $20
.lsln2  EQUB 11, 0, 9, 12, 8

.lside  EQUB 0
.lsoff  EQUB 0
.lsty   EQUB 0
