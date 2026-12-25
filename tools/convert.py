#!/usr/bin/env python3
"""Turn Mark Moxon's documented source for Commodore 64 Elite into the MEGA65 version.

    python convert.py ORIGINAL OUTPUT

ORIGINAL is a clone of https://github.com/markmoxon/elite-source-code-commodore-64 and isn't changed. The converted source
goes in OUTPUT/1-source-files/main-sources. build.py runs this for you.

It works by finding instructions or labels in the original, and replacing them or adding to them. New code is in the mega65
folder. Where that has a line that says "@original 100-120", it's filled in with those lines of the original's
elite-source.asm. If something can't be found then this stops, so nothing goes missing without you knowing.
"""
import hashlib, os, re, sys

UPSTREAM = "99b5ec798741dfbb18df84e4a5877471ca25a0ec"
HASHES = {
    "elite-source.asm": "21ddcb2d0bc201f1560e587b2bfc3473d4b3cfde55073aa10f1300cc41e9221a",
    "elite-data.asm": "5d2f615805310ebd94ae969dad9e06c37642231f92ba9728be5282cf94e40154",
    "elite-loader.asm": "3c010de3d2e630848f2539900e0f2149bd659b517f22339aac0987914843157b",
}
HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE, OUTPUT = sys.argv[1:3]
M = "1-source-files/main-sources/"


def original(name):
    with open(os.path.join(SOURCE, M, name), encoding="latin1") as f:
        text = f.read()
    if hashlib.sha256(text.encode("latin1")).hexdigest() != HASHES[name]:
        sys.exit("%s isn't the version that this was made for. In your copy of the original, run:\n    git checkout %s" % (name, UPSTREAM))
    return text


def save(name, text):
    with open(os.path.join(OUTPUT, M, name), "w", encoding="latin1") as f:
        f.write(text)


src = original("elite-source.asm")
LINES = src.split("\n")


def F(name):
    """A file of new code, with the parts of the original that it asks for"""
    with open(os.path.join(HERE, "..", "mega65", name), encoding="utf-8") as f:
        text = f.read()
    return re.sub(r"^@original (\d+)-(\d+)$", lambda m: "\n".join(LINES[int(m[1]) - 1:int(m[2])]), text, flags=re.M)


def quiet(l, first):
    """The original has some bytes that aren't used, and are whatever was in memory at the time. Leave a gap instead, as it packs better"""
    assert l.count(first) == 1
    i = l.rindex("\n", 0, l.index(first)) + 1
    j, n = i, 0
    while re.match(r" EQUB \$", l[j:]):
        e = l.index("\n", j)
        n += len(re.findall(r"\$[0-9A-F]{2}", l[j:e].split(";")[0]))
        j = e + 1
    return l[:i] + " SKIP %d                \\ These bytes are unused\n" % n + l[j:]


def line_at(lab,start=0):
    m=re.compile(r'^\.'+re.escape(lab)+r'[ \t]*$',re.M).search(src,start)
    assert m,lab
    return m.start()
def header_before(pos):
    "start of the ;*** header block preceding a label"
    h=src.rfind('; ****',0,pos); 
    # two star lines per header: go to first
    k=src.rfind('; ****',0,h) 
    k2=src.rfind('; Name'if 0 else ';       Name:',0,pos)
    st=src.rfind('; ****',0,k2); return st
def replace_range(a,b,new):
    global src
    src=src[:a]+new+src[b:]
def sub(old,new,count=1,after=None):
    """replace an instruction sequence, ignoring comments/blank lines between instructions"""
    global src
    pat=r'[^\n]*\n(?:[ \t]*(?:\\|;)[^\n]*\n|[ \t]*\n)*'.join(r'[ \t]*'+re.escape(l.strip()).replace(r'\ ',r'[ \t]+')+r'(?=[ \t\n\\])' for l in old.strip('\n').split('\n'))
    st=line_at(after) if after else 0
    m=re.compile(r'^'+pat+r'[^\n]*\n',re.M).search(src,st)
    assert m,(old,after)
    src=src[:m.start()]+new.strip('\n')+'\n'+src[m.end():]
