"""Build game/img/*.png atlases + metadata from Flare (CC-BY-SA 3.0) art.
Usage: python3 tools/build_assets.py <path-to-flare-game/mods/fantasycore>
Writes game/img/*.png and injects metadata into game/index.html between /*ASSETS_BEGIN*/ and /*ASSETS_END*/."""
import sys, os, json, re
from PIL import Image
SRC = sys.argv[1]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'game', 'img'); os.makedirs(OUT, exist_ok=True)
SPR_SCALE = 0.6   # flare art is 3x of our 64x32 tile; keep 1.8x of world px
TILE_SCALE = 0.75 # tiles kept at 2.25x of world px
_imgs = {}
def load(p):
    if p not in _imgs: _imgs[p] = Image.open(os.path.join(SRC, p)).convert('RGBA')
    return _imgs[p]

def parse_anim(path, want):
    """returns {anim:{n,d,t,frames:{(i,dir):(img,x,y,w,h,ox,oy)}}}"""
    out = {}; cur = None; img = None; named = {}
    for line in open(os.path.join(SRC, path)):
        line = line.strip()
        if line.startswith('image='):
            v = line[6:].split(',')
            if len(v) > 1: named[v[1]] = v[0]
            img = v[0]; continue
        m = re.match(r'\[(\w+)\]', line)
        if m: cur = m.group(1); 
        if m and cur in want: out[cur] = {'n': 0, 'd': 0, 't': 'looped', 'frames': {}}; continue
        if cur not in out: continue
        a = out[cur]
        if line.startswith('frames='): a['n'] = int(line[7:])
        elif line.startswith('duration='): a['d'] = int(re.sub(r'\D', '', line[9:]))
        elif line.startswith('type='): a['t'] = line[5:]
        elif line.startswith('frame='):
            parts = line[6:].split(','); v = list(map(int, parts[:8]))
            im = named.get(parts[8], img) if len(parts) > 8 else img
            a['frames'][(v[0], v[1])] = (im, v[2], v[3], v[4], v[5], v[6], v[7])
    return out

class Packer:
    def __init__(self, maxw=2048): self.items = []; self.maxw = maxw
    def add(self, key, im): self.items.append((key, im))
    def pack(self, name):
        items = sorted(self.items, key=lambda t: -t[1].size[1])
        x = y = rowh = 0; pos = {}
        for key, im in items:
            w, h = im.size
            if x + w > self.maxw: x = 0; y += rowh + 1; rowh = 0
            pos[key] = (x, y, w, h); x += w + 1; rowh = max(rowh, h)
        H = y + rowh + 1; W = self.maxw if y else x
        sheet = Image.new('RGBA', (max(W, 1), max(H, 1)), (0, 0, 0, 0))
        for key, im in items: sheet.paste(im, pos[key][:2])
        sheet.save(os.path.join(OUT, name + '.png'), optimize=True)
        return pos

def sprite(name, path, want, scale=SPR_SCALE, last_only=False):
    anims = parse_anim(path, want); pk = Packer(); meta = {}
    cache = {}
    for an, a in anims.items():
        fr = []
        for d in range(8):
            row = []
            for i in range(a['n']):
                f = a['frames'].get((i, d)) or a['frames'].get((i, 0))
                if not f: continue
                img, x, y, w, h, ox, oy = f
                key = (img, x, y, w, h)
                if key not in cache:
                    c = load(img).crop((x, y, x + w, y + h))
                    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
                    cache[key] = (len(cache), c.resize((nw, nh), Image.LANCZOS))
                    pk.add(cache[key][0], cache[key][1])
                row.append([cache[key][0], round(ox * scale, 1), round(oy * scale, 1)])
            fr.append(row)
        meta[an] = {'n': a['n'], 'd': a['d'], 't': a['t'], 'f': fr}
    pos = pk.pack(name)
    for an in meta:
        meta[an]['f'] = [[list(pos[k]) + [ox, oy] for (k, ox, oy) in row] for row in meta[an]['f']]
    return {'img': 'img/' + name + '.png', 'a': meta}

def tiles(name, defs, ids, scale=TILE_SCALE):
    T = {}; img = None
    for line in open(os.path.join(SRC, 'tilesetdefs', defs)):
        line = line.strip()
        if line.startswith('img='): img = line[4:]
        if line.startswith('tile='):
            v = list(map(int, line[5:].split(',')[:7])); T[v[0]] = (img,) + tuple(v[1:])
    pk = Packer(); meta = {}
    for i in ids:
        img, x, y, w, h, ox, oy = T[i]
        c = load(img).crop((x, y, x + w, y + h)).resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)
        pk.add(i, c); meta[i] = (round(ox * scale, 1), round(oy * scale, 1))
    pos = pk.pack(name)
    return {'img': 'img/' + name + '.png', 't': {str(i): list(pos[i]) + list(meta[i]) for i in ids}}

