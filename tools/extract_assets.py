# Pull the ASSETS sprite/tile metadata out of game/index.html into godot/data/assets.json
import re,json,sys,os
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
s=open(os.path.join(root,'game/index.html'),encoding='utf-8').read()
m=re.search(r'/\*ASSETS_BEGIN\*/const ASSETS=(.*?);/\*ASSETS_END\*/',s,re.S)
A=json.loads(m.group(1))
os.makedirs(os.path.join(root,'godot/data'),exist_ok=True)
open(os.path.join(root,'godot/data/assets.json'),'w').write(json.dumps(A,separators=(',',':')))
print('assets.json',len(json.dumps(A))//1024,'KB')