# ---- equates -------------------------------------------------------------
sub(" LS% = $FFC0",r"""
 LS% = $FFC0            \ The start of the descending ship line heap


 FRAMECAP = _FRAMECAP   \ The minimum number of screen refreshes for each frame of
                        \ the space view (2 = no faster than 25 frames a second)

 BODY% = $D340          \ The buffer for the current ship's unpacked blueprint
 BODYL% = 624
 BVX  = BODY%           \ Vertices: x, y, z, signs and visibility, four faces
 BVY  = BVX + 40
 BVZ  = BVY + 40
 BVFL = BVZ + 40
 BVF1 = BVFL + 40
 BVF2 = BVF1 + 40
 BVF3 = BVF2 + 40
 BVF4 = BVF3 + 40
 BEVA = BVF4 + 40       \ Edges: visibility, two faces, two vertices
 BEF1 = BEVA + 48
 BEF2 = BEF1 + 48
 BEA  = BEF2 + 48
 BEB  = BEA + 48
 BFFL = BEB + 48        \ Faces: signs and visibility, x, y, z
 BFFX = BFFL + 16
 BFFY = BFFX + 16
 BFFZ = BFFY + 16

 HI1% = $D5B0           \ Code that lives under the I/O registers
 HI1E% = $DA00
""")
m=re.compile(r'^ PRINT "ZP workspace',re.M).search(src)
src=src[:m.start()]+r"""
.DRAWP

 SKIP 1                 \ EOR value for turning $40xx screen addresses into the
                        \ address in the buffer we are drawing in

.DBF

 SKIP 1                 \ Bit 7 is set if double-buffering is on, and bit 6 is
                        \ set until the first thing in a frame gets drawn

.VLX

 SKIP 1                 \ The last vertex that was processed by LL9

.VLY

 SKIP 1

.VLZ

 SKIP 1

.PRODS

 SKIP 9                 \ That vertex multiplied by the rotation matrix

.LLO

 SKIP 1                 \ Logarithm of the coordinate being multiplied

.LHI

 SKIP 1

.VS1

 SKIP 1                 \ Signs of the current vertex

.VS2

 SKIP 1

.VS3

 SKIP 1

.VN

 SKIP 1                 \ Number of the current vertex

.SCLR1

.NREC

 SKIP 1                 \ Counters for working out how long the original would have
                        \ taken: number of ships and planets moved
.NFAR

 SKIP 1                 \ Number of ships in front of us

.NNEAR

 SKIP 1                 \ Number close enough to see as more than a dot

.NEXPL

 SKIP 1                 \ Number of explosions

.NSUN

 SKIP 1                 \ Number of suns

.NLN

 SKIP 1                 \ Number of lines

.PXL

 SKIP 2                 \ Number of pixels in the lines

.SCLR2

.RECPG

 SKIP 1                 \ Page in the REU for the record of the current ship

.PARP

 SKIP 1                 \ $20 or $30, alternating each trip round the main loop

.BG

 SKIP 2                 \ When we started drawing this frame

.BGT

 SKIP 1

.DUE

 SKIP 2                 \ When the frame that is waiting in the REU is due

.RM

 SKIP 2                 \ Time it takes to draw an extra frame

.LNF

 SKIP 1                 \ Number of frames that we drew last time

.NODRAW

 SKIP 1                 \ Non-zero if we are working out what happens next without
                        \ drawing it
.FP

 SKIP 4                 \ 32-bit pointer to screen memory

.PCOL

 SKIP 1                 \ The colour to draw in

"""+src[m.start():]
# ---- log tables: log(0) = 0 so that zero needs no special case --------------
def firstbyte(lab):
    global src
    p=line_at(lab); m=re.compile(r'EQUB [^\n]*',re.M).search(src,p); return p,m
for lab,v in(('log','$06'),('logL','$AE')):
    p=line_at(lab); i=src.index('EQUB '+v,p); assert i-p<400
    src=src[:i]+"EQUB $00               \\ This is "+v+" in the original, but the REU version relies on\n                        \\ it being zero, so multiplying by zero needs no check"+src[i+len('EQUB '+v):]
