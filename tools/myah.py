import sys,os,json,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2
OUT=sys.argv[1]; STY=sys.argv[2:]
os.makedirs(OUT,exist_ok=True)
CHEST=[(536,684),(536,575),(536,556),(543,545),(553,540),(575,532),(610,518.5),(650,504.5),(677,496),(690,491),(760,480),(760,684)]
NIGHT=[(60,400),(155,411),(181,424),(212,437),(212,448),(207.8,449),(207.8,558),(60,600)]
TBL=[(400,1100),(400,962),(411,953),(420,943.5),(432,933.5),(444,927),(470,915.5),(500,903),(520,896),(545,890.5),(580,886),(620,885),(670,900),(670,1100)]
STOVE=[(1030,600),(1030,330),(1100,300),(1165,315),(1167,350),(1200,363),(1238,378),(1243.5,383),(1243.5,391),(1241,393),(1241,440),(1243.5,480),(1245,530),(1230,545),(1130,600)]
FRID=[(1416,100),(1416,268),(1440,277),(1488.5,293),(1489.5,304),(1486,306),(1486,420),(1500,428),(1612,428),(1612,100)]
box=lambda a,b,c,d:[(a,b),(c,b),(c,d),(a,d)]
BUNK=[(594,60),(985,60),(985,510),(760,510),(760,470),(594,408)]
P={'litd':[[(170,205),(440,205),(440,290),(445,365),(480,368),(560,404),(598,410),(660,440),(700,500),(700,560),(530,655),(420,655),(170,560)]],
 'chev':[NIGHT],'cj':[CHEST],'lits':[BUNK],'cuis':[STOVE],'plan':[[(1168,240),(1412,240),(1412,262),(1492,290),(1492,440),(1250,520),(1168,520)]],'etag':[box(1185,85,1400,252),box(1190,240,1258,292)],
 'frigo':[FRID],'sus':[box(1660,50,1785,250)],'lp':[box(950,604,1050,748)],'lad':[box(672,690,824,1036)],'app':[box(958,800,1032,916)],
 'table':[box(1565,332,1936,640)],'dch':[box(1192,594,1500,1048)],'lav':[box(1520,650,1738,1058)],'wc':[box(1742,820,1926,1070)],'canap':[box(98,672,556,1016)],'tb':[TBL]}
MOINS={'litd':[NIGHT,CHEST],'plan':[STOVE,FRID,box(1168,238,1262,296)],'canap':[TBL,[(446,918),(470,905),(512,893),(512,930),(446,934)]],'table':[box(1560,300,1606,430)]}
FABP=[(201,460),(201,428),(205,420),(222,414),(215,385),(209,362),(240,357),(290,342),(307,338),(311,330),(319,345),(328,357),(321,329),(322,326),(390,309),(408,302),(414,313),(425,335),(438,362),(470,371),(480,371),(500,379),(520,392),(560,406),(600,420),(652,445),(666,470),(682,500),(686,512),(600,534),(537,558),(500,570),(476,577),(474,586),(446,613),(430,603),(414,588),(413,580),(390,573),(360,554),(330,543),(298,526),(288,527),(254,507),(258,488),(250,482)]
PILP=[(209,362),(240,357),(290,342),(307,338),(311,330),(319,345),(328,357),(321,329),(322,326),(390,309),(408,302),(414,313),(425,335),(441,369),(405,389),(396,394),(322,419),(320,410),(250,438)]
def mask(shape,ps,k):
    m=Image.new('L',(shape[1],shape[0]));d=ImageDraw.Draw(m)
    for p in ps:d.polygon([(x*k,y*k) for x,y in p],fill=255)
    return np.asarray(m)>0
W={}
import glob
UN={}
for f in glob.glob('my/box_I*.json'):
    for n,(x,y,w,h) in json.load(open(f)).items():
        o=UN.get(n,(1e9,1e9,0,0));UN[n]=(min(o[0],x),min(o[1],y),max(o[2],x+w),max(o[3],y+h))
