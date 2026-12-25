
\ ******************************************************************************
\
\       Name: PLANETGEN
\       Type: Subroutine
\   Category: Drawing planets
\    Summary: Make the planet's surface, and the tables for painting it on a globe
\
\ ------------------------------------------------------------------------------
\
\ This is what goes in the attic, from $8400000:
\
\   $8400000    Page u, byte v: the angle of the point (u, v - 128), where 256 is all the
\               way round. The next bank has the fraction
\   $8408000    Page v, byte u: how far the globe sticks out towards us there, or $FF if
\               it's off the edge. The globe has a radius of 96
\   $841E000    The code for PLANETDRAW
\   $841F000    The colour of each kind of ground (in the bottom of the byte) in each amount
\               of light (in the top)
\   $841F100    PLANETTEX's workspace
\   $841F200    The height of a circle that's 256 across and down, at each point across it
\   $841F300    The code for PLANETTEX
\   $8420000    Page v, byte u: the light on the right half of the globe. Byte u + 128 is
\               the left half
\   $8430000    The surface, 256 x 128. The rows are the same distance apart up the
\               planet's axis, not the same angle, which means that they all cover the same
\               area. The other half of this bank is only used here
\   $8440000    Four pictures of the globe, 192 x 192. See PLANETTEX
\
\ ******************************************************************************

 PA = $20               \ Zero page workspace: addresses in the attic
 PB = $24
 gx = $28
 gy = $29
 gt = $2A
 gw = $2B
 gn = $2C
 gs = $2E
 gh = $2F
 gv = $30
 grnd = $32
 gmap = $34
 gamp = $35
 gcr = $36
 gr = $37
 gd = $38
 gz = $3A
 gq = $3C
 groot = $3E

 MACRO FLDA p
  EQUB $EA, $B2, p
 ENDMACRO
 MACRO FSTA p
  EQUB $EA, $92, p
 ENDMACRO

.PLANETGEN

 EQUB $A3, 0            \ LDZ #0
 LDX #7
 LDA #0
.pg1
 STA $D770,X
 DEX
 BPL pg1
 STA PA
 STA PB
 LDA #$40
 STA PA+2
 STA PB+2
 LDA #$08
 STA PA+3
 STA PB+3

\ The angles

 LDA #0
 STA gx
.pg2
 LDA gx
 STA PA+1
 STA PB+1
 LDA #0
 STA gy
.pg3
 LDA gy
 STA PA
 STA PB
 LDA #$40
 STA PA+2
 SEC                    \ gt = |v|
 LDA gy
 SBC #128
 BCS P%+6
 EOR #$FF
 ADC #1
 STA gt
 CMP gx                 \ Which is bigger?
 BCC pg4
 LDX gx
 LDY gt
 JSR arctan
 JMP pg5
.pg4
 LDX gt
 LDY gx
 JSR arctan             \ A quarter of the way round, minus that
 LDA #0
 SEC
 SBC gn
 STA gn
 LDA #$40
 SBC gn+1
 STA gn+1
.pg5
 LDA gy
 BMI pg6
 LDA #0                 \ It's behind, so half way round minus that
 SEC
 SBC gn
 STA gn
 LDA #$80
 SBC gn+1
 STA gn+1
.pg6
 LDA gn+1
 FSTA PA
 INC PA+2
 LDA gn
 FSTA PA
 INC gy
 BNE pg3
 INC gx
 LDA gx
 CMP #97
 BNE pg2

\ How far the globe sticks out

 LDA #$40
 STA PA+2
 LDA #0
 STA gy
.pg7
 LDA gy
 ORA #$80
 STA PA+1
 LDA #96
 STA groot
 LDA #0
 STA gx
.pg8
 LDA gx
 STA PA
 JSR square             \ gn = 96^2 - u^2 - v^2
 STA gn
 STY gn+1
 LDA gy
 JSR square
 CLC
 ADC gn
 STA gn
 TYA
 ADC gn+1
 STA gn+1
 SEC
 LDA #LO(96*96)
 SBC gn
 STA gn
 LDA #HI(96*96)
 SBC gn+1
 STA gn+1
 LDA #$FF
 BCC pg9
 JSR root
.pg9
 FSTA PA
 INC gx
 LDA gx
 CMP #97
 BNE pg8
 INC gy
 LDA gy
 CMP #97
 BNE pg7

\ The circle

 LDA #$41
 STA PA+2
 LDA #$F2
 STA PA+1
 LDA #0
 STA gx
 LDA #255
 STA groot
