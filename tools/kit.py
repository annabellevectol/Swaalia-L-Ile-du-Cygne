# decoupe des meubles poses (fond vert) -> assets/ile/k/<theme>_<piece>.webp + _z.png + kit.json
import sys,os,json,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
OUT='/home/user/Swaalia-L-Ile-du-Cygne/assets/ile/k/';os.makedirs(OUT,exist_ok=True)
DK=(74,34,20)
# zones (repere 2000 px) : le premier polygone qui contient le pixel gagne
G=lambda *p:list(p)
FR={'lit':[(500,540),(652,540),(653,616),(668,627),(698,640),(740,662),(750,667),(758,668),(757,652),(800,640),(800,800),(500,800)],
 'four_':[(250,1000),(478,1000),(478,1090),(483,1093),(516,1117),(519,1121),(519,1215),(519,1400),(250,1400)],
 'wc':[(1590,1090),(1540,1080),(1529,1100),(1523,1108),(1522.5,1118),(1523,1130),(1524,1158),(1518,1158.5),(1500,1161),(1486,1168),(1478,1177),(1476.5,1183),(1478.5,1192),(1484,1201),(1484,1260),(1600,1260)],
 'fauteuil':[(1080,1140),(1150,1140),(1158,1142),(1163,1128),(1168,1118),(1173,1113.5),(1179,1113),(1184,1118),(1187,1124.5),(1210,1127),(1220,1120),(1245,1120),(1240,1300),(1080,1300)],
 'basse':[(770,1132),(782,1122),(786,1118),(840,1104),(884,1096.5),(890,1094.5),(894,1090),(899,1089),(906,1096),(960,1112),(960,1220),(770,1220)],
 'lavabo':[(1419,1087),(1420,1083),(1437,1077.5),(1440,1077),(1470,1050),(1530,1050),(1545,1220),(1424,1220),(1424,1101),(1419,1094)]}
FR1w=[(1590,1090),(1540,1085),(1530,1102),(1523,1109)]+FR['wc'][4:]
BB={'chevet':(655,575,760,690),'lit':(500,540,800,800),'commode':(900,480,1130,660),'armoire':(1200,470,1420,770),'frigo':(470,940,640,1230),'evier':(250,1000,530,1400),'canape':(670,950,920,1150),'basse':(760,1070,960,1220),'biblio':(1080,870,1230,1135),'fauteuil':(1080,1100,1245,1300),'bain':(1225,1000,1450,1200),'lavabo':(1410,1040,1540,1210),'wc':(1470,1085,1600,1260)}
FR1f=[(1080,1140),(1156,1150),(1161,1127),(1167,1121),(1176,1118.5),(1190,1120.5),(1240,1135),(1240,1300),(1080,1300)]
FR1b=[(770,1132),(782,1122),(786,1118),(840,1104),(880,1097),(893,1094.5),(903,1096),(960,1112),(960,1220),(770,1220)]
def mask(poly,W,H,k):
    im=Image.new('L',(W,H),0);ImageDraw.Draw(im).polygon([(x*k,y*k) for x,y in poly],fill=255);return np.asarray(im)>0