# ---- lines ------------------------------------------------------------------
a=header_before(line_at('LIJT1')); b=header_before(line_at('HLOIN'))
replace_range(a,b,F('loin.asm')+'\n')
sub(" LDA ylookuph,Y\n STA SC+1"," LDA ylookuph,Y\n EOR DRAWP\n STA SC+1",after='HL5')
sub(" LDA ylookuph,Y\n ADC #0\n STA SC+1"," LDA ylookuph,Y\n ADC #0\n EOR DRAWP\n STA SC+1",after='PIXEL')
# ---- ships ------------------------------------------------------------------
a=line_at('LL17'); 
a=src.rfind('\n',0,a)+1
b=header_before(line_at('LL145'))
replace_range(a,b,F('ll9.asm')+'\n')
p=line_at('EE28'); p=src.index('\n',p)+1; src=src[:p]+"\n JSR NEARCHK            \\ Stations are different when we're close to them\n"+src[p:]
p=line_at('LL80',line_at('LL145')); a=header_before(p); b=header_before(line_at('LL155',p))
replace_range(a,b,'')
sub(" JMP LL81+2"," JMP LL81B",after='SHPPT')
sub(" STA XX1+31\n JMP LL155",r"""
 STA XX1+31
 BIT DBF                \ If we are double-buffered then the ship has already gone
 BMI P%+5
 JMP LL155
""",after='EE51')
# ---- explosions, stardust, planets, suns: no erasing when double-buffered ----
sub(" JSR PTCLS"," JSR PTCLSE",after='DOEXP')
p=header_before(line_at('PTCLS2')) if False else line_at('DOEXP'); src=src[:p]+""".PTCLSE

 BIT DBF                \\ Erase the old cloud, unless we are double-buffered
 BMI PTCLSR
 JMP PTCLS

.PTCLSR

 RTS

"""+src[p:]
sub(" TXA\n STA SYL,Y"," TXA\n STA SYL,Y\n BIT DBF                \\ Only erase the old particle if we are single-buffered\n BMI PX4",after='PIX1')
sub(" LDY LSX2\n BNE WP1"," LDY LSX2\n BNE WP1\n BIT DBF                \\ No need to erase the planet if we are double-buffered\n BMI WP1",after='WPLS2')
# ---- lasers -------------------------------------------------------------------
p=line_at('LASLI'); e=src.index('\n',src.index(' JMP LL30',p))+1
src=src[:p]+F('lasli.asm')+src[e:]
sub(" JSR NOISE","\n STY LTYPE              \\ LASDR makes the noise",after='custard')
# ---- leave out the noise that the original has in the line heaps, as it doesn't pack
for h in ('LSX2','LSY2'):
    p=line_at(h); a=src.index('IF _MATCH_ORIGINAL_BINARIES',p); assert a-p<200; src=src[:a]+'IF FALSE'+src[a+27:]
# ---- frame start and end --------------------------------------------------------