.pg10
 LDA gx
 STA PA
 JSR square             \ 65535 - x^2
 EOR #$FF
 STA gn
 TYA
 EOR #$FF
 STA gn+1
 JSR root
 FSTA PA
 INC gx
 BNE pg10

\ Say that there aren't any pictures yet

 DEC PA+1
.pg33
 LDA gx
 STA PA
 LDA #0
 FSTA PA
 INC gx
 BNE pg33

\ The colours

 DEC PA+1
.pg11
 LDA gx
 STA PA
 AND #$0F
 TAX
 LDA gx
 LSR A
 LSR A
 LSR A
 LSR A
 STA $D770              \ Brightness * light / 15
 LDA glight,X
 STA $D774
 LDA $D778
 ASL A
 LDA $D779
 ADC #0
 BNE P%+4
 LDA #1
 ORA ghue,X
 FSTA PA
 INC gx
 BNE pg11

\ The light

 LDA #$42
 STA PA+2
 LDA #1
 STA gy
.pg12
 LDA gy
 STA PA+1
 SEC                    \ gt = |v|
 SBC #96
 STA gv
 BCS P%+6
 EOR #$FF
 ADC #1
 ORA #$80
 STA PB+1
 LDA #$40
 STA PB+2
 LDA #0
 STA gs                 \ Do both halves
.pg13
 LDA #0
 STA gx
.pg14
 LDA gx
 STA PB
 ORA gs
 STA PA
 FLDA PB
 CMP #$FF
 BNE P%+5
 JMP pg20
 STA gw
 STA $D770              \ gn = 49 * w
 LDA #49
 STA $D774
 LDA $D778
 STA gn
 LDA $D779
 STA gn+1
 LDA gx                 \ + 35 * u on the left, and - 35 * u on the right
 STA $D770
 LDA #35
 STA $D774
 LDX gs
 BNE pg15
 JSR gsub
 JMP pg16
.pg15
 JSR gadd
.pg16
 LDA gv                 \ - 22 * v
 LDX #22
 STX $D774
 CMP #$80
 BCS pg17
 STA $D770
 JSR gsub
 JMP pg18
.pg17
 EOR #$FF
 ADC #0
 STA $D770
 JSR gadd
.pg18
 LDA gn+1
 BPL P%+8
 LDA #0
 STA gn
 STA gn+1
 LDA gn                 \ Make it darker towards the edge. This is gn * (140 + w) * 173 / 65536,
 STA $D770              \ where 256 is one level of brightness
 LDA gn+1
 STA $D771
 LDA gw
 CLC
 ADC #140
 STA $D774
 LDA $D779
 LDX $D77A
 STA $D770
 STX $D771
 LDA #173
 STA $D774
 LDA $D779
 STA gn
 LDA $D77A
 STA gn+1
 LDA #0
 STA $D771
 LDA gy                 \ Add a pattern, so we don't get bands
 AND #3
 ASL A
 ASL A
 STA gt
 LDA gx
 LDX gs
 BEQ P%+4
 EOR #$FF
 AND #3
 ORA gt
 TAX
 LDA gdith,X
 CLC
 ADC gn
 LDA gn+1
 ADC #0
 CMP #15
 BCC P%+4
 LDA #15
 ASL A
 ASL A
 ASL A
 ASL A
 FSTA PA
 INC gx
 JMP pg14
.pg20
 LDA gs
 EOR #128
 STA gs
 BEQ P%+5
 JMP pg13
 INC gy
 LDA gy
 CMP #192
 BEQ P%+5
 JMP pg12

\ The surface. First make two random landscapes: the height, and one that says where the
\ dark plains are

 LDA #$43
 STA PA+2
 STA PB+2
 LDA #LO(4242)
 STA grnd
 LDA #HI(4242)
 STA grnd+1
 LDX #0
 LDA #0
 JSR landscape
 LDX #6
 LDA #128
 JSR landscape
 LDA #0
 STA gy
 STA gx
.pg21
 JSR gat
 LDA gy
 ORA #128
 STA PB+1
 LDA gx
 STA PB
 FLDA PA
 STA gt                 \ Brightness = 3/4 of the height + 58
 LSR gt
 LDA gt
 LSR A
 CLC
 ADC gt
 ADC #58
 STA gt
 FLDA PB                \ minus twice how far the other one is below 110, up to 56
 EOR #$FF
 CLC
 ADC #111
 BCS pg22
 LDA #0
.pg22
 ASL A
 BCS pg23
 CMP #56
 BCC pg24
.pg23
 LDA #56
.pg24
 EOR #$FF
 SEC
 ADC gt
 FSTA PA
 INC gx
 BNE pg21
 INC gy
 BPL pg21

