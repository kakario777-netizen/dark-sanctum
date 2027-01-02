"""일레븐랩스 진행 답(JSON) → 줄마다 잘라 godot/audio/voice/<번호>.ogg.  python3 voice/cut.py 답1.json 답2.json …"""
import sys,os,json,re,subprocess,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));from lines import full,R
SR=32000;OUT=R+'/godot/audio/voice';RAW=os.environ.get('RAW','/tmp/voice_raw');os.makedirs(OUT,exist_ok=True);os.makedirs(RAW,exist_ok=True)
nm=lambda s:re.sub(r'[^가-힣]','',re.sub(r'\[[^\]]*\]','',s))
K={}
for o in full(): K[(o['voice'],nm(o['say']))]=o
def db_(x):
    H=SR//100;n=len(x)//H;return 10*np.log10((x[:n*H].reshape(n,H)**2).mean(1)+1e-12)
def save(x,o,dst):
    H=SR//100;d=db_(x);pk=np.percentile(d,95);on=np.where(d>max(pk-38,-58))[0];x=x[max(0,on[0]-5)*H:(on[-1]+20)*H];d=db_(x)
    T=-22 if 'whisper' in o['say'] or 'hushed' in o['say'] else -18.5 if 'shout' in o['say'] else -20
    v=d[d>d.max()-24];x=x*10**((T-10*np.log10((10**(v/10)).mean()))/20)
    if np.abs(x).max()>.85: x=np.where(np.abs(x)>.6,np.sign(x)*(.6+.3*np.tanh((np.abs(x)-.6)/.3)),x)
    f=min(len(x)//4,SR//50);x[:f]*=np.linspace(0,1,f);x[-f:]*=np.linspace(1,0,f)
    subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','2',dst],input=x.astype(np.float32).tobytes(),check=True);return len(x)/SR
SKIP={'416533b005':22.6}      # 대본에 없는 말이 앞에 덧붙은 줄: 시작 자리(초)
done={};W=[];HAND=json.load(open(R+'/voice/hand.json'))      # 시간표(words)가 안 온 것은 손으로 정한 자리
for f in sys.argv[1:]:
    D=json.load(open(f));U={g['generation_id']:g['download_url'] for g in D['generation_links']}
    for m in D['media']:
        g=m['generation_id'];a=f'{RAW}/{g}.mp3'
        if not os.path.exists(a): subprocess.run(['curl','-sSfL','--retry','3','-o',a,U[g]],check=True)
        x=np.frombuffer(subprocess.run(['ffmpeg','-nostdin','-v','error','-i',a,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).copy()
        P=re.split(r' \[(?:long )?pause\] ',m['prompt']);d=db_(x);seg=[[]];tag=False
        for w in m.get('words',[]):
            t=w['text']
            if t in('[pause]','pause]'): seg.append([]);tag=False;continue
            if t.startswith('['): tag=not t.endswith(']');continue
            if tag: tag=not t.endswith(']');continue
            if nm(t): seg[-1].append(w)
        assert g in HAND or len(P)==1 or len(seg)==len(P),(len(seg),len(P),m['prompt'][:60]);cut=[0]
        if g in HAND: cut+=[int(v*100) for v in HAND[g]]
        else:
         for a_,b_ in zip(seg,seg[1:]):
            lo=int((a_[-1]['start']+.12)*100);hi=max(lo+5,int((b_[0]['start']+.25)*100));q=d[lo:hi];th=max(q.min()+8,-55);run=best=0;at=lo+int(q.argmin())
            for i,v in enumerate(q):
                run=run+1 if v<th else 0
                if run>best: best=run;at=lo+i-run//2
                if best>=20 and v>=th: break      # 첫 쉬는 자리에서 자름: 웃음·한숨은 다음 줄로
            if best<12: W.append(('틈 짧음',best,a_[-1]['text'],b_[0]['text']))
            cut.append(at)
        cut.append(len(d))
        for i,p in enumerate(P):
            o=K[(m['voice']['voice_id'],nm(p))];c0=int(SKIP.get(o['id'],cut[i]/100)*100);s=save(x[c0*SR//100:cut[i+1]*SR//100].copy(),o,f"{OUT}/{o['id']}.ogg");n=len(nm(p));done[o['id']]=s
            if s/n>.38 or s/n<.095: W.append((o['who'],round(s,1),n,o['text'][:40]))
miss=[o['text'][:30] for o in full() if not os.path.exists(f"{OUT}/{o['id']}.ogg")]
print('줄',len(done),'초',round(sum(done.values())),'빠짐',miss);print(*W,sep='\n')
