# Découpe la planche des 7 coffres ouverts et les cale sur les coffres fermés (mêmes zones recolorables : 4 bois, 3 motifs)
import sys,json,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
D='assets/deco/m/';im0=Image.open(sys.argv[1]).convert('RGB');s=2576/2000*224/384   # unités de la planche -> pixels, comme les coffres fermés
im0=im0.resize((round(2000*s),round(im0.height*2000*s/im0.width)),1);I=np.asarray(im0).astype(float);H,W=I.shape[:2]
def mask(ps,ox,oy):
    m=Image.new('L',(W,H));d=ImageDraw.Draw(m)
    for p in ps:d.polygon([((x+ox)*s,(y+oy)*s) for x,y in p],fill=255)
    return np.asarray(m)>0
el=lambda cx,cy,a,b:[(cx+a*np.cos(q),cy+b*np.sin(q)) for q in np.linspace(0,6.283,40)]
TOYS=[(88,322),(104,300),(140,252),(165,250),(185,260),(200,243),(264,243),(276,218),(306,200),(336,236),(392,220),(424,238),(410,262),(402,284),(330,318),(300,330),(200,370),(150,354)]
LID=[(95,158),(330,68),(368,72),(408,108),(398,120),(165,210),(140,172)]
FACE=[(215,392),(440,300),(440,408),(215,502)];SIDE=[(72,346),(190,396),(190,502),(72,448)]
RW={}
for i in range(7):
    ox,oy=500*(i%4),545*(i//4);r,g,b=[I[...,c] for c in range(3)];ex=g-np.maximum(r,b)
    a=1-np.clip((ex-35)/95,0,1);cell=mask([[(15,30),(480,30),(480,560),(15,560)]],ox,oy);a=np.where(cell,a,0)
    C=I.copy();C[...,1]=np.minimum(g,np.maximum(r,b)+(4 if i==5 else 10));e=a<.98;ink=np.array([92,128,132] if i==5 else [24,22,40] if i==6 else [60,38,26.]);C[e]=C[e]*.5+ink*.5
    l,n=nd.label(a>.3);sz=nd.sum(np.ones_like(l),l,range(n+1));sz[0]=0;a=np.where((l==sz.argmax())|(nd.binary_dilation(l==sz.argmax(),iterations=2)),a,0)
    hole=nd.binary_fill_holes(a>.5)&(a<.98);C[hole]=C[hole]*a[hole][:,None]+ink*.9*(1-a[hole])[:,None];a[hole]=1
    ww=a>.3;Z=np.where(ww,240,0).astype(np.uint8);toy=mask([TOYS],ox,oy);Z[toy]=0
    lum=I.mean(-1);sat=(I.max(-1)-I.min(-1))/np.maximum(I.max(-1),1);zone=mask([LID,FACE,SIDE],ox,oy)&ww&(Z==240)
    lock=mask([el(292,165,28,34),el(326,346,17,22)],ox,oy)
    if i==4:mo=((b>r*.42)&(r>g*1.45)&(sat>.3)&(r>150))|((g>r*.98)&(sat>.22)&(b<g*.8))
    elif i==5:mo=(b>r+6)&(mask([LID,FACE,SIDE,[(48,215),(90,160),(140,190),(150,230),(75,300)]],ox,oy))&(Z==240)
    elif i==6:mo=(r>b+14)&(lum>70)&(r>g)&(Z==240)
    elif i==2:mo=(sat>.24)&(lum>70)&(Z==240)
    else:
        m=zone&~lock;loc=nd.gaussian_filter(np.where(m,lum,0),14)/np.maximum(nd.gaussian_filter(m.astype(float),14),.05)
        li=nd.binary_closing(m&(lum<loc*(.82 if i==0 else .86)),iterations=1);q,nq=nd.label(m&~li);A=nd.sum(np.ones_like(q),q,range(nq+1));ok=(A<2600)&(A>12);ok[0]=False
        ok[np.unique(q[m&~nd.binary_erosion(m,iterations=3)])]=False;ins=ok[q];mo=nd.binary_dilation(ins,iterations=3)&m&(li|ins)
        c,nc=nd.label(mo);mo&=(nd.sum(np.ones_like(c),c,range(nc+1))>160)[c]
    if i in(2,4):mo=nd.binary_opening(mo,iterations=1)
    mo=nd.binary_closing(mo,iterations=3)&ww&(Z==240)
    if i>1 and i!=3:mo&=~lock
    Z[mo]=180
    # calage sur le coffre fermé : même largeur de caisse, même pied
    cl=np.asarray(Image.open(D+'cj%d.webp'%i).convert('RGBA'))[...,3]>90;cy,cx=np.nonzero(cl);bot=cy.max();low=cl[int(bot*.55):];lx=np.nonzero(low)[1];cl0,cl1=lx.min(),lx.max()
    oy_,ox_=np.nonzero(a>.35);b1=oy_.max();lw=(a>.35)[int(b1-130*s):b1+1];xx=np.nonzero(lw)[1];o0,o1=xx.min(),xx.max();f=(cl1-cl0)/(o1-o0)
    pm=np.dstack([C*a[...,None],a*255]);w2,h2=round(W*f),round(H*f)
    q=np.dstack([np.asarray(Image.fromarray(pm[...,c].astype(np.float32)).resize((w2,h2),1)) for c in range(4)]);q[...,:3]/=np.maximum(q[...,3:]/255,1/255);q=np.clip(q,0,255).astype(np.uint8);q[q[...,3]<8]=0
    z=np.asarray(Image.fromarray(Z).resize((w2,h2),0));cw,ch=cl.shape[1],cl.shape[0]
    c0=round((o0+o1)/2*f-((cl0+cl1)/2-cw/2));half=round(cw*.62);by=round(b1*f)+(ch-1-bot);top=by-round(ch*1.62)
    box=(c0-half,top,c0+half,by+1);o=Image.fromarray(q).crop(box);o.save(D+'cjo%d.webp'%i,quality=88,method=6);Image.fromarray(z).crop(box).save(D+'cjo%d_z.png'%i,optimize=True);RW[i]=round(2*half/cw,4)
    print(i,f,o.size,o.getbbox(),(z==180).sum())
print(RW)
