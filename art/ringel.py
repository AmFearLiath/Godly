"""Ringelschweif. Ein Knöchelgänger mit Strähnen, sieben Schwanzgliedern und Greiffingern.
Die ersten 26 Gelenke, die fünf Flächen und elf Relativformen folgen kreatur.py.
Lokale Achsen wie in Godot, die Schnauze zeigt nach -Z.
"""
from pathlib import Path
import numpy as np
from sdf import V, length, step, clamp, ell, ball, tube, cone, su, ss, mirror, rot
from sdf import mesh, axis, normals, project, tris, skin, save
from kreatur import strands

OUT = Path(__file__).parent / "out"
HIP, SPINE, CHEST = V(0,1.175,.565), V(0,1.473,.18), V(0,1.914,-.324)
NECK, HEAD, JAW = V(0,2.117,-.619), V(0,2.362,-.89), V(0,2.194,-1.077)
EYE, EAR = V(.169,2.415,-1.228), V(.37,2.266,-.902)
SH, EL, WR = V(.51,1.956,-.29), V(.741,1.158,-.085), V(.767,.388,-.765)
HP, KN, HK = V(.322,1.163,.595), V(.422,.703,.136), V(.461,.214,.643)
SIDES = (("r",1),("l",-1))
KEYS = "blink smile sad angry snout broad heavy ears fat thin brawn".split()


def unit(v):
    return v / np.maximum(1e-8,length(v))[...,None]


def field(f, lo, hi, h):
    v,q = mesh(f,[axis(a,b,h) for a,b in zip(lo,hi)])
    v = project(f,v,normals(f,v,.003),2)
    return v,normals(f,v,.004),q


def trunk(p):
    q = mirror(p)
    d = ell(p,HIP,(.412,.335,.384))
    d = su(d,cone(p,HIP,CHEST,.225,.316),.116)
    d = su(d,ell(p,CHEST,(.563,.458,.403)),.153)
    d = su(d,cone(p,CHEST,HEAD,.383,.29),.093)
    d = su(d,cone(q,SH,EL,.261,.129),.147)
    d = su(d,cone(q,EL,WR,.139,.115),.113)
    d = su(d,ell(q,(.769,.793,-.416),(.162,.178,.439),rot("x",-43)),.068)
    d = su(d,cone(q,HP,KN,.238,.143),.093)
    return su(d,cone(q,KN,HK,.149,.115),.108)


def mane(p):
    q = mirror(p)
    d = ell(p,(0,2.382,-.847),(.472,.56,.399))
    d = su(d,ell(q,(.296,2.24,-1.),(.144,.282,.159),rot("z",-17)),.042)
    d = su(d,cone(q,(.23,2.665,-.991),(.571,2.924,-.79),.192,.02),.12)
    d = su(d,ell(p,(0,2.03,-1.147),(.231,.113,.139)),.06)
    d = su(d,cone(q,(.225,2.117,-1.095),(.117,1.897,-1.193),.096,.04),.054)
    # Brauen nach außen hochgezogen, in der Mitte tief über der Nase.
    d = su(d,cone(q,(.04,2.525,-1.243),(.387,2.638,-1.07),.077,.112),.04)
    return d


def mouth(p):
    x,y,z = p.T
    return 2.139+.064*clamp(abs(x)/.234)**1.89+.112*x


def face(p):
    q = mirror(p)
    d = ell(p,(0,2.381,-1.056),(.382,.279,.249))
    d = su(d,ell(p,(0,2.216,-1.21),(.29,.215,.252)),.043)
    d = su(d,ell(q,(.248,2.282,-1.205),(.094,.072,.089)),.03)
    d = ss(d,ell(q,EYE,(.095,.052,.129)),.02)
    # Das Maul ist am linken Mundwinkel leicht nach oben gezogen.
    slit = np.stack([p[...,0], p[...,1]-mouth(p.reshape(-1,3)).reshape(p.shape[:-1]),p[...,2]],-1)
    d = ss(d,ell(slit,(0,0,-1.41),(.235,.018,.175)),.008)
    d = su(d,ell(p,(0,2.332,-1.374),(.068,.123,.093)),.031)
    d = su(d,ell(q,(.05,2.316,-1.437),(.051,.042,.044)),.014)
    d = ss(d,ell(q,(.059,2.302,-1.47),(.023,.017,.031)),.004)
    outer = ell(q,(.423,2.3,-.93),(.097,.116,.068),rot("z",-23))
    outer = ss(outer,ell(q,(.446,2.312,-.981),(.056,.081,.049)),.011)
    return np.minimum(d,outer)