sub(" JMP STARS"," JSR STARS              \\ Draw the stardust and show the finished frame\n JMP ENDF",after="MA66")
# ---- screen setup ---------------------------------------------------------------
p=line_at('TTX66K'); e=src.index('\n',p)+1; src=src[:e]+"\n JSR DBOFF              \\ Go back to a single screen buffer\n"+src[e:]
sub(" LDX #8\n LDA #LO(DSTORE%)\n STA V\n LDA #HI(DSTORE%)\n STA V+1\n LDA #LO(DLOC%)\n STA SC\n LDA #HI(DLOC%)\n STA SC+1\n JSR mvblockK\n LDY #$C0\n LDX #1\n JSR mvbllop"," JSR GETDIALS           \\ Fetch the dashboard from the REU",after='wantdials')
sub(" LDA #$FF\n STA DFLAG\n RTS",r"""
 LDA #$FF
 STA DFLAG
 LDA QQ11               \ If this is the space view, start double-buffering
 BNE nodb
 JMP DBON

.nodb

 RTS
""",after='nearlyxmas')
sub(" LDA (P+1),Y\n EOR (SC),Y",r"""
 LDA (P+1),Y
 EOR (SC),Y
""",after='RRL1')
sub(" LDY #7",r"""
 BIT DBF                \ If we are double-buffered then print into the background
 BPL P%+5               \ layer
 JMP BGCHAR
 LDY #7
""",after='RR2')
p=line_at('HFS1'); e=src.index('\n',p)+1; src=src[:e]+"\n JMP HFSM65             \\ Draw the tunnel our own way\n"+src[e:]
p=line_at('HFL5'); a=src.rindex('JMP HFSM65',0,p); a=src.index('\n',a)+1; e=src.index('; ****',line_at('HF8')); src=src[:a]+'\n'+src[e:]     # so we don't need the original's
sub(" JSR HFS1","\n                        \\ LAUN has already done the whole of the tunnel",after='TT110')
sub(' JSR LL9',' JSR ESCDRAW',after='ESL1')
sub(" LDA #%100\n JMP SETL1",r"""
 LDA #%100
 JSR SETL1
 LDA $67F8              \ Copy the sight's sprite pointer for the second buffer
 SEC
 SBC #$38
 STA $DFF8
 RTS
""",after='SIG3')
# ---- interrupts -------------------------------------------------------------------
sub(" PHA\n LDA l1\n AND #%11111000\n ORA #%00000101\n STA l1",r"""
 PHA                    \ Page in the I/O registers. This is quicker than the
 LDA #%00110101         \ original code, to make time for switching VIC banks
 STA l1
""",after='COMIRQ1')
sub(" LDA VIC+$19\n ORA #%10000000\n STA VIC+$19\n TXA\n PHA\n LDX RASTCT\n LDA zebop,X\n STA VIC+$18\n LDA moonflower,X\n STA VIC+$16",r"""
 TXA
 PHA
 LDX RASTCT
 LDA #$FF               \ Acknowledge the interrupt (ASL doesn't on a MEGA65)
 STA VIC+$19
 BIT DBF                \ The space view doesn't need the screen modes changing
 BMI rasset
""",after='iansint')
sub(" LDA l1\n AND #%11111000\n ORA L1M\n STA l1","""
 LDA L1M                \\ This is shorter than the original, to keep the code below
 ORA #%00110000         \\ within reach of a branch
 STA l1
""",after='COMIRQ3')
sub(" STA RASTCT\n BNE COMIRQ3\n TYA\n PHA"," STA RASTCT\n BNE COMIRQ3\n TYA\n PHA\n JSR LASND              \\ The sound of our lasers\n JSR SHOWIRQ            \\ Show the next frame if it is due",after='iansint')
sub(" EQUB 51 + 143\n EQUB 51",r"""
 EQUB 51 + 143
 EQUB 20                \ The original value is 51, but we need to switch banks
                        \ before the screen starts
""",after='shango')
# ---- start-up ----------------------------------------------------------------------
sub(" LDX #(MUSILLY-COMC)",r"""
 JSR DBOFF              \ Start with double-buffering off

 LDX #(MUSILLY-COMC)
""",after='BEGIN')
# ---- new code block -----------------------------------------------------------------
m=re.compile(r'^\.F%[ \t]*$',re.M).search(src)
src=src[:m.start()]+F('infra.asm')+F('extra.asm')+F('near.asm')+'\n'+src[m.start():]
m=re.compile(r'^ SAVE "3-assembled-output/ELTK.bin"[^\n]*\n',re.M).search(src)
src=src[:m.end()]+"""
\\ ******************************************************************************
\\
\\ Code that lives in the RAM at $D000 that used to contain the ship blueprints
\\
\\ ******************************************************************************

 ORG HI1%

"""+F('loin_hi.asm')+F('hi1.asm')+'\n@MVT1@\n'+"""
 ASSERT P% <= HI1E%
 PRINT "HI1 ends at ", ~P%, " limit ", ~HI1E%
 SAVE "3-assembled-output/HI1.bin", HI1%, P%, HI1%

"""+F('core.asm')+"""
 PRINT "CORE ends at ", ~P%
 SAVE "3-assembled-output/CORE.bin", $0328, P%, $0328

 ORG $E000

"""+F('e000.asm')+F('tcalc.asm')+F('mid.asm')+F('near2.asm')+"""
 PRINT "E000 ends at ", ~P%, " limit f700"
 ASSERT P% <= $F700
 SAVE "3-assembled-output/E000.bin", $E000, P%, $E000

 ORG $DEF0
"""+F('hi3.asm')+"""
 ASSERT P% <= $DFF8     \\ The sprite pointers for the second buffer are here
 SAVE "3-assembled-output/HI3.bin", $DEF0, P%, $DEF0

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

@COLD@
"""+F('cold.asm')+"""
 ASSERT P% <= SMOOTHA+$700
 SAVE "3-assembled-output/OVL2.bin", SMOOTHA, SMOOTHA+$700, SMOOTHA

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

"""+F('tunnel.asm')+F('laser.asm')+"""
 PRINT "TUNNEL ends at ", ~P%, " limit ", ~(SMOOTHA+$700)
 ASSERT P% <= SMOOTHA+$700
 SAVE "3-assembled-output/OVL3.bin", SMOOTHA, P%, SMOOTHA

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

"""+F('disk.asm')+"""
 PRINT "DISK ends at ", ~P%, " limit ", ~(SMOOTHA+$700)
 ASSERT P% <= SMOOTHA+$700
 SAVE "3-assembled-output/OVL4.bin", SMOOTHA, P%, SMOOTHA

 ORG $4000

"""+F('shade.asm')+F('texture.asm')+"""
.SHEND
 PRINT "SHADE ends at ", ~P%, " limit 4E00"
 ASSERT P% <= $4E00
 SAVE "3-assembled-output/OVL5.bin", $4000, P%, $4000

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

"""+F('near3.asm')+"""
 PRINT "NEAR ends at ", ~P%, " limit ", ~NVEC
 ASSERT P% <= NVEC
 SAVE "3-assembled-output/OVL6.bin", SMOOTHA, P%, SMOOTHA

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

"""+F('planet.asm')+"""
 PRINT "PLANET ends at ", ~P%, " limit ", ~(SMOOTHA+$700)
 ASSERT P% <= SMOOTHA+$700
 SAVE "3-assembled-output/OVL7.bin", SMOOTHA, P%, SMOOTHA

 CLEAR SMOOTHA, SMOOTHA+$700
 ORG SMOOTHA

"""+F('planet2.asm')+"""
 PRINT "PLANET2 ends at ", ~P%, " limit ", ~(SMOOTHA+$700)
 ASSERT P% <= SMOOTHA+$700
 SAVE "3-assembled-output/OVL8.bin", SMOOTHA, P%, SMOOTHA
"""+src[m.end():]
sub(" JSR LL9"," JSR RECSHIP",after='MA8')
SM=1
p=line_at('TT219'); src=src[:p]+".SMOOTHA                \\ SMOOTH gets swapped with the code from here on\n\n"+src[p:]
p=line_at('LL10'); e=src.index('\n',p)+1; src=src[:e]+"\n INC NFAR               \\ Count ships for TCALC\n"+src[e:]
p=line_at('LSO'); e=src.index('\n',src.index('SKIP 200',p))+1; src=src[:e]+"\n RTYP = LSO+190         \\ The types of the ships that have been drawn, for SMOOTH\n PSX = LSO+200          \\ Where the stardust used to be (this is BUF, which is only used\n                        \\ when docked)\n PV = LSO               \\ Where the current ship used to be (for ships that MORPH\n                        \\ can't draw)\n OX3 = LSO              \\ Where the current ship's corners used to be\n RSLT = LSO+180         \\ Their slots, with bit 7 set if MORPH can draw them\n HEAPOK = LSO+169       \\ Zero if a ship has been removed since the last frame\n LASTN = LSO+170        \\ The types of the ships in each slot that MORPH knows about\n\n"+src[e:]
src=re.sub(r'^ ASSERT F% < \$CE00[^\n]*',' ASSERT F% <= $CE00     \\\\ Make sure that CODE2 fits',src,flags=re.M)
src=src.replace(' ASSERT F% <= $CE00 ',' PRINT "F% = ", ~F%\n ASSERT F% <= $CE00 ')

