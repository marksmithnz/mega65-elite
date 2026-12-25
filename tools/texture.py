"""Draw the hull plating for the Cobra and the station. Writes texture.bin: a tile of 64 x 64 for each. The tiles repeat in both directions.

0 to 15 are how bright each pixel is, where 12 is the same as the face that it's on. From 16 on they are
lights, which are the same colour however the face is lit: yellow, orange and white.

elite-m65-texgen.asm turns them into colours, and makes the smaller versions."""
import os,random,sys
S=64

def draw():
    random.seed(5); T=[[12]*S for _ in range(S)]
    def rect(x,y,w,h,c):
        for j in range(y,y+h):
            for i in range(x,x+w): T[j%S][i%S]=c
    def plate(x,y,w,h,c):               # lit along the top and left, with a dark gap on the other sides
        rect(x,y,w,h,c); rect(x,y,w-1,1,c+1); rect(x,y,1,h-1,c+1); rect(x+w-1,y,1,h,c-4); rect(x,y+h-1,w,1,c-4)
    for x,y,w,h,c in [(0,0,32,20,12),(32,0,20,32,11),(52,0,12,16,13),(52,16,12,16,12),(0,20,14,12,13),(14,20,18,12,11),
                      (0,32,18,32,11),(18,32,26,14,13),(18,46,12,18,12),(30,46,14,18,11),(44,32,20,22,12),(44,54,20,10,13)]: plate(x,y,w,h,c)
    for i in range(4): rect(36,6+i*3,12,1,7)                    # a vent
    for i in range(3): rect(48,58+i*2,12,1,8)
    rect(4,44,9,9,9); rect(5,45,7,7,7); rect(6,46,5,5,10)       # a hatch
    rect(22,36,18,1,9); rect(22,41,18,1,9)                      # pipes
    for x in range(4,28,4): T[8][x]=T[8][x+1]=16 if x!=12 else 7   # windows
    for x in range(48,60,3): T[40][x]=16 if x!=54 else 7
    for x in range(48,60,3): T[43][x]=16 if x!=48 else 7
    T[24][56]=T[25][56]=17; T[51][36]=T[51][37]=18
    for x,y in [(2,2),(29,2),(2,17),(29,17),(34,29),(49,29),(34,2),(49,2),(20,34),(41,34),(20,43),(41,43)]: T[y][x]=9
    return T

GLASS,SKY,STRIPE,MARK=19,20,21,22       # these are lit like the rest of the ship, but have a colour of their own

def cobra():
    """The Cobra. From above, 0 across is the middle of the ship and it goes outwards to 64, as both sides are the same, and
    3 to 61 down is from the nose to the engines. The part that's 48 to 63 across at the top is the other half of the cockpit"""
    T=[[12]*S for _ in range(S)]
    def rect(x,y,w,h,c):
        for j in range(y,y+h):
            for i in range(x,x+w): T[j%S][i%S]=c
    def plate(x,y,w,h,c): rect(x,y,w,h,c); rect(x,y,w-1,1,c+1); rect(x,y,1,h-1,c+1); rect(x+w-1,y,1,h,c-4); rect(x,y+h-1,w,1,c-4)
    for x,y,w,h,c in [(-16,0,32,30,12),(16,0,16,18,12),(32,0,16,18,11),(16,18,14,14,13),(30,18,18,14,12),
                      (0,30,16,14,12),(16,32,20,12,11),(36,32,14,12,13),(50,30,14,14,12),(0,44,12,20,11),(12,44,22,8,12),(34,44,18,8,12),(52,44,12,20,13),
                      (12,52,16,12,13),(28,52,24,12,11)]: plate(x,y,w,h,c)
    for y in range(5,25):               # the cockpit window
        k=int(15.2*(28-y)/26-1)
        for x in range(-k,k+1): T[y][x%S]=SKY if y in(5,6) or x-y//2 in(-9,-8) else GLASS
        if y==13: rect(-k,y,2*k+1,1,9)
    rect(14,47,36,2,STRIPE); rect(51,47,2,2,MARK); rect(55,34,5,2,MARK)
    for i in range(4): rect(32,54+i*2,14,1,7)                   # vents
    for i in range(3): rect(3,48+i*3,6,1,7)
    rect(20,35,9,6,9); rect(21,36,8,5,11)                       # a hatch
    for x,y in [(18,20),(27,20),(18,29),(38,34),(47,34),(47,41),(14,54),(25,54),(14,61),(25,61),(2,32),(13,32),(34,20),(45,20)]: T[y][x]=9
    return T

def make():
    out=bytes(x for t in (cobra(),draw()) for r in t for x in r)
    return out

if __name__=='__main__':
    open(sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'texture.bin'),'wb').write(make())