def gloves(p):
    q = mirror(p)
    d = cone(q,WR,(.774,.188,-.881),.109,.141)
    for i in range(4):
        x = .632+i*.092
        d = su(d,tube(q,[(x,.237,-.859),(x,.119,-1.038),(x,.056,-1.079),(x,.068,-.992)],
                      [.047,.046,.039,.03]),.009)
    d = su(d,cone(q,(.674,.241,-.823),(.566,.147,-.812),.066,.049),.024)
    d = su(d,cone(q,(.566,.147,-.812),(.615,.117,-.743),.047,.042),.012)
    foot = ell(q,(.462,.15,.524),(.224,.15,.347))
    for k in range(5):
        foot = su(foot,ell(q,(.283+k*.085,.084,.257+.032*k),(.074-.004*k,.071,.161)),.009)
    return np.minimum(d,foot)


def horns(p):
    return tube(mirror(p),[(.153,2.653,-1.059),(.217,2.876,-1.069),(.239,3.027,-1.041),
                   (.27,3.166,-.962),(.334,3.287,-.87)],[.098,.089,.057,.032,.006])


def smile_teeth(p):
    q=mirror(p)
    d=ball(q,(.028,2.16,-1.41),.028)
    for i in range(1,4):
        d=np.minimum(d,ell(q,(.028+.052*i,2.159+.004*i*i,-1.41+.0067*i*i),(.026,.024,.029)))
    return d


def spiral(t):
    # Langer Bogen aus dem Becken. Die letzte Windung umschließt den Griffpunkt CURL.
    f = np.maximum(0.,(t-.21)/.79)
    a = f*9.24 + 2.45*step(.62,1.08,f)
    r = 1.28-1.071*f
    u = 1.79+r*np.sin(a)
    h = 2.92-r*np.cos(a)
    s = np.minimum(1.,t/.21)
    u = np.where(t<.21,1.79*s*(.21+.84*s-.05*s*s),u)
    h = np.where(t<.21,1.218+.422*s*s*(3.-2.*s),h)
    return np.stack([.69*u,h,.817+.804*u],-1)


def tail_mesh():
    S=18
    t=np.linspace(0,1,125)
    points=spiral(t)
    points[0]=[0,1.218,.817]
    points[1]=points[0]*.63+points[2]*.37
    dirs=unit(np.gradient(points,axis=0))
    u=unit(np.cross(dirs,V(.804,0,-.69)))
    z=np.cross(dirs,u)
    a=np.arange(S)[None,:,None]*np.pi*2/S
    nr=u[:,None]*np.cos(a)+z[:,None]*np.sin(a)
    radii=(.169-.088*t)*step(1.012,.937,t)
    v=points[:,None]+nr*radii[:,None,None]
    k=np.arange((len(t)-1)*S)
    j=k//S*S+(k+1)%S
    q=np.stack([k,j,j+S,k+S],1)
    return v.reshape(-1,3).astype('f'),nr.reshape(-1,3).astype('f'),q,np.repeat(t,S)


PIVOT = np.array([0.,.19,.309,.431,.577,.722,.874])


def rig():
    joints=[("root",None,V(0,0,0)),("hip","root",HIP),("spine","hip",SPINE),
        ("chest","spine",CHEST),("neck","chest",NECK),("head","neck",HEAD),("jaw","head",JAW)]
    def tail(i):
        return ("tail"+str(i+1),"tail"+str(i) if i else "hip",spiral(PIVOT[i:i+1])[0] if i else V(0,1.218,.817))
    joints.extend(tail(i) for i in range(3))
    for s,sign in SIDES:
        side=V(sign,1,1)
        joints.extend([("ear_"+s,"head",EAR*side),("eye_"+s,"head",EYE*side)])
        for label,parent,pts in [("leg_","chest",[SH,EL,WR]),("hind_","hip",[HP,KN,HK])]:
            for i,pos in enumerate(pts):
                key=label+s+str(i+1)
                joints.append((key,parent,pos*side))
                parent=key
    joints.extend(tail(i) for i in range(3,7))
    for s,sign in SIDES:
        for i in range(4):
            joints.append(("finger_"+s+str(i),"leg_"+s+"3",V(sign*(.632+.092*i),.207,-.878)))
        joints.append(("thumb_"+s,"leg_"+s+"3",V(sign*.674,.241,-.823)))
    return joints


J=rig()
NAMES=[j[0] for j in J]


