\ ******************************************************************************
\
\       REUDO: do what the C64's REU did, using the MEGA65's DMA controller
\
\ This is in the unused part of page 3, as the set-up code needs it too. Only the
\ simple copies are supported. Preserves all the registers.
\
\ ******************************************************************************

 ORG $0328

.REUDO

 STA rcmd
 PHP
 SEI
 PHA
 LDA REC+7
 STA rcnt
 LDA REC+8
 STA rcnt+1
 LDA rcmd
 LSR A
 BCS rdo2

 LDA #0                 \ C64 to REU
 STA rsmb
 STA rsrc+2
 LDA #$80
 STA rdmb
 LDA REC+2
 STA rsrc
 LDA REC+3
 STA rsrc+1
 LDA REC+4
 STA rdst
 LDA REC+5
 STA rdst+1
 LDA REC+6
 STA rdst+2
 JMP rdo3

.rdo2

 LDA #0                 \ REU to C64
 STA rdmb
 STA rdst+2
 LDA #$80
 STA rsmb
 LDA REC+4
 STA rsrc
 LDA REC+5
 STA rsrc+1
 LDA REC+6
 STA rsrc+2
 LDA REC+2
 STA rdst
 LDA REC+3
 STA rdst+1

.rdo3

 LDA #0
 STA $D702
 STA $D704
 LDA #HI(rlist)
 STA $D701
 LDA #LO(rlist)
 STA $D705

 LDA REC+2              \ The REU leaves its addresses pointing to the next byte
 CLC
 ADC rcnt
 STA REC+2
 LDA REC+3
 ADC rcnt+1
 STA REC+3
 LDA REC+4
 CLC
 ADC rcnt
 STA REC+4
 LDA REC+5
 ADC rcnt+1
 STA REC+5
 BCC P%+5
 INC REC+6
 PLA
 PLP
 RTS

.rcmd   EQUB 0

.rlist  EQUB $0A, $80
.rsmb   EQUB 0
        EQUB $81
.rdmb   EQUB 0
        EQUB 0
        EQUB 0          \ Copy
.rcnt   EQUW 0
.rsrc   EQUW 0
        EQUB 0
.rdst   EQUW 0
        EQUB 0
        EQUW 0

 ASSERT P% <= $03F0
 REC = $03F0


