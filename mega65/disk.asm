\ ******************************************************************************
\
\       Name: DSKMAIN
\       Type: Subroutine
\   Category: Save and load
\    Summary: Load and save commander files, talking directly to the disk controller
\
\ ------------------------------------------------------------------------------
\
\ The C64's KERNAL isn't there to help, so this does what a 1581 disk drive would do.
\ The files are the same as the ones the C64 version saves.
\
\ This shares its memory with other code, see DISKOP.
\
\ Arguments:
\
\   A                   What to do: 0 = load the commander whose name is at INWK+5
\                                   1 = save the commander at NA%+8 with that name
\                                   2 = list the commanders on the disk
\
\ Returns:
\
\   C flag              Set if something went wrong, in which case we have said so
\
\ ******************************************************************************

 dp = INWK+16           \ A 32-bit pointer
 DSKLEN = SVC + 3 - TP + 1 \ The size of a commander file

.DSKMAIN

 STA dfn
 TSX
 STX dsp
 LDA #0
 STA lt
 STA freet
 STA listed
 STA lrow
 LDA #2
 STA lcol
 LDA dfn
 CMP #2
 BNE dsk6
 LDA #9
 STA XC
 LDA #1
 STA YC
 LDX #LO(mtitle)
 JSR print
 INC YC
.dsk6
 LDX #0                 \ Get the name in the form that it has on the disk
.dsk1
 CPX #7
 BCS dsk2
 LDA INWK+5,X
 CMP #13
 BEQ dsk2
 JSR upper
 STA fname,X
 INX
 BNE dsk1
.dsk2
 LDA #$A0
.dsk3
 STA fname,X
 INX
 CPX #16
 BCC dsk3

 LDA #LO(mnodisk)
 STA emsg
 JSR REUIN
 LDA $D689              \ We want the floppy's buffer and not the SD card's
 AND #%01111111
 STA $D689
 LDA #%01100000         \ Turn the motor on
 STA $D080
 JSR fwait
 LDA #$20
 STA $D081
 JSR fwait
 LDA #1                 \ Reset the buffer's pointers
 STA $D081
 JSR REUOUT
 BCS rdsbad2

 LDX #0                 \ Is this the sort of disk we understand?
 LDA #40
 JSR rdsec
 LDA sbuf+2
 CMP #'D'
 BEQ dsk4
 LDA #LO(mformat)
 JMP fail
.rdsbad2
 JMP rdsbad
.dsk4
 LDA #LO(merror)
 STA emsg

 JSR scan
 LDX dfn
 BEQ dload
 DEX
 BNE dsk7
 JMP dsave
.dsk7

 LDA listed
 BNE dsk5
 LDA #LO(mnone)
 JMP fail

.dsk5

 CLC

.dskoff

 JSR REUIN              \ Turn the motor off. This doesn't affect the C flag
 LDA #0
 STA $D080
 JMP REUOUT

.fail

 LDX dsp                \ Give up, printing message A
 TXS
 PHA
 JSR dskoff
 LDA #12
 JSR CHPR
 PLA
 TAX
 JSR print
 SEC
 RTS

.print

 LDA messages,X
 BEQ pri1
 JSR CHPR
 INX
 BNE print
.pri1
 RTS

\ ------------------------------------------------------------------------------
\ Load a commander
\ ------------------------------------------------------------------------------

.dload

 BCS dlo1
 LDA #LO(mfound)
 JMP fail
.dlo1
 JSR ours
 BCC dlobad
 LDA ft
 LDX fs
 JSR rdsec
 LDA sbuf               \ Check that it's all there
 BNE dlobad
 LDA sbuf+1
 CMP #DSKLEN+3
 BCC dlobad
 LDA sbuf+4             \ The same check as the original
 BMI dlobad
 LDX #DSKLEN-4          \ See if the checksum is right (see CHECK)
 CLC
 TXA
.dlo2
 ADC sbuf+3,X
 EOR sbuf+4,X
 DEX
 BNE dlo2
 CMP sbuf+4+DSKLEN-1
 BNE dlobad
 LDX #DSKLEN-1
.dlo3
 LDA sbuf+4,X
 STA NA%+8,X
 DEX
 BPL dlo3
 BMI dsk5