def rigid(b):
    bi=np.zeros((len(b),4),np.int32)
    bi[:,0]=b
    return bi,np.tile(V(1,0,0,0),(len(b),1))


def weights(v):
    x,y,z=v.T
    m=step(.51,.28,abs(x))
    pool={"hip":(HIP,HIP+V(0,0,.197),.44,None),"spine":(HIP,SPINE,.343,None),
          "chest":(SPINE,CHEST,.457,None),"neck":(CHEST,NECK,.345,m)}
    for side,sign in SIDES:
        a=V(sign,1,1)
        upper=step(.12,.45,x*sign)
        fore=step(.25,0.,z)*upper
        hind=step(.0,.32,z)*upper
        pool.update({"leg_"+side+"1":(SH*a,EL*a,.285,fore),"leg_"+side+"2":(EL*a,WR*a,.208,fore),
            "leg_"+side+"3":(WR*a,WR*a-V(0,.2,.08),.167,fore),
            "hind_"+side+"1":(HP*a,KN*a,.25,hind),"hind_"+side+"2":(KN*a,HK*a,.195,hind),
            "hind_"+side+"3":(HK*a,HK*a-V(0,.12,.19),.148,hind)})
    bi,bw=skin(v,list(pool.values()),5.)
    return np.array([NAMES.index(key) for key in pool],np.int32)[bi],bw


def shapes(v,part):
    x,y,z=v.T
    ax,sx=abs(x),np.sign(x)
    zero=x*0.
    st=lambda a,b,c: np.stack([a,b,c],1)
    g=lambda c,r: np.exp(-(((st(ax,y,z)-V(*c))/V(*r))**2).sum(1))
    out={k:np.zeros_like(v) for k in KEYS}
    if part in ("face","teeth","mane"):
        brow=g((.14,2.526,-1.2),(.173,.101,.169))
        corner=g((.225,2.205,-1.33),(.095,.09,.133))
        high=g((.167,2.47,-1.264),(.104,.037,.103))
        low=g((.162,2.365,-1.264),(.093,.043,.1))
        out["blink"]=st(zero,-.103*high+.055*low,-.058*(high+low))
        out["smile"]=st(.054*sx*corner,.071*corner+.012*low+.011*brow,zero)
        out["sad"]=st(-.016*sx*corner,-.079*corner+.061*brow,zero)
        out["angry"]=st(-.023*sx*brow,(ax-.209)*.49*brow,-.018*brow)
        out["snout"]=st(zero,zero,-.12*step(-1.223,-1.44,z)*step(2.42,2.29,y))
        out["broad"]=st(x*.21*step(2.41,2.225,y),zero,zero)
        out["ears"]=st(sx*.126,.07+zero,zero)*step(.351,.461,ax)[:,None]*step(2.494,2.36,y)[:,None]
        cheek=g((.285,2.219,-1.16),(.12,.133,.206))
        out["fat"]=st(.131*sx*cheek,-.131*g((.08,2.017,-1.17),(.217,.123,.27)),zero)
        out["thin"]=st(-.086*sx*cheek,.024*cheek,zero)
    if part!="body": return out
    waist=g((0,1.482,.107),(.713,.491,.555))
    belly=g((0,1.37,-.234),(.456,.46,.437))
    shoulder=g((.632,1.927,-.317),(.273,.324,.277))
    trunk=step(.51,.91,y)*(1.-step(2.09,2.46,y))*step(.79,.456,ax)
    neck=g((.207,2.16,-.579),(.25,.28,.333))
    out["heavy"]=st(.216*x*trunk,-.091*belly,-.156*belly)
    out["fat"]=st(x*.869*waist+sx*.13*shoulder,-.253*belly,.13*waist-.616*belly)
    rib=g((.331,1.699,-.302),(.178,.26,.33))*np.cos((y+.73*z)*31.)
    out["thin"]=st(x*(-.38*waist-.216*trunk)+.036*rib*sx,.051*waist,.23*belly-.035*rib)
    out["brawn"]=st(.171*shoulder*sx+.092*neck*sx,.112*shoulder+.127*neck,
                      -.185*g((.31,1.783,-.696),(.30,.3,.28)))
    for a,b,width in [(SH,EL,.399),(EL,WR,.305),(HP,KN,.387),(KN,HK,.288)]:
        rel=st(ax,y,z)-a
        t=clamp((rel*(b-a)).sum(1)/np.dot(b-a,b-a))
        d=rel-(b-a)*t[:,None]
        d[:,0]*=sx
        mask=np.exp(-(length(d)/width)**6)*step(.08,.31,ax)*step(.94,.56,t)
        out["fat"]+=.237*d*mask[:,None]
        out["thin"]-=.32*d*mask[:,None]
        out["brawn"]+=d*(mask*(.13+.61*np.exp(-((t-.404)/.256)**2)))[:,None]
    return out


