"""Work out what the shading code needs to know about each ship: its faces, which way they
point, and which edges go round them. Reads SHIPS.bin and writes elite-m65-ships.asm and FACES.bin.

For each face there is its number, a unit vector pointing out of it, and the number of edges that go round it and
what they are. Things that are drawn on a face have 16 added to its number, and a colour instead of the vector, where 1
means a darker version of the colour of the face. If a face has a texture then 32 is added to its number, and after the
edges comes the number of the texture, how many corners there are, which they are, and what to multiply each of them by."""
import math,os,struct,sys

SKIP={1:range(16,24),11:range(22,23),24:range(22,23),22:range(17,18),25:range(27,28),19:range(8,10),32:range(15,17)}   # edges that aren't part of the hull
SAME={20:{7:6,8:6}}                     # faces that are really one face in several parts

PLAIN=(12,26)                           # ships whose extra lines are just the joins between faces
STATIONS=(2,33); DARK=0x10; ENGINE=0x2c; PANEL=1

def ship(d,n):
    a=d[(n-1)*2]|d[(n-1)*2+1]<<8; p=a-0xd000; h=d[p:p+20]
    eo=struct.unpack('<h',bytes([h[3],h[16]]))[0]; fo=struct.unpack('<h',bytes([h[4],h[17]]))[0]
    sg=lambda q,f:tuple(-x if f&b else x for x,b in zip(q,(128,64,32)))
    V=[(sg(q,q[3]),{q[4]&15,q[4]>>4,q[5]&15,q[5]>>4}) for q in (d[p+20+i*6:p+26+i*6] for i in range(h[8]//6))]
    E=[(q[2]//4,q[3]//4,q[1]&15,q[1]>>4) for q in (d[p+eo+i*4:p+eo+i*4+4] for i in range(h[9]))]
    F=[sg(q[1:4],q[0]) for q in (d[p+fo+i*4:p+fo+i*4+4] for i in range(h[12]//4))]
    return V,E,F

def loop(edges):
    e=list(edges); a,b=e.pop(0); out=[a]
    while b!=out[0]:
        out.append(b)
        for x in e:
            if b in x: break
        else: return None
        e.remove(x); b=x[0] if x[1]==b else x[1]
    return None if e else out

def newell(P):
    n=[0,0,0]
    for a,b in zip(P,P[1:]+P[:1]):
        n[0]+=(a[1]-b[1])*(a[2]+b[2]); n[1]+=(a[2]-b[2])*(a[0]+b[0]); n[2]+=(a[0]-b[0])*(a[1]+b[1])
    l=math.sqrt(sum(x*x for x in n)); return [x/l for x in n]

def faces(d,n):
    V,E,F=ship(d,n); m=SAME.get(n,{}); skip=SKIP.get(n,()); out=[]
    if n==4: return [(15,newell([V[i][0] for i in loop([e[:2] for e in E])]),range(4))]
    for f in range(len(F)):
        es=[i for i,e in enumerate(E) if i not in skip and m.get(e[2],e[2])!=m.get(e[3],e[3]) and f in (m.get(e[2],e[2]),m.get(e[3],e[3]))]
        if not es: continue
        P=loop([E[i][:2] for i in es])
        if P is None: print('ship',n,'face',f,'is not closed'); continue
        u=newell([V[i][0] for i in P])
        c=[sum(V[i][0][k] for i in P)/len(P) for k in range(3)]
        if sum(a*b for a,b in zip(u,c))<0: u=[-x for x in u]
        t=sum(a*b for a,b in zip(u,F[f]))/(math.sqrt(sum(x*x for x in F[f])) or 1)
        if t<.9: print('ship',n,'face',f,'normal is off by',round(math.degrees(math.acos(max(-1,t)))),[round(x,2) for x in u],F[f],'foot',[round(x*sum(a*b for a,b in zip(u,c)),1) for x in u])
        out.append((f,u,es))
        det=[i for i,e in enumerate(E) if e[2]==e[3]==f and i not in skip and n not in PLAIN]
        while det:                      # then any shapes that are drawn on it: engines, windows and so on
            g=[det.pop(0)]; v=set(E[g[0]][:2])
            while 1:
                k=[i for i in det if v&set(E[i][:2])]
                if not k: break
                g+=k; det=[i for i in det if i not in k]
                for i in k: v|=set(E[i][:2])
            if len(g)>2 and loop([E[i][:2] for i in g]): out.append((f|16,DARK if n in STATIONS else ENGINE if u[2]<-.6 else PANEL,g))
    return out

TEXTURED=(2,33,11,24)                   # ships that have a texture
COBRAS=(11,24)

shapes={}

def texture(n,V,E,es,u):
    """For each corner of a face, what to multiply its coordinates by to work out where the texture goes"""
    P=loop([E[i][:2] for i in es])
    if n in COBRAS:                     # one picture for the whole ship, seen from above, below or behind: see cobra() in texture.py
        P.sort(key=lambda p:(-abs(V[p][0][0]),V[p][0][2],V[p][0][1])); Q=[V[i][0] for i in P]
        if abs(u[2])>.9: uv=[(32+x/2,22+(26-y)/2) for x,y,z in Q]
        elif u[1]<0: uv=[(32+x/2,3+(76-z)/2) for x,y,z in Q]
        else: s=-1 if sum(q[0] for q in Q)<0 else 1; uv=[(s*x/2,3+(76-z)/2) for x,y,z in Q]
        fits=lambda c:max(abs(t[k]-c[k]) for t in uv for k in (0,1))<=(47 if abs(u[2])<.9 else 64)
        size=lambda c:max(map(abs,solve([[t[0]-c[0],t[1]-c[1],1] for t in uv])[2::3]))
        c=min((c for c in((x,y) for x in range(-64,129,4) for y in range(0,64,4)) if fits(c)),key=size); where=(c[0]//4&15)<<4|c[1]//4&15; uv=[[t[0]-c[0],t[1]-c[1],1] for t in uv]
        return weights(P,uv,where)
    if sum(x*y for x,y in zip(newell([V[i][0] for i in P]),u))<0: P=P[::-1]     # always go round the same way
    Q=[V[i][0] for i in P]
    a=[y-x for x,y in zip(Q[0],Q[1])]; l=math.sqrt(sum(x*x for x in a)); a=[x/l for x in a]     # line it up with the first edge
    b=[u[1]*a[2]-u[2]*a[1],u[2]*a[0]-u[0]*a[2],u[0]*a[1]-u[1]*a[0]]
    uv=[[sum(x*y for x,y in zip(q,k)) for k in(a,b)] for q in Q]
    size=94/max(max(t)-min(t) for t in zip(*uv))        # it has to fit in TROWS
    c=[(max(t)+min(t))/2 for t in zip(*uv)]; uv=[[(t[k]-c[k])*size for k in(0,1)]+[1] for t in uv]
    return weights(P,uv,0,shapes,(n,len(P)))

def solve(uv):
    M=[[sum(t[i]*t[j] for t in uv) for j in range(3)] for i in range(3)]            # least squares: inverse of the normal matrix
    det=sum(M[0][i]*(M[1][(i+1)%3]*M[2][(i+2)%3]-M[1][(i+2)%3]*M[2][(i+1)%3]) for i in range(3))
    I=[[(M[(j+1)%3][(i+1)%3]*M[(j+2)%3][(i+2)%3]-M[(j+1)%3][(i+2)%3]*M[(j+2)%3][(i+1)%3])/det for j in range(3)] for i in range(3)]
    return [round(65536*sum(I[i][j]*t[j] for j in range(3))) for t in uv for i in range(3)]

def weights(P,uv,where,shapes=None,key=None):
    out=[where,len(P)]+[p*4 for p in P]  # which bit of the tile goes in the middle, in fours, and then the corners
    w=solve(uv); assert max(map(abs,w))<34000,w
    w=[min(32767,x) for x in w]
    if shapes is not None: w=shapes.setdefault(key,w)
    for x in w: out+=[x&255,x>>8&255]     # the same for faces with the same shape: it packs better
    return out

def main(ships,asm,lists,small=None):
    d=open(ships,'rb').read(); t=[]; b=[]; c=[]                    # c is the packed version, which elite-m65-texgen.asm expands
    for n in range(1,34):
        r=[]; V,E,F=ship(d,n); c.append(len(E))
        for f,u,es in faces(d,n):
            es=sorted(es); usual=es==[i for i,e in enumerate(E) if e[2]!=e[3] and f in e[2:]]
            h=[f|32 if n in TEXTURED and f<16 else f]+([u,0,0] if f&16 else [round(x*127)&255 for x in u])
            x=texture(n,V,E,es,u) if n in TEXTURED and f<16 else []
            r+=h+[len(es)]+es+x
            l=math.sqrt(sum(q*q for q in F[f&15])) if f&15<len(F) else 0    # leave the normal out if the blueprint's is near enough
            if not f&16 and n not in TEXTURED and l and sum(p*q for p,q in zip(u,F[f]))>.985*l: h=h[:1]
            else: h[0]|=64
            c+=h+([0] if usual else [len(es)]+es)+x
        c.append(255)
        t.append(len(b)+0xe00); b+=r+[255]; assert len(r)<768
    with open(asm,'w') as o:
        o.write('\\ This is made by shade.py: where to find the list of faces for each type of ship. See shade.py for the format\n\n.shtlo\n EQUB '+', '.join('LO(%d)'%x for x in t)+'\n.shthi\n EQUB '+', '.join('HI(%d)'%x for x in t)+'\n')
    open(lists,'wb').write(bytes(b))
    if small: open(small,'wb').write(bytes(c))
    print(len(b),'bytes for the faces')
if __name__=='__main__': main(*sys.argv[1:])