\ Craters

 LDA #70
 STA gcr
.pg25
 JSR random             \ Where it is
 STA gn
 JSR random
 STA $D770
 LDA #96
 STA $D774
 LDA $D779
 CLC
 ADC #16
 STA gn+1
 JSR random             \ The radius. Most of them are small
 STA $D770
 JSR random
 STA $D774
 LDA $D779
 ROL A
 ROL A
 ROL A
 AND #3
 ROL A
 ADC #2
 STA gr
 JSR square
 CLC
 ADC gr
 STA gq
 LDX gr
 DEX
 TXA
 JSR square
 STA gq+1
 LDA #0
 SEC
 SBC gr
 STA gs
 DEC gs
.pg26
 LDA #0
 SEC
 SBC gr
 STA gh
 DEC gh
.pg27
 LDA gs                 \ How far are we from the middle?
 JSR ssquare
 STA gt
 LDA gh
 JSR ssquare
 CLC
 ADC gt
 LDX gs
 CMP gq+1
 BCC pg28
 BEQ pg28
 CMP gq
 BEQ P%+4
 BCS pg29
 TXA                    \ It's the edge, which is raised, so the top catches the light
 ASL A
 STA gt
 ASL A
 CLC
 ADC gt
 EOR #$FF
 SEC
 ADC #28
 JMP pg30
.pg28
 TXA                    \ It's the floor, which is darkest at the top
 ASL A
 ASL A
 ASL A
 SEC
 SBC #30
.pg30
 STA gd
 LDA gn
 CLC
 ADC gh
 STA PA
 LDA gn+1
 CLC
 ADC gs
 STA PA+1
 FLDA PA
 JSR change
 FSTA PA
.pg29
 INC gh
 LDA gh
 CLC
 SBC gr
 BMI pg27
 BEQ pg27
 INC gs
 LDA gs
 CLC
 SBC gr
 BMI pg26
 BEQ pg26
 DEC gcr
 BEQ P%+5
 JMP pg25

\ Turn that into 13 kinds of ground, and add the ice

 LDA #0
 STA gx
 STA gy
.pg31
 JSR gat
 LDA gy
 ORA #128
 STA PB+1
 LDA gx
 STA PB
 LDA gy
 SEC
 SBC #64
 BCS P%+4
 EOR #$FF
 STA gt
 FLDA PB
 LSR A
 LSR A
 LSR A
 CLC
 ADC gt
 LDX #15
 CMP #78
 BCS pg32
 DEX
 CMP #76
 BCS pg32
 DEX
 CMP #75
 BCS pg32
 FLDA PA
 STA $D770
 LDA #13
 STA $D774
 LDX $D779
.pg32
 TXA
 FSTA PA
 INC gx
 BNE pg31
 INC gy
 BPL pg31
 RTS

\ Subroutines

.gat

 LDA gx                 \ PA = where (gx, gy) is
 STA PA
 LDA gy
 STA PA+1
 RTS

.gadd

 LDA gn
 CLC
 ADC $D778
 STA gn
 LDA gn+1
 ADC $D779
 STA gn+1
 RTS

.gsub

 LDA gn
 SEC
 SBC $D778
 STA gn
 LDA gn+1
 SBC $D779
 STA gn+1
 RTS

.ssquare

 CMP #$80               \ (Y A) = A^2, where A is signed
 BCC square
 EOR #$FF
 ADC #0

.square

 STA $D770              \ (Y A) = A^2
 STA $D774
 LDA $D778
 LDY $D779
 RTS

.root

 LDX groot              \ A = the square root of gn, rounded down. It can't be more than groot
.roo1
 TXA
 JSR square
 CMP gn
 BNE roo2
 CPY gn+1
 BEQ roo3
.roo2
 CPY gn+1
 BCC roo3
 BNE roo4
 CMP gn
 BCC roo3
.roo4
 DEX
 BNE roo1
.roo3
 STX groot
 TXA
 RTS

.arctan

 LDA #0                 \ gn = the angle whose tangent is X / Y, where 65536 is all the
 STA gn                 \ way round, and X <= Y. r = X / Y, and the angle is about
 STA gn+1               \
 CPX #0                 \   r * (8192 + (1 - r) * (2552 + 692 * r))
 BNE P%+5
 JMP arc9
 LDA #$FF
 STA gz
 STA gz+1
 STY gt
 CPX gt
 BEQ arc2
 LDA #0
 STA $D770
 STA $D771
 STX $D772
 STY $D774
 LDX #20
.arc1
 DEX
 BNE arc1
 BIT $D70F
 BMI arc1+3
 LDA $D76C
 STA gz
 LDA $D76D
 STA gz+1
 LDA #0
 STA $D772