def coat():
    data=[]
    for part in ("body","mane","tail"):
        if part=="body": v,n,q=field(trunk,(-1.19,.02,-1.11),(1.19,2.87,1.25),.044)
        if part=="mane": v,n,q=field(mane,(-.76,1.693,-1.46),(.76,3.187,-.29),.032)
        if part=="tail": v,n,q,t=tail_mesh()
        x,y,z=v.T
        ax,sx=abs(x),np.sign(x)
        zero=x*0.
        st=lambda a,b,c: np.stack([a,b,c],1)
        if part=="body":
            bi,bw=weights(v)
            light=step(-.36,-.829,n[:,2])*step(.59,.26,ax)*step(.94,1.45,y)
            stripe=zero
            u,w=z+.308,y-1.947
            radius=np.hypot(u,w)
            a=np.arctan2(w,u)
            mark=step(.55,.74,ax)*step(.32,.259,radius)*step(.029,.006,abs((radius+.023*a+.061)%.141-.0705))
            l=(.26+.101*step(.52,.71,ax)+.058*light)*step(.31,.645,y)*(1.-.55*step(.39,.21,radius))
            comb=st(.19*x,-1.+zero,.32+zero)
        if part=="mane":
            beard=step(2.16,2.036,y)*step(-.887,-1.135,z)
            bi,bw=rigid(np.where(beard>.51,6,5))
            light=clamp(.87+.16*n[:,1]+.135*beard)
            stripe=mark=zero
            crest=step(2.523,2.812,y)
            l=.281+crest*.278+beard*.137
            l*=1.-.91*step(-1.081,-1.262,z)*step(2.22,2.39,y)
            l*=1.-step(.25,.135,ax)*step(-1.08,-1.19,z)*step(2.025,2.107,y)*step(2.374,2.19,y)
            comb=st(sx*(.73+.64*crest),-.91+2.49*crest,.59+crest-.156*beard)
        if part=="tail":
            b=np.clip(np.searchsorted(PIVOT,t)-1,0,6)
            names=np.array([NAMES.index("tail"+str(i+1)) for i in range(7)])
            bi,bw=rigid(names[b])
            blend=step(.0,1.,(t-PIVOT[b])/np.maximum(.001,PIVOT[np.minimum(6,b+1)]-PIVOT[b]))
            bi[:,1]=names[np.minimum(6,b+1)]
            bw[:,0],bw[:,1]=1.-blend,blend
            length_along=np.cumsum(np.linalg.norm(np.diff(spiral(t),axis=0,prepend=spiral(t[:1])),axis=1))
            stripe=step(-.68,.74,np.cos(length_along*4.76))*.837
            light=step(.854,.992,t)
            mark=zero
            l=(.354-.194*t)*step(.015,.107,t)
            comb=unit(spiral(t+.01)-spiral(t-.01))
        comb=unit(comb-n*(comb*n).sum(1)[:,None])
        color=np.stack([.894+.081*n[:,1],light,stripe,mark],1)
        data.append((v,n,q,bi,bw,comb,l,color,shapes(v,part)))
    v,n,_,bi,bw,comb,l,col,_=[np.concatenate(a) if k not in (2,8) else None for k,a in enumerate(zip(*data))]
    q=np.concatenate([a[2]+sum(len(b[0]) for b in data[:i]) for i,a in enumerate(data)])
    S={k:np.concatenate([a[8][k] for a in data]) for k in KEYS}
    d=dict(vertex=v,normal=n,index=tris(q).reshape(-1,1),bones=bi,weights=bw,color=col,
           tangent=np.c_[comb,np.ones(len(v))],custom0=np.c_[v,np.minimum(.113,l*.35)],
           custom1=np.zeros((len(v),4)),custom2=np.c_[comb,np.zeros(len(v))])
    for i,k in enumerate(KEYS): d[f"blend{i+1}"]=S[k]
    f=strands(v,n,comb,q,l,col,bi,bw,S,1.,cover=5.1)
    # Die Längsrichtung und der Ansatz bleiben, die Federkante wird schmaler.
    strips=f['vertex'].reshape(-1,2,3)
    mid=strips.mean(1,keepdims=True)
    strips[:]=mid+.677*(strips-mid)
    return d,f