.dlobad

 LDA #LO(mbad)
 JMP fail

\ ------------------------------------------------------------------------------
\ Save a commander
\ ------------------------------------------------------------------------------

.dsave

 PHP
 JSR REUIN
 LDA $D082
 PHA
 JSR REUOUT
 PLA
 AND #%00000010
 BEQ dsa1
 LDA #LO(mprot)
 JMP fail
.dsa1
 PLP
 BCC dsa2
 JSR ours               \ There's a file with this name, so replace it, but only if it
 BCS P%+7               \ is the right sort of file
 LDA #LO(minuse)
 JMP fail
 JSR putfile
 JMP dsasaid

.dsa2

 LDA freet              \ Is there room for another name?
 BNE dsa4
 LDA #40                \ No, so add another sector to the directory
 JSR alloc
 BCS dsa3
.dsafull
 LDA #LO(mfull)
 JMP fail
.dsa3
 LDA #40
 LDX as
 STX frees
 JSR rdsec
 JSR clear
 LDA #$FF
 STA sbuf+1
 JSR wrsec
 LDA dt                 \ And link it to the last one
 LDX ds
 JSR rdsec
 LDA #40
 STA sbuf
 STA freet
 LDA frees
 STA sbuf+1
 JSR wrsec
 LDA #0
 STA freeo

.dsa4

 LDX #39                \ Find a free sector, as near to the directory as we can
.dsa5
 STX ft
 TXA
 JSR alloc
 BCS dsa7
 LDX ft
 CPX #40
 BCS dsa6
 DEX
 BNE dsa5
 LDX #40
.dsa6
 INX
 CPX #81
 BCC dsa5
 BCS dsafull
.dsa7
 LDA as
 STA fs
 JSR putfile
 LDA freet              \ Now that it's on the disk, add it to the directory
 LDX frees
 JSR rdsec
 LDY freeo
 LDA #$82
 STA sbuf+2,Y
 LDA ft
 STA sbuf+3,Y
 LDA fs
 STA sbuf+4,Y
 LDX #0
.dsa8
 LDA fname,X
 STA sbuf+5,Y
 INY
 INX
 CPX #16
 BNE dsa8
 LDY freeo
 LDX #9
 LDA #0
.dsa10
 STA sbuf+21,Y
 INY
 DEX
 BNE dsa10
 STA sbuf+22,Y          \ The size in blocks, at offset 30
 LDA #1
 STA sbuf+21,Y
 JSR wrsec
.dsasaid
 LDX #LO(msaved)
 JSR print
 JMP dsk5

.putfile

 LDA ft
 LDX fs
 JSR rdsec
 JSR clear
 LDA #DSKLEN+3          \ The last byte in use
 STA sbuf+1
 LDA #LO(NA%+8)         \ The load address
 STA sbuf+2
 LDA #HI(NA%+8)
 STA sbuf+3
 LDX #DSKLEN-1
.ptf1
 LDA NA%+8,X
 STA sbuf+4,X
 DEX
 BPL ptf1
 JMP wrsec

.clear

 LDX #0
 TXA
.cls1
 STA sbuf,X
 INX
 BNE cls1
 RTS

\ ------------------------------------------------------------------------------
\ Is the file we just found the right sort? C flag set if so
\ ------------------------------------------------------------------------------

.ours

 LDA ftype
 LDX dfn
 BNE our1
 AND #%10111111         \ It's fine to load a locked file
.our1
 CMP #$82
 BNE our2
 LDA fsize+1
 BNE our2
 LDA fsize
 CMP #1
 BNE our2
 RTS                    \ The C flag is set
.our2
 CLC
 RTS

\ ------------------------------------------------------------------------------
\ Allocate a sector on track A. Returns it in as and sets the C flag if there is one
\ ------------------------------------------------------------------------------

.alloc

 LDX #1                 \ Tracks 1 to 40 are in sector 1, the rest are in sector 2
 SEC
 SBC #1
 CMP #40
 BCC all1
 SBC #40
 INX