# ---- music: both tunes live in the REU, and the one we need is fetched into a buffer
sub(" LDA #LO(THEME-1)\n LDX #HI(THEME-1)\n BNE startat2"," LDY #$D0               \\ The title music is in bank 0 at $D000\n BNE startat2",after='startat')
sub(" LDA #LO(musicstart)\n LDX #HI(musicstart)"," LDY #$C0               \\ The docking music is in bank 0 at $C000",after='startbd')
sub(" STA value5\n STX value5+1"," STY musreq",after='startat2')
sub(" LDA #%101"," JSR GETMUS             \\ Fetch the tune from the REU\n LDA #%101",after='april16')
sub(" LDA value5"," LDA #LO(musicstart)",after='BDloop2')
sub(" LDA value5+1"," LDA #HI(musicstart)",after='BDloop2')
i=src.index('INCBIN',line_at('musicstart')); i=src.rindex('IF _GMA_RELEASE',0,i)
j=line_at('F%')
j=header_before(j) if False else j
k=src.index('INCBIN "1-source-files/music/gma/C.THEME.bin"'); k=src.index('ENDIF',k); k=src.index('\n',k)+1
src=src[:i]+"""
 SKIP 2935              \\ Buffer for the current tune, which is fetched from the
                        \\ REU by GETMUS

"""+src[k:]
# ---- multiplication tables ------------------------------------------------------------
sub(" HI1E% = $DA00",r"""
 HI1E% = $D800

 ATL = $D800            \ Table for multiplying by ALP1, low bytes then high bytes
 ATH = $D900
 BTL = $F700            \ Table for multiplying by BET1
 BTH = $F800
""")
def cut(lab,nxt):
    global src
    p=line_at(lab); a=header_before(p); b=header_before(line_at(nxt,p)); src=src[:a]+src[b:]
cut('MLS2','SQUA')
def cutname(nm):
    global src
    k=re.compile(r'^;       Name: '+re.escape(nm)+r'[ \t]*$',re.M).search(src).start(); a=src.rindex('; ****',0,k)
    k2=src.index(';       Name:',k+20); b=src.rindex('; ****',0,k2); src=src[:a]+src[b:]; return a