for t in STY:
    im=np.asarray(Image.open('my/%s.jpg'%t).convert('RGB')).astype(float);H,Wd=im.shape[:2];k=Wd/2000
    r,g,b=im[...,0],im[...,1],im[...,2];ex=g-np.maximum(r,b)
    a=1-np.clip((ex-35)/95,0,1);sat0=(im.max(-1)-im.min(-1))/np.maximum(im.max(-1),1)
    rgb=im.copy();rgb[...,1]=np.minimum(g,np.maximum(r,b)+(12 if t!='I5' else 4))
    # bord vert restant : assombri vers le trait
    edge=(a<.98);rgb[edge]=rgb[edge]*.55+np.array([60,38,26] if t!='I5' else [92,128,132])*.45
    near=nd.binary_dilation(a<.97,iterations=4)&(rgb[...,1]>rgb[...,0]*.93)&(sat0>.12)
    if t!='I5':rgb[...,1]=np.where(near,np.maximum(rgb[...,0]*.8,rgb[...,2]),rgb[...,1])
    else:rgb[...,1]=np.where(near&(g>b+4),(r+b)/2,rgb[...,1])
    # couleurs de reference tissu / bois
    fab=mask((H,Wd),[FABP],k)&(a>.98); inn=nd.binary_erosion(fab,iterations=6)
    wood=mask((H,Wd),[P['litd'][0]],k)&~mask((H,Wd),[NIGHT,CHEST],k)&~nd.binary_dilation(fab,iterations=4)&(a>.98)
    def feat(v): L=v.sum(-1,keepdims=True)+1;return np.concatenate([v/L*3*2.2,L/765*1.0],-1)
    lum=im.sum(-1)/3
    rs=np.random.RandomState(1);KK={}
    def samp(m):
        v=im[m&(lum>70 if t!='I6' else lum>35)];return feat(v[rs.randint(0,len(v),4000)])
    kf=kmeans2(samp(inn),4,seed=1,minit='++')[0];kw=kmeans2(samp(wood),5,seed=1,minit='++')[0]
    F=feat(im);df=np.min([((F-c)**2).sum(-1) for c in kf],0);dw=np.min([((F-c)**2).sum(-1) for c in kw],0)
    tis=nd.median_filter((df<dw).astype(np.uint8),9)>0
    if t=='I5': tis=nd.median_filter((b>r+3).astype(np.uint8),11)>0
    arch=[(1624,715),(1632,700),(1648,690),(1665,689),(1682,697),(1697,716),(1701,735),(1701,812),(1624,796)]
    CUSH=[(128,800),(134,785),(150,775),(215,758),(230,760),(250,750),(315,727),(330,729),(345,719),(410,703),(420,704),(428,714),(436,732),(478,734),(475,792),(518,807),(522,818),(522,836),(437,866),(334,902),(237,938),(235,900),(225,880),(243,858),(215,872),(200,862),(165,850),(145,836)]
    for n,ps in P.items():
        M=mask((H,Wd),ps,k)
        if n in MOINS:M&=~mask((H,Wd),MOINS[n],k)
        A=np.where(M,a,0);C=rgb.copy()
        S=1  # composantes : enleve les miettes
        l,q=nd.label(A>.3);s=nd.sum(np.ones_like(l),l,range(q+1));s[0]=0;mx=s.max();s[0]=1e9;A[(s<(250 if n in('etag','lav') else mx*.03))[l]]=0
        G=lambda p:tuple(int(v) for v in np.median(im[int(p[1]*k)-5:int(p[1]*k)+6,int(p[0]*k)-5:int(p[0]*k)+6].reshape(-1,3),0))
        INK=(58,34,26) if t!='I6' else (24,22,40)
        def under(polys,lines):   # peint une partie cachee, sous ce qui est deja la
            nonlocal_=Image.new('RGBA',(Wd,H));d=ImageDraw.Draw(nonlocal_)
            for p,c in polys:d.polygon([(x*k,y*k) for x,y in p],fill=c+(255,))
            for p in lines:d.line([(x*k,y*k) for x,y in p],fill=INK+(255,),width=int(2.6*k),joint='curve')
            u=np.asarray(nonlocal_.filter(ImageFilter.GaussianBlur(.7))).astype(float);ua=u[...,3]/255
            na=A+ua*(1-A);C[:]=np.where(na[...,None]>0,(C*A[...,None]+u[...,:3]*(ua*(1-A))[...,None])/np.maximum(na,1e-3)[...,None],C);A[:]=na
        if n=='litd':
            CH=mask((H,Wd),[CHEST],k);ys,xs=np.nonzero(CH&mask((H,Wd),[[(528,480),(678,494),(686,515),(687,530),(528,592)]],k))
            x0,x1=478*k,533*k;w=x1-x0;u=(xs-x0)%(2*w);u=np.where(u>w,2*w-u,u);sx=x0+u;sy=ys+.357*(xs-sx)
            for c in range(3):C[ys,xs,c]=nd.map_coordinates(rgb[...,c],[sy,sx],order=1)
            A[ys,xs]=np.maximum(A[ys,xs],nd.map_coordinates(a,[sy,sx],order=1))
            # pied arriere droit, copie du pied avant
            y0,y1,xa,xb=[int(v*k) for v in(606,645,432,459)];dx,dy=int(230*k),int(-83*k)
            pa=a[y0:y1,xa:xb]*(np.arange(y0,y1)[:,None]>int(614*k));T=A[y0+dy:y1+dy,xa+dx:xb+dx]
            C[y0+dy:y1+dy,xa+dx:xb+dx]=np.where((T<.5)[...,None],rgb[y0:y1,xa:xb],C[y0+dy:y1+dy,xa+dx:xb+dx]);A[y0+dy:y1+dy,xa+dx:xb+dx]=np.maximum(T,pa)
            under([],[[(679,493),(687,514),(687,529)]])
            # cote gauche : montant et longeron
            for y in range(int(415*k),int(512*k)):
                yy=int(385*k)+(y-int(385*k))%int(24*k)
                for x in range(int(178*k),int(203*k)):
                    if A[y,x]<.5 and a[yy,x]>.5:C[y,x]=rgb[yy,x];A[y,x]=a[yy,x]
            under([([(200,440),(214,446),(214,470),(200,462)],G((225,455))),([(200,462),(214,468),(214,508),(200,502)],G((225,490)))],[[(180,512),(201,512)],[(200,503),(214,509)]])
        if n=='plan':
            c=G((1249,455));under([([(1173,352),(1257,388),(1255,515),(1173,482)],c)],[[(1173,352),(1173,482),(1253,515)]])
        if n=='frigo':
            c=G((1450,215));under([([(1418,255),(1500,290),(1500,417),(1418,388)],c)],[[(1418,250),(1418,388),(1499,417)]])
        if n=='sus' and t in('I1','I2'):C[...,1]=np.minimum(C[...,1],C[...,0]*.86);C[...,2]=np.minimum(C[...,2],C[...,0]*.8)
        if n=='sus' and t=='I2':
            f=nd.binary_fill_holes(nd.binary_closing(A>.12,iterations=9));f&=(np.arange(H)[:,None]>150*k)
            f=nd.binary_erosion(f,iterations=2);bk=np.array([246,214,140.]);gr=np.clip((ex)/60,0,1)[...,None]
            C=np.where(f[...,None],(C*(1-gr)+bk*gr),C);C[f&(A<.5)]=bk;A=np.where(f,1,A)
        ys,xs=np.nonzero(A>.05);y0,y1,x0,x1=ys.min()-2,ys.max()+3,xs.min()-2,xs.max()+3
        W0=(x0,x1,y0,y1);x0,y0,x1,y1=[int(v*k) for v in UN[n]];x0-=1;y0-=1;x1+=2;y1+=2
        W[n]=[round(v/k,1) for v in(x0,y0,x1-x0,y1-y0)]
        Z=np.zeros((H,Wd),np.uint8);ww=(A>.3)
        if n=='litd':
            fb=mask((H,Wd),[FABP],k);Z[ww]=240;Z[ww&fb]=60;Z[ww&mask((H,Wd),[PILP],k)]=120
        elif n in('lits','canap','table'):
            Z[ww]=240
            if n=='table' and t!='I3':tt=tis&mask((H,Wd),[box(1588,504,1708,564),box(1794,504,1912,564),box(1630,432,1692,492),box(1820,432,1882,492)],k)
            else:tt=tis
            Z[ww&tt]=60
            if n=='lits':Z[ww&mask((H,Wd),[[(622,335),(645,324),(684,343),(760,305),(780,308),(780,320),(705,350),(700,392),(672,382),(622,356)]],k)]=60
            if n=='canap':Z[ww&mask((H,Wd),[CUSH],k)]=60
            if n=='lits':
                pl=mask((H,Wd),[[(642,135),(700,115),(735,110),(757,146),(680,168)],[(637,305),(715,278),(755,310),(680,342)]],k);Z[ww&pl]=120
            if n=='canap':
                pl=mask((H,Wd),[[(145,820),(198,788),(243,858),(205,880)],[(400,728),(480,730),(476,805),(395,803)]],k);Z[ww&pl]=120
        elif n=='frigo':Z[ww]=60
        elif n in('lp','lad'):
            Z[ww]=240;top=ww&(np.arange(H)[:,None]<(691 if n=='lp' else 862)*k)&((np.arange(Wd)[None]<764*k) if n=='lad' else True)&(np.arange(H)[:,None]>(0 if n=='lp' else 735)*k);Z[top]=60
        elif n in('lav','wc'):
            Z[ww]=240;cl=(im.max(-1)-im.min(-1))/np.maximum(im.max(-1),1)<.27;cl=cl&(lum>(110));cl=nd.median_filter(cl.astype(np.uint8),11)>0
            Z[ww&cl]=60
            if n=='wc':Z[ww&((np.arange(H)[:,None]>988*k)|(np.arange(Wd)[None]>1876*k))]=60
            if n=='lav':yy=np.arange(H)[:,None]/k;Z[ww&(yy<840)&~mask((H,Wd),[box(1625,820,1690,860)],k)]=240;Z[ww&mask((H,Wd),[arch],k)]=0;Z[ww&(np.arange(H)[:,None]>922*k)]=240
        elif n=='cuis':
            Z[ww]=240;Z[ww&mask((H,Wd),[[(1060,388),(1158,350),(1228,378),(1132,418)],[(1140,470),(1225,440),(1228,500),(1150,522)]],k)]=0
            if t in('I1','I2','I3','I4','I5'):Z[ww&(Z>0)&~mask((H,Wd),[[(1036,394),(1124,431),(1124,575),(1036,540)]],k)]=60
            if t=='I0':
                cl=(im.max(-1)-im.min(-1))/np.maximum(im.max(-1),1)<.24;cl=nd.median_filter((cl&(lum>150)).astype(np.uint8),11)>0;Z[ww&cl&(Z>0)]=60
        elif n=='plan':
            Z[ww]=240;Z[ww&mask((H,Wd),[[(1270,325),(1350,292),(1404,314),(1322,347)],[(1278,250),(1345,250),(1340,298),(1290,315)]],k)]=0
        elif n=='dch':
            Z[ww]=240
            if t in('I5','I3'):Z[ww&(df<dw)]=0
        elif n=='etag':Z[ww]=240
        else:Z[ww]=240
        # motifs (zone 3)
        mo=np.zeros((H,Wd),bool);sat=(im.max(-1)-im.min(-1))/np.maximum(im.max(-1),1)
        if n not in('app','sus','lp','lad','etag','dch','wc','chev'):
            YY=np.arange(H)[:,None]/k
            if t=='I4':mo=((b>r*.42)&(r>g*1.45)&(sat>.3))|((g>r*.98)&(sat>.22)&(b<g*.8)) if n not in('lits',) else (((b>r*.42)&(r>g*1.45)&(sat>.3))|((g>r*.98)&(sat>.22)&(b<g*.8)))&(Z==240)
            elif t=='I5':mo=(b>r+6)&(Z==240) if n!='frigo' else (b>r+6)
            elif t=='I6':mo=(r>b+14)&(lum>70)&(r>g)
            elif t=='I1':mo=(sat>.24)&(lum>70)&(Z==240)|((sat>.3)&(Z==60)&(n in('cuis','frigo')))
            if t=='I5' and n in('lav','wc'):mo&=Z==240
            if t=='I4' and n=='litd':mo&=(Z!=60)|True
            mo&=ww&(Z>0)&M
            if n=='lav':mo&=(YY>922)|(YY<840)
            if t=='I5' and n=='canap':mo|=ww&(Z==60)&~nd.binary_dilation(mask((H,Wd),[CUSH],k),iterations=6)
            if t=='I5' and n=='lits':mo|=ww&(Z==60)&(b>r+6)&mask((H,Wd),[[(872,205),(960,185),(960,225),(872,262)],[(872,385),(960,362),(960,400),(872,440)]],k)
            mo=nd.binary_opening(mo,iterations=1) if t not in('I5','I6') else mo
            mo=nd.binary_closing(mo,iterations=3)&ww&(Z>0)
            if t in('I0','I2','I3'):
                el=lambda cx,cy,A_,B_,an:[(cx+A_*np.cos(q)*np.cos(an)-B_*np.sin(q)*np.sin(an),cy+A_*np.cos(q)*np.sin(an)+B_*np.sin(q)*np.cos(an)) for q in np.linspace(0,6.283,60)]
                PG={'litd':[[(204,360),(206,335),(232,322),(262,285),(296,250),(330,242),(362,252),(400,270),(410,275),(410,310),(330,350),(206,385)]],
                    'tb':[el(533,934,106,33,-.262)],
                    'cj':[[(572,548),(688,500),(706,503),(734,530),(732,540),(622,583)],[(623,604),(737,556),(737,612),(623,656)],[(544,585),(603,608),(603,656),(544,632)]],
                    'cuis':[[(1048,382),(1050,362),(1078,341),(1120,329),(1150,327),(1160,334),(1160,345),(1075,374)]],
                    'table':[el(1751,413,78,34,0)] if t=='I2' else [],
                    'lits':[[(860,190),(966,170),(966,250),(866,290)],[(860,370),(966,340),(966,420),(866,462)],[(625,130),(740,88),(740,130),(640,150)],[(625,290),(740,250),(740,290),(640,318)]] if t=='I3' else [],
                    'plan':[]}.get(n,[])
                if PG:
                    m=mask((H,Wd),PG,k)&((Z==240)|(n=='cuis'))&ww
                    if n=='cj':m&=~mask((H,Wd),[el(681,571,14,20,0)],k)
                    loc=nd.gaussian_filter(np.where(m,lum,0),14)/np.maximum(nd.gaussian_filter(m.astype(float),14),.05)
                    li=m&(lum<loc*(.93 if t=='I0' and n=='tb' else .86 if t!='I2' else .82));li=nd.binary_closing(li,iterations=1)
                    q_,nq=nd.label(m&~li);a_=nd.sum(np.ones_like(q_),q_,range(nq+1));lim=2600 if t!='I3' or n in('cj','cuis') else 7000 if n!='litd' else 30000
                    ok=(a_<lim)&(a_>12);ok[0]=False
                    if t!='I3' or n not in('lits','litd'):
                        bd=m&~nd.binary_erosion(m,iterations=3)&~nd.binary_dilation(Z==60,iterations=8);ok[np.unique(q_[bd])]=False
                    ins=ok[q_];mo=nd.binary_dilation(ins,iterations=3)&m&(li|ins)
                    c_,nc=nd.label(mo);ca=nd.sum(np.ones_like(c_),c_,range(nc+1));mo&=(ca>160)[c_]
                    if t=='I3' and n=='lits':mo=m&(Z==240)&mo
        Z[mo]=180
        F=.8;sz=(round((x1-x0)*F),round((y1-y0)*F))
        o=np.dstack([np.clip(C,0,255),A*255])[y0:y1,x0:x1]
        pm=o.copy();pm[...,:3]*=pm[...,3:]/255
        q=np.dstack([np.asarray(Image.fromarray(pm[...,c].astype(np.float32)).resize(sz,Image.LANCZOS)) for c in range(4)])
        q[...,:3]=q[...,:3]/np.maximum(q[...,3:]/255,1/255);q=np.clip(q,0,255).astype(np.uint8);q[q[...,3]<8]=0
        nm=(('cj'+{'I2':'0','I0':'1','I1':'2'}.get(t,t[1])) if n=='cj' else n+t)
        im2=Image.fromarray(q,'RGBA');KZs=[v for v in(240,60,120,180) if (Z==v).sum()>900*(1 if v!=180 else .6)];KK[nm]=[v//60 for v in KZs];im2.save(OUT+'/'+nm+'.webp',quality=86,method=6)
        Image.fromarray(Z[y0:y1,x0:x1]).resize(sz,0).save(OUT+'/'+nm+'_z.png',optimize=True)
        th=im2.crop(im2.getbbox());th.thumbnail((150,150));c=Image.new('RGBA',(160,160));c.paste(th,((160-th.width)//2,(160-th.height)//2));c.save(OUT+'/t_'+nm+'.webp',quality=82)
    json.dump(KK,open(OUT+'/../kz_'+t+'.json','w'));json.dump(W,open(OUT+'/../bbx_'+t+'.json','w'))