.all1
 ASL A                  \ There are 6 bytes for each, starting at 16
 STA aidx
 ASL A
 ADC aidx
 ADC #16
 STA aidx
 LDA #40
 JSR rdsec
 LDY aidx
 LDA sbuf,Y             \ How many are free?
 BEQ all4
 LDX #0
.all2
 INY
 LDA sbuf,Y
 BNE all3
 TXA
 CLC
 ADC #8
 TAX
 CPX #40
 BCC all2
.all4
 CLC
 RTS
.all3
 LSR A
 BCS all5
 INX
 BNE all3
.all5
 STX as
 TXA
 AND #7
 TAX
 LDA dbits,X
 EOR sbuf,Y
 STA sbuf,Y
 LDX aidx
 DEC sbuf,X
 JSR wrsec
 SEC
 RTS

\ ------------------------------------------------------------------------------
\ Go through the directory looking for fname, or listing the commanders. If we find
\ it then the C flag is set, and ft, fs, ftype and fsize describe the file. If not
\ then freet, frees, freeo point to a free entry if there is one
\ ------------------------------------------------------------------------------

.scan

 LDA #40                \ This stops us going round and round on a damaged disk
 STA dleft
 LDX #3
.sca1
 STA dt
 STX ds
 JSR rdsec
 LDY #0
.sca2
 STY slot
 LDA sbuf+2,Y
 BNE sca3
 LDA freet              \ A free entry
 BNE sca6
 LDA dt
 STA freet
 LDA ds
 STA frees
 STY freeo
 JMP sca6
.sca3
 STA ftype
 LDA sbuf+3,Y
 STA ft
 LDA sbuf+4,Y
 STA fs
 LDA sbuf+30,Y
 STA fsize
 LDA sbuf+31,Y
 STA fsize+1
 LDA dfn
 CMP #2
 BEQ sca5
 LDX #0
.sca4
 LDA sbuf+5,Y
 JSR upper
 CMP fname,X
 BNE sca6
 INY
 INX
 CPX #16
 BNE sca4
 RTS                    \ The C flag is set
.sca5
 JSR list
.sca6
 LDA slot
 CLC
 ADC #32
 TAY
 BNE sca2
 LDX sbuf+1
 LDA sbuf
 BEQ sca7
 DEC dleft
 BNE sca1
 LDA #LO(merror)
 JMP fail
.sca7
 CLC
.lis9
 RTS

.list

 LDA ftype              \ Print the name of the file at sbuf+Y if it could be a
 AND #%10111111         \ commander, which has up to 7 letters in its name
 CMP #$82
 BNE lis9
 LDA fsize
 CMP #1
 BNE lis9
 LDA fsize+1
 BNE lis9
 LDA sbuf+12,Y
 CMP #$A0
 BNE lis9
 LDA listed             \ There's only room for 51
 CMP #51
 BCS lis9
 INC listed
 LDA lcol
 STA XC
 LDA lrow
 CLC
 ADC #4
 STA YC
 LDX #7
.lis1
 LDA sbuf+5,Y
 JSR upper
 CMP #' '
 BCC lis2
 CMP #'{'
 BCS lis2
 JSR CHPR
.lis2
 INY
 DEX
 BNE lis1
 INC lrow
 LDA lrow
 CMP #17
 BNE lis9
 STX lrow
 LDA lcol
 CLC
 ADC #10
 STA lcol
 RTS

.upper

 CMP #'a'               \ Convert to capital letters, however they're stored
 BCC upp1
 CMP #'z'+1
 BCC upp2
 CMP #$C1
 BCC upp1
 CMP #$DB
 BCS upp1
 AND #%01111111
.upp1
 RTS
.upp2
 AND #%01011111
 RTS

\ ------------------------------------------------------------------------------
\ Read sector X of track A into sbuf, and write it back. These are the 1581's tracks
\ (1 to 80) and sectors (0 to 39, 256 bytes each). On the disk itself there are 10
\ sectors of 512 bytes on each side
\ ------------------------------------------------------------------------------

.rdsec

 CMP lt                 \ We may have it already
 BNE rds1
 CPX ls
 BNE rds1
 RTS
.rds1
 STA lt
 STX ls
 SEC
 SBC #1
 CMP #80
 BCS rdsbad
 STA ptrack
 CPX #40
 BCS rdsbad
 TXA
 LDX #0
 CMP #20
 BCC rds2
 SBC #20
 INX