def material(d,i,points,bi,bw,tint,part="",uv=None,rp=None):
    v,n,q=points
    values=dict(vertex=v,normal=n,index=tris(q).reshape(-1,1),bones=bi,weights=bw,
                color=tint,custom0=np.c_[v,np.zeros(len(v))] if rp is None else rp)
    if uv is not None: values["uv"]=uv
    if part:
        for j,(k,a) in enumerate(shapes(v,part).items()):
            if np.any(a): values[f"blend{j+1}"]=a
    d.update({"s%d_"%i+k:x for k,x in values.items()})


def details(d):
    # Gesicht mit echten Augenhöhlen, Mundspalte und einer nach links gezogenen Lippe.
    v,n,q=field(face,(-.604,1.94,-1.605),(.604,2.86,-.711),.018)
    x,y,z=v.T
    ax=abs(x)
    b=np.where((y<mouth(v))&(z< -1.097),6,5)
    b=np.where(ax>.354,np.where(x>0,10,18),b)
    material(d,2,(v,n,q),*rigid(b),np.ones((len(v),4)),"face")
    v,n,q=field(smile_teeth,(-.271,2.095,-1.499),(.271,2.253,-1.25),.01)
    material(d,4,(v,n,q),*rigid(np.full(len(v),5)),np.ones((len(v),4)),"teeth")

    v,n,q=field(gloves,(-1.093,-.061,-1.182),(1.093,.575,.892),.024)
    x,y,z=v.T
    hand=z<0.
    ids=np.where(x>0,14,22)+np.where(hand,0,3)
    bi,bw=rigid(ids)
    finger=np.where(abs(x)<.601,4,np.clip(np.rint((abs(x)-.632)/.092),0,3)).astype(int)
    bi[:,1]=30+finger+np.where(x>0,0,5)
    bw[:,1]=step(.245,.148,y)*hand
    bw[:,0]=1.-bw[:,1]
    h,m,r=field(horns,(-.491,2.477,-1.327),(.491,3.414,-.714),.019)
    b,w=rigid(np.full(len(h),5))
    tint=np.zeros((len(v)+len(h),4))
    tint[len(v):,0]=1.
    material(d,1,(np.r_[v,h],np.r_[n,m],np.r_[q,r+len(v)]),np.r_[bi,b],np.r_[bw,w],tint)

    u,w=np.meshgrid(np.linspace(0,2*np.pi,27),np.linspace(0,np.pi,15))
    unit_eye=np.stack([np.sin(w)*np.cos(u),np.sin(w)*np.sin(u),-np.cos(w)],-1).reshape(-1,3)
    k=np.array([j*27+i for j in range(14) for i in range(26)])
    q=np.stack([k,k+1,k+28,k+27],1)
    count=len(unit_eye)
    sp=np.tile(unit_eye,(2,1))
    sign=np.repeat([1.,-1.],count)
    v=sp*.079+EYE*np.c_[sign,np.ones((count*2,2))]
    material(d,3,(v,sp,np.r_[q,q+count]),*rigid(np.repeat([11,19],count)),np.ones((count*2,4)),
             uv=sp[:,:2],rp=np.c_[sp,sign])


def export():
    d,f=coat()
    details(d)
    d["joint_pos"]=np.array([j[2] for j in J])
    d["joint_parent"]=np.array([[NAMES.index(j[1]) if j[1] else -1] for j in J],np.int32)
    # Die Gelenknamen und Gewichte bleiben. Zwischen Knöchel und Schulter
    # strecken sich die Glieder, Gesicht und Hände behalten die Detailkoordinaten.
    for obj in [d,f]:
        for key,a in obj.items():
            if not (key.endswith("vertex") or key=="joint_pos"): continue
            x,y,z=a.T
            a[:,1]+=.421*step(.078,1.93,y)
    OUT.mkdir(exist_ok=True,parents=True)
    for name,obj in [("ringel",d),("ringel_fell",f)]:
        for k,a in obj.items():
            assert np.isfinite(a).all(),k
            obj[k]=a.astype(np.float32 if a.dtype.kind=="f" else np.int32)
        assert np.allclose(obj["weights"].sum(1),1.,atol=.0001)
        print(name,len(obj["vertex"]),len(obj["index"])//3,NAMES)
        save(str(OUT/(name+".omgm")),**obj)
        (OUT/(name+".names")).write_bytes("\n".join(NAMES).encode("utf-8"))


if __name__=="__main__":
    export()