a=cutname('MVS5'); src=src[:a]+F('mathlo.asm')+'\n'+src[a:]
cutname('MVS4')
i=line_at('MVEIT')
sub(" LDX ALP1\n LDA INWK\n EOR #%11111111\n STA P\n LDA INWK+1\n JSR MLTU2-2\n STA P+2"," MLT INWK, INWK+1, ATL, ATH",after='MVEIT')
sub(" LDA P+1\n STA K2+1\n EOR #%11111111\n STA P\n LDA P+2\n STA K2+2\n LDX BET1\n JSR MLTU2-2\n STA P+2"," LDA P+1\n STA K2+1\n LDA P+2\n STA K2+2\n MLT K2+1, K2+2, BTL, BTH",after='MVEIT')
sub(" LDA P+1\n STA INWK+6\n EOR #%11111111\n STA P\n LDA P+2\n STA INWK+7\n JSR MLTU2\n STA P+2"," LDA P+1\n STA INWK+6\n LDA P+2\n STA INWK+7\n MLT INWK+6, INWK+7, BTL, BTH",after='MVEIT')
sub(" LDX ALP1\n LDA INWK+3\n EOR #$FF\n STA P\n LDA INWK+4\n JSR MLTU2-2\n STA P+2"," MLT INWK+3, INWK+4, ATL, ATH",after='MVEIT')
sub(" LDX TYPE"," JSR ABTAB              \\ Make sure we have the right multiplication tables\n\n LDX TYPE",after='MV3')
for lab in('STARS1','STARS6'):
    sub(" LDX BET1",'',after=lab); sub(" JSR MULTS-2"," JSR MLSB",after=lab)
sub(" LDX BET1",'',after='STL2'); sub(" JSR MULTS-2"," JSR MLSB",after='STL2')
sub(" LDX BET1",'',after='STL2'); sub(" JSR MULTS-2"," JSR MLSB",after='STL2')
sub(" LDX ALP1",'',after='STL2'); sub(" JSR MULTS-2"," JSR MLS1",after='STL2')
sub(" LDX VIEW"," JSR ABTAB              \\ Make sure we have the right multiplication tables\n JSR BEGF               \\ Start a new frame, if we haven't done so already\n LDX VIEW",after='STARS')
p=line_at('LL9'); e=src.index('\n',p)+1; src=src[:e]+"\n JSR BEGF               \\ Start a new frame, if we haven't done so already\n"+src[e:]
# ---- copying ship data
sub(" LDY #NI%-1"," JSR GETINF             \\ Copy the ship's data block to INWK",after='MAL1')
i=line_at('MAL2'); j=src.index('BPL MAL2',i); j=src.index('\n',j)+1; src=src[:i]+src[j:]
sub(" LDY #NI%-1"," JSR PUTINF             \\ Copy the updated data back to K%",after='MA21')
i=line_at('MAL3'); j=src.index('BPL MAL3',i); j=src.index('\n',j)+1; src=src[:i]+src[j:]

# ---- sun
for i in range(1,5): a=cutname('SUN (Part %d of 4)'%i)
src=src[:a]+F('sun.asm')+src[a:]
cutname('HLOIN2')
p=line_at('WPLS'); q=src.rindex('; ****',0,src.index(';       Name: EDGES',p))
src=src[:p]+""".WPLS

 LDA #$FF               \\ There is no need to erase the old sun when we are using
 STA LSX                \\ two screen buffers, so just mark it as gone
 RTS

"""+src[q:]
sub(" JSR JAMESON",r"""
 LDA #$FF               \ Default to disk rather than tape in the save menu
 STA DISK

 JSR JAMESON
""",after='BEGIN')