def complete(im,n,k,o):   # parties cachees par le meuble de devant
    d=ImageDraw.Draw(im);P=lambda q:[((x-o[0])*k,(y-o[1])*k) for x,y in q];L=int(round(2.*k))
    def poly(q,c,trait=None): d.polygon(P(q),fill=c); trait and d.line(P(trait),fill=DK,width=L,joint='curve')
    if n=='chevet':
        poly([(667,612),(698,620),(698,683),(667,667)],(165,104,68)); poly([(698,630),(752,612),(750,667),(698,683)],(200,136,84)); poly([(705,646),(744,633),(744,657),(705,669)],(126,72,50))
        d.line(P([(705,669),(705,645)]),fill=DK,width=int(L*.7)); d.line(P([(705,669),(744,657)]),fill=DK,width=int(L*.7))
        d.line(P([(667,607),(667,667),(698,683),(750,667),(750,650)]),fill=DK,width=L,joint='curve'); d.line(P([(698,620),(698,683)]),fill=DK,width=L)
    if n=='frigo':
        poly([(482,1060),(524,1080),(524,1205),(530,1207),(482,1186)],(205,190,172)); d.line(P([(482,1050),(482,1186),(530,1206)]),fill=DK,width=L,joint='curve')
    if n=='lavabo':
        poly([(1445,1160),(1480,1160),(1480,1193),(1445,1174)],(200,136,84)); d.line(P([(1440,1171),(1478,1194)]),fill=DK,width=L); poly([(1479,1130),(1526,1110),(1526,1172),(1479,1193)],(152,90,60)); d.line(P([(1525,1106),(1525,1172),(1477,1194)]),fill=DK,width=L,joint='curve'); d.line(P([(1479,1128),(1479,1193)]),fill=DK,width=int(L*.7))
        poly([(1519,1106),(1527,1101),(1527,1107),(1519,1111)],(205,170,140)); d.line(P([(1519,1112),(1528,1108),(1528,1099)]),fill=DK,width=int(L*.7))
    if n=='bain':
        poly([(1405,1085),(1424,1075),(1438,1072),(1437,1082),(1424,1093),(1405,1100)],(246,238,222)); poly([(1405,1102),(1424,1095),(1420,1120),(1410,1140)],(222,210,194)); d.line(P([(1439,1066),(1438,1080),(1424,1094),(1405,1103)]),fill=DK,width=L,joint='curve'); pass
    if n=='biblio':
        poly([(1160,1108),(1172,1108),(1172,1123),(1163,1120)],(196,130,80)); poly([(1172,1100),(1200,1095),(1200,1112),(1172,1123)],(150,88,58)); d.line(P([(1160,1119),(1172,1123.5),(1200,1112)]),fill=DK,width=L,joint='curve'); d.line(P([(1171,1095),(1171,1123)]),fill=DK,width=int(L*.7))
