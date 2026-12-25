import numpy as np
from scipy.spatial.transform import Rotation as Ro
class B:
    def __init__(s,f):
        L=open(f).read().split('\n');s.n=[];s.off=[];s.par=[];s.ch=[];st=[];i=0;end=False
        while not L[i].strip().startswith('MOTION'):
            t=L[i].split();i+=1
            if not t: continue
            if t[0] in('ROOT','JOINT'):
                s.n.append(t[1]);s.par.append(st[-1] if st else -1);st.append(len(s.n)-1);s.off.append(None);s.ch.append([])
            elif t[0]=='End': st.append('E')
            elif t[0]=='}': st.pop()
            elif t[0]=='OFFSET' and st[-1]!='E': s.off[st[-1]]=[float(x) for x in t[1:4]]
            elif t[0]=='CHANNELS': s.ch[st[-1]]=t[2:]
        s.off=np.array(s.off);s.N=int(L[i+1].split()[1]);s.dt=float(L[i+2].split()[2])
        s.M=np.array([[float(x) for x in l.split()] for l in L[i+3:] if l.strip()])
    def fk(s,step=4):
        M=s.M[::step];F=len(M);R=[];P=[];c=0
        for j,ch in enumerate(s.ch):
            pos=np.tile(s.off[j],(F,1)).astype(float);ax='';an=[]
            for k in ch:
                if k.endswith('position'): pos[:,'XYZ'.index(k[0])]=M[:,c] 
                else: ax+=k[0];an.append(M[:,c])
                c+=1
            r=Ro.from_euler(ax,np.array(an).T,degrees=True)
            p=s.par[j]
            if p<0: R.append(r);P.append(pos)
            else: R.append(R[p]*r);P.append(P[p]+R[p].apply(s.off[j]))
        return R,np.stack(P,1)