# ---- C128 2 MHz mode
sub(" LDA shango,X\n STA VIC+$12","\n.rasset\n\n LDA shango,X           \\ On a C128, SPDINIT replaces these two instructions\n STA VIC+$12",after='iansint')
sub(" LDA #0\n STA VIC+$1A"," LDA #0\n STA VIC+$1A\n JSR SPDRST",after='KERNALSETUP')
sub(" CLI\n RTS"," JSR SPDINIT            \\ Set up 2 MHz mode if this is a C128\n CLI\n RTS",after='COLD')
a=header_before(line_at('COLD')); b=line_at('NMIpissoff'); COLD=src[a:b]   # only used once, so it lives in the REU
src=src[:a]+src[b:]; src=src.replace('@COLD@',COLD)
sub(" JSR COLD"," LDY #$84               \\ This is kept out of the way, as we only need it once. Save what\n LDA #%10010000         \\ is where it goes, run it, and put that back\n JSR OVMOVE\n LDY #$8B\n LDA #%10010001\n JSR OVMOVE\n JSR COLD\n LDY #$84\n JSR OVGET")
sub(" STX XX4"," STX XX4\n LDX #10                \\ Ships are about to change slots, so MORPH can't use what it\n LDA #0                 \\ knows about them\n\n.ksh1\n\n STA HEAPOK,X\n DEX\n BPL ksh1",after='KILLSHP')
a=header_before(line_at('MVT1')); b=header_before(line_at('MV40')); MVT1=src[a:b]   # moved under the I/O registers
src=src[:a]+src[b:]; src=src.replace('@MVT1@',MVT1)
sub(" JSR BEGF"," JSR BEGL9",after='LL9')
p=line_at('PIXEL'); e=src.index('\n',p)+1; src=src[:e]+"\n BIT DBF\n BPL P%+5\n JMP M65PIX\n"+src[e:]
p=line_at('HLOIN'); e=src.index('\n',p)+1; src=src[:e]+"\n BIT DBF\n BPL P%+5\n JMP M65HL\n"+src[e:]
p=line_at('TLL2'); k=src.index(' JSR LL9',p); e=src.index('\n',k)+1; src=src[:e]+" JSR TSHOW\n"+src[e:]
p=line_at('nearlyxmas'); k=src.index(' BNE nodb',p); src=src[:k]+" BEQ P%+6               \\ The title screen is number 13\n CMP #13\n"+src[k:]
sub(' JSR TIDY',' JSR TIDYF',after='MVEIT')
p=line_at('LL74'); p=src.index(' STA XX20\n',p)+10; src=src[:p]+" JSR SOLID              \\ Fill in its faces, and see if it hides any stars\n"+src[p:]
i=line_at('SOS1'); i=src.index(' LDA #127',i); j=src.index(' LDA tek',i)
src=src[:i]+'''\\ The original makes the planet tumble. Here it stays the way up that it starts, with its
\\ north pole (roofv) leaning over to one side a bit, and PLANETTEX turns it slowly

 LDA INWK+8             \\ When we're launching, our ship rolls by nearly half a turn before
 LSR A                  \\ it settles down, so start with the planet upside down
 BNE P%+4
 LDA #%10000000
 AND #%10000000
 ORA #$5B
 STA INWK+18
 STA INWK+22
 LDA #$1E
 STA INWK+24
 ORA #%10000000
 STA INWK+16
 LDA #0
 STA INWK+29
 STA INWK+30

'''+src[j:]
p=line_at('PL9'); p=src.index('\n',p)+1; src=src[:p]+"\n LDA NODRAW             \\ Draw it properly, unless we're just working out what the original\n BNE P%+5               \\ would have done\n JMP DRAWPLANET\n"+src[p:]
p=line_at('PLANET'); p=src.index('\n.PL82\n',p)+7; src=src[:p]+"\n JSR STARCIRC\n"+src[p:]
p=line_at('DVID3B'); p=src.index('\n',p)+1; src=src[:p]+"\n BIT DBF                \\ Use the hardware divider for the full-colour view\n BPL P%+5\n JMP DIVHW\n"+src[p:]
p=line_at('rasset'); e=src.index(' STA VIC+$12\n',p)
src=src[:e]+""" BIT DBF                \\ In the full-colour view, have both interrupts just below the
 BPL P%+5               \\ middle of the screen, away from the big memory copies: if one
 LDA shangofc,X         \\ of those is happening when an interrupt is due, Xemu loses it
"""+src[e:]
p=line_at('shango'); p=src.index('EQUB 20',p); p=src.index('\n; ***',p); src=src[:p]+"\n.shangofc\n\n EQUB 51 + 143\n EQUB 51 + 160\n"+src[p:]
for r in('BRL1','BRL2','PAL1','PAS1'): sub(' JSR LL9',' JSR LL9T',after=r)
sub(' JSR DET1',' LDA #6                 \\ The original means to do this, but DET1 does nothing\n NOP',after='DEATH')
# Loading and saving, without the KERNAL (see DSKMAIN)
p=line_at('SVE'); e=src.index('\n.feb10',p); b=src[p:e]
b,n=re.subn(r' BEQ feb10( +); Option 3.*','',b); 
assert '\n BEQ feb10' in b
b=b.replace('\n BEQ feb10','\n BEQ cata1',1); src=src[:p]+b+src[e:]
p=src.index('\n.feb10',p); e=src.index('\n.loading',p)
src=src[:p]+"""
.cata1

 JSR MT9                \\ Option 3 lists the commanders on the disk
 JSR NLIN4
 LDA #2
 JSR DISKOP
 JMP tapeerror
"""+src[e:]
p=line_at('loading'); e=src.index('\n.jan2186',p); b=src[p:e]
b=re.sub(r'\n JSR LOD\b.*',"""
 LDA #0                 \\\\ Load the commander file
 JSR DISKOP
 BCS tapeerror""",b,count=1); assert 'DISKOP' in b; src=src[:p]+b+src[e:]