.arc2
 LDA #LO(692)
 LDY #HI(692)
 JSR arcm
 LDA $D77A
 CLC
 ADC #LO(2552)
 PHA
 LDA $D77B
 ADC #HI(2552)
 TAY
 LDA gz
 EOR #$FF
 STA gz
 LDA gz+1
 EOR #$FF
 STA gz+1
 PLA
 JSR arcm
 LDA gz
 EOR #$FF
 STA gz
 LDA gz+1
 EOR #$FF
 STA gz+1
 LDA $D77B
 CLC
 ADC #HI(8192)
 TAY
 LDA $D77A
 JSR arcm
 LDA $D77A
 STA gn
 LDA $D77B
 STA gn+1
 LDA #0
 STA $D771
 STA $D775
.arc9
 RTS

.arcm

 STA $D774
 STY $D775
 LDA gz
 STA $D770
 LDA gz+1
 STA $D771
 RTS

.random

 LDA grnd+1             \ A = random number. First x = x EOR (x << 7)
 LSR A
 LDA grnd
 ROR A
 EOR grnd+1
 STA grnd+1
 LDA #0
 ROR A
 EOR grnd
 STA grnd
 LDA grnd+1             \ x = x EOR (x >> 9)
 LSR A
 EOR grnd
 STA grnd
 EOR grnd+1             \ x = x EOR (x << 8)
 STA grnd+1
 LDA grnd
 RTS

.change

 LDX gd                 \ A = A + gd, where gd is signed, without going past 0 or 255
 BMI cha1
 CLC
 ADC gd
 BCC cha2
 LDA #255
 RTS
.cha1
 CLC
 ADC gd
 BCS cha2
 LDA #0
.cha2
 RTS

.landscape

 STA gmap               \ Start with random heights 64 apart, and then keep putting more
 STX gamp               \ in between them. Each one is the average of the two either side,
 LDY #0                 \ plus a random amount that gets smaller each time
.lan1
 TYA
 AND #$C0
 STA PA
 TYA
 ASL A
 ASL A
 ASL A
 ASL A
 ASL A
 ASL A
 AND #$40
 ORA gmap
 STA PA+1
 JSR random
 FSTA PA
 TYA
 CLC
 ADC #$40
 TAY
 BCC lan1
 INY
 CPY #2
 BNE lan1
 LDA #64
 STA gs
.lan2
 LSR A
 STA gh
 LDA #0
 STA gx
 STA gy
.lan3
 JSR gat
 LDA PA+1
 ORA gmap
 STA PA+1
 FLDA PA
 STA gw
 LDX #2
.lan4
 STX gt
 LDA #0                 \ The other one is to the right, below, or both
 CPX #1
 BEQ P%+4
 LDA gs
 STA gn
 LDA #0
 CPX #0
 BEQ P%+4
 LDA gs
 STA gn+1
 JSR lan8
 FLDA PA
 CLC
 ADC gw
 ROR A
 PHA
 LSR gn
 LSR gn+1
 JSR lan8
 JSR random             \ gd = (random - 128) * amplitude / 256
 STA $D770
 LDX gamp
 LDA gamps,X
 STA $D774
 LSR A
 STA gd
 LDA $D779
 SEC
 SBC gd
 STA gd
 PLA
 JSR change
 FSTA PA
 LDX gt
 DEX
 BPL lan4
 LDA gx
 CLC
 ADC gs
 STA gx
 BCC lan3
 LDA gy
 CLC
 ADC gs
 STA gy
 BPL lan3
 INC gamp
 LDA gh
 STA gs
 CMP #1
 BEQ P%+5
 JMP lan2
 RTS
.lan8
 LDA gx
 CLC
 ADC gn
 STA PA
 LDA gy
 CLC
 ADC gn+1
 AND #127
 ORA gmap
 STA PA+1
 RTS

.gamps  EQUB 128, 96, 64, 48, 36, 24    \ For the height
        EQUB 140, 90, 50, 30, 16, 8     \ and the dark plains
.glight EQUB 89, 98, 108, 117, 126, 136, 145, 154, 164, 173, 183, 192, 201, 205, 222, 239
.ghue   EQUB $D0, $D0, $D0, $D0, $20, $20, $20, $20, $D0, $D0, $D0, $D0, $D0, $E0, $E0, $E0
.gdith  EQUB 40, 168, 72, 200           \ These have 40 added on, so the dark side isn't black
        EQUB 232, 104, 255, 136
        EQUB 88, 216, 56, 184
        EQUB 255, 152, 248, 120