.rds2
 STX pside
 LSR A
 TAX
 LDA #0
 ADC #$6C               \ The buffer is at $FFD6C00
 STA dp+1
 INX
 STX psect
 LDA #0
 STA dp
 LDA #$FD
 STA dp+2
 LDA #$0F
 STA dp+3
 LDA #6                 \ If there are errors, try six times
 STA tries
 JSR REUIN
.rds3
 JSR setpos
 LDA #$40
 STA $D081
 JSR fwait
 BCS rds7
 LDA $D082
 AND #%00011000
 BEQ rds5
 LDA headinv            \ On a real disk, we may have the wrong side
 EOR #%00001000
 STA headinv
 DEC tries
 BNE rds3
.rds7
 JSR REUOUT
.rdsbad
 LDA emsg
 JMP fail
.rds5
 ZLOAD 0
 LDY #0
.rds6
 FARLDA dp
 STA sbuf,Y
 ZINC
 INY
 BNE rds6
 JMP REUOUT

.wrsec

 JSR REUIN              \ The other half of the sector is still in the buffer
 ZLOAD 0
 LDY #0
.wrs1
 LDA sbuf,Y
 FARSTA dp
 ZINC
 INY
 BNE wrs1
 JSR setpos
 LDA #$84
 STA $D081
 JSR fwait
 BCS wrs2
 LDA $D082
 AND #%00011000
 BNE wrs2
 JMP REUOUT
.wrs2
 JSR REUOUT
 JMP rdsbad

.setpos

 LDA pside
 ASL A
 ASL A
 ASL A
 EOR headinv
 ORA #%01100000
 STA $D080
 JSR fwait
 LDA ptrack
 STA $D084
 LDA psect
 STA $D085
 LDA pside
 STA $D086
 RTS

.fwait

 LDX #20                \ Wait for the controller to finish, or for about 3 seconds.
.fwa1
 DEX                    \ The C flag is set if it didn't finish
 BNE fwa1
 LDX #0                 \ X counts half-screens
.fwa2
 LDA $D011
 AND #%10000000
 STA fras
.fwa3
 BIT $D082
 BPL fwa4
 LDA $D011
 AND #%10000000
 CMP fras
 BEQ fwa3
 INX
 BNE fwa2
 SEC
 RTS
.fwa4
 CLC
 RTS

.dbits   EQUB 1, 2, 4, 8, 16, 32, 64, 128
.headinv EQUB %00001000
.dfn     EQUB 0         \ What we are doing
.dsp     EQUB 0
.emsg    EQUB 0         \ The message if a sector can't be read
.lt      EQUB 0         \ The sector that's in sbuf
.ls      EQUB 0
.ptrack  EQUB 0         \ And where that is on the disk
.pside   EQUB 0
.psect   EQUB 0
.tries   EQUB 0
.fras    EQUB 0
.dleft   EQUB 0
.dt      EQUB 0         \ The directory sector we are looking at
.ds      EQUB 0
.slot    EQUB 0
.freet   EQUB 0
.frees   EQUB 0
.freeo   EQUB 0
.ft      EQUB 0
.fs      EQUB 0
.ftype   EQUB 0
.fsize   EQUW 0
.as      EQUB 0
.aidx    EQUB 0
.listed  EQUB 0
.lrow    EQUB 0
.lcol    EQUB 0
.fname   SKIP 16

 ALIGN 256

.messages

.mnodisk EQUS "No Disk In The Drive", 0
.mformat EQUS "Not A 1581 Disk", 0
.merror  EQUS "Disk Error", 0
.mfound  EQUS "No Commander Of That Name", 0
.mbad    EQUS "Illegal Elite File", 0
.mprot   EQUS "Disk Is Write Protected", 0
.minuse  EQUS "Name Already In Use", 0
.mfull   EQUS "Disk Full", 0
.mnone   EQUS "No Commanders On This Disk", 0
.mtitle  EQUS "DISK CATALOGUE", 0
.msaved  EQUS "Commander Saved", 0

 ASSERT P% <= messages + $100
 ALIGN 256

.sbuf    SKIP 256
