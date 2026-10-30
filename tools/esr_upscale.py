import zipfile,pickle,numpy as np,sys,os,time
from PIL import Image
class _Unp(pickle.Unpickler):
    def __init__(s,f,z,pre):super().__init__(f);s.z=z;s.pre=pre
    def find_class(s,mod,name):
        if name=='_rebuild_tensor_v2':
            def rb(st,off,size,stride,*a):
                arr=st[off:off+int(np.prod(size))] if size else st[off:off+1]
                return np.lib.stride_tricks.as_strided(arr,shape=size,strides=[x*4 for x in stride]).copy()
            return rb
        if name in('FloatStorage',):return 'f'
        if mod=='collections' and name=='OrderedDict':import collections;return collections.OrderedDict
        if mod=='torch' and name.endswith('Storage'):return name
        return super().find_class(mod,name)
    def persistent_load(s,pid):
        _,typ,key,loc,n=pid
        return np.frombuffer(s.z.read(f'{s.pre}/data/{key}'),dtype=np.float32)
def load(p):
    z=zipfile.ZipFile(p);pre=z.namelist()[0].split('/')[0]
    d=_Unp(z.open(f'{pre}/data.pkl'),z,pre).load()
    return d.get('params_ema',d.get('params',d))
W=load(sys.argv[1] if len(sys.argv)>1 and sys.argv[1].endswith('.pth') else '/tmp/claude-0/esr/x4.pth')
def conv(x,k,lr=False):
    w=W[k+'.weight'];b=W[k+'.bias'];C,H,Wd=x.shape;O=w.shape[0]
    xp=np.pad(x,((0,0),(1,1),(1,1)),mode='constant')
    cols=np.lib.stride_tricks.sliding_window_view(xp,(3,3),axis=(1,2))  # C,H,W,3,3
    cols=cols.transpose(0,3,4,1,2).reshape(C*9,H*Wd)
    y=(w.reshape(O,C*9)@cols).reshape(O,H,Wd)+b[:,None,None]
    if lr:np.maximum(y,y*.2,out=y)
    return y
def rdb(x,p):
    c1=conv(x,p+'.conv1',1);c2=conv(np.concatenate([x,c1]),p+'.conv2',1);c3=conv(np.concatenate([x,c1,c2]),p+'.conv3',1)
    c4=conv(np.concatenate([x,c1,c2,c3]),p+'.conv4',1);c5=conv(np.concatenate([x,c1,c2,c3,c4]),p+'.conv5');return c5*.2+x
nb=len({k.split('.')[1] for k in W if k.startswith('body.')})
def net(img):  # img: 3,H,W float 0-1
    f=conv(img,'conv_first');b=f
    for i in range(nb):
        o=rdb(rdb(rdb(b,f'body.{i}.rdb1'),f'body.{i}.rdb2'),f'body.{i}.rdb3');b=o*.2+b
    f=f+conv(b,'conv_body')
    f=conv(f.repeat(2,1).repeat(2,2),'conv_up1',1);f=conv(f.repeat(2,1).repeat(2,2),'conv_up2',1)
    return np.clip(conv(conv(f,'conv_hr',1),'conv_last'),0,1)
def up(arr,T=112,P=8):  # arr H,W,3 float
    H,Wd,_=arr.shape;out=np.zeros((H*4,Wd*4,3),np.float32)
    for y0 in range(0,H,T):
        for x0 in range(0,Wd,T):
            ya,xa=max(0,y0-P),max(0,x0-P);yb,xb=min(H,y0+T+P),min(Wd,x0+T+P)
            r=net(arr[ya:yb,xa:xb].transpose(2,0,1).astype(np.float32)).transpose(1,2,0)
            out[y0*4:min(H,y0+T)*4,x0*4:min(Wd,x0+T)*4]=r[(y0-ya)*4:(y0-ya)*4+(min(H,y0+T)-y0)*4,(x0-xa)*4:(x0-xa)*4+(min(Wd,x0+T)-x0)*4]
    return out
def upfile(src,dst):
    im=Image.open(src);t=time.time()
    if im.mode in('RGBA','LA','P'):
        im=im.convert('RGBA');a=np.asarray(im).astype(np.float32)/255
        rgb=a[...,:3]*a[...,3:4]+ (1-a[...,3:4])*0  # premult on black
        # unpremultiplied colour bleed for edges
        o=up(a[...,:3])
        if a.shape[0]*a.shape[1]<70000: al=up(np.repeat(a[...,3:4],3,2))[...,:1]
        else: al=(np.asarray(Image.fromarray((a[...,3]*255).astype(np.uint8)).resize((a.shape[1]*4,a.shape[0]*4),Image.LANCZOS)).astype(np.float32)/255)[...,None]
        res=np.concatenate([o,al],2)
        Image.fromarray((res*255+.5).astype(np.uint8),'RGBA').save(dst)
    else:
        a=np.asarray(im.convert('RGB')).astype(np.float32)/255
        Image.fromarray((up(a)*255+.5).astype(np.uint8)).save(dst,quality=92)
    print(src,im.size,'->',dst,round(time.time()-t,1),'s',flush=True)
if __name__=='__main__':
    for s in sys.argv[1:]:
        if s.endswith('.pth'):continue
        src,dst=s.split('=');upfile(src,dst)