p=line_at('SV1',p); a=src.index('\n JSR KERNALSETUP',p); e=src.index('\n JSR DFAULT',a)
src=src[:a]+"""
 LDA #1                 \\ Save the commander file
 JSR DISKOP
 BCS tapeerror
"""+src[e:]
a=src.index('\n.saveerror',a); e=src.index('\n.thislong',a); src=src[:a]+'\n'+src[e:]
a=src.index('\n.KERNALSETUP',a); e=src.index('\n.backtonormal',a)
src=src[:a]+"""
.DISKOP

 PHA                    \\ The code for this is kept in attic RAM, like TUNNEL
 LDY #$93
 JSR OVGET
 PLA
 JSR DSKMAIN
 PHP
 LDY #$84
 JSR OVGET
 PLP
 RTS

"""+src[e:]
p=line_at('tapeerror',a); a=src.index('\n LDA #255',p); e=src.index('\n JSR t ',a); src=src[:a]+'\n'+src[e:]
# The third option in the menu used to be to change between disk and tape
D=original('elite-data.asm')
def dsub(a,b):
    global D
    assert D.count(a)==1,(a,D.count(a)); D=D.replace(a,b)
dsub(""" ECHR '3'
 ECHR '.'
 ECHR ' '
 ECHR 'C'
 ECHR 'H'
 ETWO 'A', 'N'
 ETWO 'G', 'E'
 ETOK 201
 EJMP 31
"""," ECHR '3'\n ECHR '.'\n ECHR ' '\n ECHR 'C'\n ETWO 'A', 'T'\n ETWO 'A', 'L'\n ECHR 'O'\n ECHR 'G'\n ECHR 'U'\n ECHR 'E'\n")
dsub(""" ECHR 'T'               ; Token 3:      "TAPE"
 ECHR 'A'               ;
 ECHR 'P'               ; Encoded as:   "TAPE"
 ECHR 'E'
"""," ECHR 'T'               ; Token 3:      This isn't used any more, but it has to be\n ECHR 'A'               ;               this long\n ECHR 'P'\n")
# The splinter's faces were in the wrong place, and they were someone else's
dsub(" EQUB LO(SHIP_SPLINTER_FACES - SHIP_SPLINTER) + 24 ; Faces"," EQUB LO(SHIP_SPLINTER_FACES - SHIP_SPLINTER)     ; Faces")
i=D.index('.SHIP_SPLINTER\n'); j=D.index('.SHIP_SHUTTLE\n'); b=D[i:j]
b=b.replace(" EQUB 5                 ; Normals are scaled by    = 2^5 = 32"," EQUB 0                 ; Normals are scaled by    = 2^0 = 1")
k=b.index(' FACE  '); l=b.index('\n\n',k); b=b[:k]+"\n".join(" FACE %8d, %8d, %8d,         31      ; Face %d"%(*f,n) for n,f in enumerate([(6,0,-5),(3,-1,6),(-6,3,-1),(0,-2,-3)]))+b[l:]
D=D[:i]+b+D[j:]
src=quiet(src,'EQUB $A9, $05, $20, $7F, $82')
save('elite-data.asm',D)
save('elite-source.asm',src)

# ---- the loader ---------------------------------------------------------------
l=original('elite-loader.asm')
i=l.index(' LDX #$29'); i=l.rindex('IF _GMA_RELEASE',0,i); j=l.index('JSR mvblock',i); j=l.index('\n',j)+1
l=l[:i]+"\n JSR REUSETUP           \\ Unpack the ship blueprints into the REU\n\n"+l[j:]
i=l.index(' LDX #9 '); j=l.index('JSR mvblock',i); j=l.index('\n',j)+1
l=l[:i]+"                        \\ The clean copy of the dashboard is in the REU, so\n                        \\ there is no need to copy it to DSTORE%\n"+l[j:]
for n,k in (('CODIALS',2248),('DATE4',256)):     # the C64's dashboard is never seen, and the other is just noise
    q=' INCBIN "1-source-files/images/C.%s.bin"'%n; assert q in l; l=l.replace(q,' SKIP %d'%k)
m=list(re.finditer(r'^ SAVE "3-assembled-output/COMLOD',l,re.M))[0]
l=l[:m.start()]+F('loader.asm')+"\n ASSERT P% <= $CFF0      \\ See hook in elite-m65-high.asm\n\n"+l[m.start():]
l=quiet(l,'EQUB $38, $35, $25'); l=quiet(l,'EQUB $33, $8D, $49').replace(' SKIP 256                \\ These bytes are unused\n','')
q=re.findall(r'^ CLI .*\n',l,re.M); assert len(q)==1; l=l.replace(q[0],'                        \\ Interrupts stay off. The KERNAL is paged in, and\n                        \\ it knows nothing about a MEGA65\n')
q=re.findall(r'^ LDA #(?:0|BLACK)\b.*\n(?:^ *;.*\n)*^ STA VIC\+\$20.*\n',l,re.M); assert len(q)==1,q; l=l.replace(q[0],q[0].replace(re.match(r' LDA #\w+',q[0])[0],' LDA #8 ',1))
assert l.count(' JMP $CE0E ')==1; l=l.replace(' JMP $CE0E ',' JMP $CFF0 ')
save('elite-loader.asm',l)
