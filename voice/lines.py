"""엠버폴 목소리 대본: 게임 코드에서 대사를 모아 배역(cast.json)·감정 태그(tags.json)를 붙임. 파일 이름 = 글의 md5 앞 10자리
python3 voice/lines.py list|todo|say"""
import re,json,hashlib,os,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));V=R+'/voice'
g=open(R+'/godot/scripts/game.gd').read();t=open(R+'/godot/scripts/tales.gd').read();px=open(R+'/godot/scripts/pxstory.gd').read()
S=r'"((?:[^"\\]|\\.)*)"';un=lambda s:s.replace('\\n','\n').replace('\\"','"')
vid=lambda s:hashlib.md5(s.encode()).hexdigest()[:10]
Q={'healer':'1.healer','captain':'1.captain','smith':'1.smith','caravan':'1.caravan','dye':'2.dye','smith2':'2.smith','magic':'2.magic','water':'2.water','potion3':'3.chief','captain3':'3.captain','netgran':'3.netgran','magic3':'3.magic','chief':'3.chief'}
qn=lambda n:Q.get(n) or n[-1]+'.'+n[:-1]
def lines():
    L=[];add=lambda who,s:L.append([who,un(s)])
    for m in re.finditer(r'^\s+\["s_\w+", '+S,px,re.M): add('narr',m[1])
    add('narr',re.search(r'const P := \[\["s_\w+", '+S,px)[1]);L.insert(0,L.pop())
    own={}
    for m in re.finditer(r'^const QUESTS\d? := \[(.*?)^\]',g,re.S|re.M):
        for l in m[1].split('\n'):
            k=re.search(r'"k":"(\w+)"',l)
            if not k: continue
            n=re.search(r'"npc":"(\w*)"',l)[1];own[k[1]]=qn(n) if n else {'tower':'lian','summoner':'yujin'}[k[1]]
            add(own[k[1]],re.search(r'"d":\['+S,l)[1])
    i=g.index('const THANKS');own['shell']='3.potion'
    for m in re.finditer(r'"(\w+)": '+S,g[i:g.index('}',i)]): add(own[m[1]],m[2])
    for who,k in [('2.ferry','바다 건너 젖은'),('1.caravan','고갯길이 아직'),('3.chief','조개등이군'),('3.magic','불은 붙였는데'),('2.smith','녹임솥이 있어야'),('2.smith','자루와 눈돌이'),('1.healer','나무패에 새겨진')]:
        add(who,re.search(r'_say\("('+k+r'(?:[^"\\]|\\.)*)"',g)[1])
    j=g.index('func _ending');e=g[j:g.index('\n\tP.q.oven',j)]
    for m in re.finditer(r'\[(y|ov), "[^"]*", '+S+r'\]',e):
        if m[2]!='…….': add('yeoni' if m[1]=='y' else 'elder',m[2])
    s=t[t.index('const SAY'):t.index('const MEMO')];act=0
    for l in s.split('\n'):
        a=re.match(r'\t(\d): \{',l);act=int(a[1]) if a else act
        a=re.match(r'\t\t"(\w+)": (.*)',l)
        if a:
            for x in re.findall(S,a[2]):
                if re.search('[가-힣]',x): add('elder' if a[1]=='elder' else f'{act}.{a[1]}',x)
    for x in re.findall(r'\["([ab]\d+)", "[^"]*", '+S,t): add('memo.'+x[0],x[1])
    B=json.load(open(V+'/boss.json'))             # 우두머리 말: 화면 글 속의 따옴표 안
    for who,x in B: assert '\\"'+x+'\\"' in g,x; add(who,x)
    return L
def full():
    C=json.load(open(V+'/cast.json'));T=json.load(open(V+'/tags.json')) if os.path.exists(V+'/tags.json') else {};O=[]
    for who,s in lines():
        k=vid(s);tg=T.get(k,'').split('|');x=s.replace('\n',' ').replace('"','')
        if len(tg)>1:
            i=x.find('…',1);x=x[:i].rstrip()+f' [{tg[1]}] '+x[i:].lstrip() if i>0 else x
        O.append({'id':k,'who':who,'voice':C[who],'text':s,'say':(f'[{tg[0]}] ' if tg[0] else '')+x})
    return O
if __name__=='__main__':
    O=full();V_={}
    for o in O: V_.setdefault(o['voice'],[]).append(o)
    if sys.argv[1]=='list':
        for i,o in enumerate(O): print(i,o['who'],o['text'].replace('\n',' '))
    else:
        for v,L in V_.items():
            L=[o for o in L if sys.argv[1]=='say' or not os.path.exists(f"{R}/godot/audio/voice/{o['id']}.ogg")]
            if L: print('##',v,len(L));print(' [long pause] '.join(o['say'] for o in L))