def loot(names):
    pk = Packer(1024); meta = {}
    for n in names:
        a = parse_anim('animations/loot/%s.txt' % n, ['power'])['power']
        f = a['frames'][(a['n'] - 1, 0)]; img, x, y, w, h, ox, oy = f
        c = load(img).crop((x, y, x + w, y + h)); c = c.resize((max(1, round(w * .5)), max(1, round(h * .5))), Image.LANCZOS)
        pk.add(n, c); meta[n] = (round(ox * .5, 1), round(oy * .5, 1))
    pos = pk.pack('loot')
    return {'img': 'img/loot.png', 'l': {n: list(pos[n]) + list(meta[n]) for n in names}}

MON_ANIMS = ['stance', 'run', 'swing', 'shoot', 'cast', 'hit', 'die']
A = {'spr': {}, 'hero': {}, 'heroF': {}}
for key, f in [('zombie', 'zombie'), ('skel', 'skeleton'), ('archer', 'skeleton_archer'), ('imp', 'skeleton_mage'),
               ('bat', 'fire_ant'), ('brute', 'minotaur'), ('boss', 'wyvern_fire')]:
    A['spr'][key] = sprite('m_' + key, 'animations/enemies/%s.txt' % f, MON_ANIMS)
for key, f in [('merchant', 'wandering_trader'), ('elder', 'guild_man'), ('captain', 'knight'), ('smith', 'peasant_man2'), ('wp', 'return_obelisk1')]:
    A['spr'][key] = sprite('n_' + key, 'animations/npcs/%s.txt' % f, ['stance'])
HERO_ANIMS = ['stance', 'run', 'swing', 'hit', 'die', 'cast', 'block']
for p in ['head_short', 'default_chest', 'cloth_shirt', 'leather_chest', 'chain_cuirass', 'plate_cuirass', 'default_legs', 'cloth_pants',
          'leather_pants', 'chain_greaves', 'plate_greaves', 'default_feet', 'leather_boots', 'chain_boots', 'plate_boots', 'default_hands',
          'leather_gloves', 'chain_gloves', 'plate_gauntlets', 'leather_hood', 'chain_coif', 'plate_helm', 'dagger', 'shortsword', 'hand_axe',
          'longsword', 'war_hammer', 'greatsword', 'buckler', 'shield', 'kite_shield']:
    A['hero'][p] = sprite('h_' + p, 'animations/avatar/male/%s.txt' % p, HERO_ANIMS)
for p in ['head_long', 'default_chest', 'leather_chest', 'chain_cuirass', 'plate_cuirass', 'leather_pants', 'leather_boots', 'default_hands',
          'shortbow', 'leather_hood', 'chain_coif', 'plate_helm']:
    A['heroF'][p] = sprite('f_' + p, 'animations/avatar/female/%s.txt' % p, ['stance', 'run', 'shoot', 'hit', 'die'])
A['tiles'] = {
  'dungeon': tiles('t_dungeon', 'tileset_dungeon.txt', [16,17,18,19,36,37,38,39,40,41,42,43,44,45,46,47, 64,68,96,98,100,102,104,106,108, 65,69,97,99,101,103,105,107,109,
      73,77,66,67, 128,129,144,145,146,147,151,160,161,162,163,176,177,178,179,180,181,182,183,194,197,199,265,284,286]),
  'grass': tiles('t_grass', 'tileset_grassland.txt', list(range(16,48)) + [48,52,49,53,56,60,50,51,54,55,58,62] + list(range(112,128)) +
      [128,129,130,131,132,133,134,135,136,137,72,75,76,77,96,97,98,99,100,101,102,103,104,107,138,139,140,141,142,143]),
}
A['loot'] = loot(['dagger','shortsword','hand_axe','longsword','war_hammer','greatsword','leather_armor','steel_armor','clothes','buckler',
                  'shield','boots','belt','ring','gem','scroll','hp_potion','mp_potion','coins5','coins25','coins100','pouch'])
ic = load('images/icons/icons.png'); ic.save(os.path.join(OUT, 'icons.png'), optimize=True)
A['icons'] = 'img/icons.png'
js = json.dumps(A, separators=(',', ':'))
idx = os.path.join(ROOT, 'game', 'index.html'); s = open(idx).read()
s = re.sub(r'/\*ASSETS_BEGIN\*/.*?/\*ASSETS_END\*/', lambda m: '/*ASSETS_BEGIN*/const ASSETS=' + js + ';/*ASSETS_END*/', s, flags=re.S)
open(idx, 'w').write(s)
tot = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT))
print('assets', len(os.listdir(OUT)), 'files', round(tot / 1e6, 1), 'MB; meta', round(len(js) / 1e3), 'KB')