def theme(f,t,wm=1):
    I=Image.open(f).convert('RGB');a=np.asarray(I).astype(float);H,W=a.shape[:2];k=W/2000
    r,g,b=a[...,0],a[...,1],a[...,2];sp=g-np.maximum(r,b);al=np.clip(1-(sp-18)/150,0,1);al[sp<18]=1
    # bord : retire le vert du melange
    c=a.copy();m=al<1;A=np.maximum(al,.15)[...,None];c=np.where(m[...,None],(a-(1-A)*np.array([0,255,0]))/A,a);c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*1.0+4);c=np.clip(c,0,255)
    lab,n=nd.label(al>.5);sz=nd.sum(np.ones_like(lab),lab,range(n+1));petit=(sz<60)[lab]&(lab>0);al[petit]=0
    R={}
    F=dict(FR); 
    if wm==1:F['wc']=FR1w
    else:F['fauteuil']=FR1f;F['basse']=FR1b
    M={q:mask(p,W,H,k) for q,p in F.items()}
    gros=lambda q,e=4:nd.binary_dilation(M[q],iterations=int(e*k))
    for n,(x0,y0,x1,y1) in BB.items():
        B=np.zeros((H,W),bool);B[int(y0*k):int(y1*k),int(x0*k):int(x1*k)]=True
        if n in('lit','wc','fauteuil','basse'):B&=M[n]
        if n=='evier':B&=M['four_']
        if n=='lavabo':B&=M['lavabo']&~gros('wc')
        if n=='chevet':B&=~gros('lit')
        if n=='frigo':B&=~gros('four_',3)
        if n=='biblio':B&=~gros('fauteuil')
        if n=='bain':B&=~gros('lavabo')
        if n=='canape':B&=~gros('basse',2)
        aa=al*B;L,q=nd.label(aa>.3)
        if n in('canape','basse','biblio','bain','commode','armoire','frigo','lavabo','wc','fauteuil','chevet','lit','evier'):
            s=nd.sum(np.ones_like(L),L,range(q+1));s[0]=0;keep=nd.binary_dilation(L==s.argmax(),iterations=2);aa=aa*keep
        q3=[int(v*k) for v in BB[n]];b3=Image.new('RGBA',(W*3 if 0 else (q3[2]-q3[0])*3,(q3[3]-q3[1])*3),(74,34,20,0));complete(b3,n,k*3,BB[n]);base=Image.new('RGBA',(W,H),(0,0,0,0));base.paste(b3.resize((q3[2]-q3[0],q3[3]-q3[1]),1),(q3[0],q3[1]))
        top=Image.fromarray(np.dstack([c,aa*255]).round().astype('uint8'),'RGBA');base.alpha_composite(top)
        if n=='bain':  # le trou entre le pied et le lavabo reste ouvert
            pass
        TR={'lit':FR['lit'][2:8],'wc':[(1524,1106.5),(1523,1112),(1524,1130),(1525.5,1157)],'wc2':[(1518,1160),(1500,1162),(1486,1169),(1479.5,1177),(1477.5,1184),(1480,1193),(1485,1201)]}
        for q in ([n,'wc2'] if n=='wc' else [n] if n=='lit' else []):
            l=Image.new('RGBA',(b3.width,b3.height),DK+(0,));ImageDraw.Draw(l).line([((x-BB[n][0])*k*3,(y-BB[n][1])*k*3) for x,y in TR[q]],fill=DK+(255,),width=int(6*k),joint='curve');e=Image.new('RGBA',(W,H),(0,0,0,0));e.paste(l.resize((q3[2]-q3[0],q3[3]-q3[1]),1),(q3[0],q3[1]));base.alpha_composite(e)
        bx=base.getbbox();bx=(max(0,bx[0]-2),max(0,bx[1]-2),min(W,bx[2]+2),min(H,bx[3]+2));o=base.crop(bx);p=np.asarray(o).astype(float)
        mx=p[...,:3].max(2);mn=p[...,:3].min(2);S=(mx-mn)/np.maximum(mx,1);V=mx/255;hue=p[...,0]-p[...,2]
        T=.46 if n in('lit','fauteuil') else .42 if n=='lavabo' else .30;bois=(S>T)&(V>.30)&(hue>30);clair=(S<=T)&(V>.55)&(hue>4)
        if n=='evier':clair&=False
        wo=np.where(bois,1.,0);cl=np.where(clair,1.,0)
        # nettoie : petites taches vers la zone voisine
        def net(m,o):
            l,q=nd.label(m);s=nd.sum(np.ones_like(l),l,range(q+1));t=(s<90*k*k/1.2)[l]&(l>0)
            return t
        t=net(wo>0,cl);v=nd.uniform_filter(cl,int(13*k)|1);u=nd.uniform_filter(wo,int(13*k)|1);sw=t&(v>u);wo[sw]=0;cl[sw]=1
        t=net(cl>0,wo);sw=t&(u>v);cl[sw]=0;wo[sw]=1
        X0,Y0=bx[0],bx[1];zone=lambda *q:mask(q,W,H,k)[bx[1]:bx[3],bx[0]:bx[2]]
        col=(S>.05)&(V>.42)&(hue>4)
        if n=='canape':   # tout est tissu, sauf les trois pieds
            pi=zone((685,1097),(713,1109),(713,1116),(685,1116))|zone((728,1117),(747,1123),(775,1114),(775,1145),(728,1145))|zone((872,1096),(899,1086),(905,1086),(905,1110),(872,1110));pi&=S>.44;cl=np.where(col&~pi,1.,0);wo=np.where((V>.3)&(hue>4)&pi,1.,0)
        if n=='evier':   # le carrelage a sa propre couleur ; le four ne change pas
            ca=zone((281,1216),(281,1183),(330,1147),(400,1105),(470,1066),(474,1096),(455,1102),(405,1130),(350,1172)) if wm==2 else zone((275,1216),(275,1152),(330,1118),(385,1088),(470,1045),(474,1096),(455,1102),(405,1128),(350,1172))
            cl=np.where(ca&col&(S<.5)&(S>.08),1.,0);wo[ca&(S<.5)]=0;wo[zone((461,1156),(520,1119),(522,1218),(461,1250))]=0
        if n=='lavabo':
            pl=zone((1410,1040),(1540,1040),(1540,1104),(1480,1130),(1419,1096));wo[pl]=0;cl[pl&col]=1
        if n in('commode','armoire','chevet','biblio','basse'):wo=np.maximum(wo,cl);cl[:]=0
        if n=='frigo':cl=np.maximum(cl,wo);wo[:]=0
        if n=='wc':cl=np.maximum(cl,wo);wo[:]=0
        # contour melange doucement
        wo=nd.gaussian_filter(wo,.8);cl=nd.gaussian_filter(cl,.8);z=np.dstack([wo*255,cl*255,np.zeros_like(wo)]).round().astype('uint8')
        o.save(OUT+t_(t0,n)+'.webp',quality=90,method=6,exact=False);Image.fromarray((np.round(z/51.)*51).astype('uint8')).save(OUT+t_(t0,n)+'_z.png',optimize=True)
        s=1320/W;R[n]=[round(380+bx[0]*s,1),round(bx[1]*s,1),round((bx[2]-bx[0])*s,1),round((bx[3]-bx[1])*s,1)]
    return R
t_=lambda t,n:t+'_'+n
K={}
for t0,f,w in (('simple','kit/g1.jpg',2),('chat','kit/g2.jpg',1)):K[t0]=theme(f,t0,w)
json.dump(K,open('kit.json','w'));print(K)
