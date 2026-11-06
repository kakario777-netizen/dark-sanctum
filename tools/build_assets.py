"""Build game/img/*.png atlases + metadata from Flare (CC-BY-SA 3.0) art.
Usage: python3 tools/build_assets.py <path-to-flare-game/mods/fantasycore>
Writes game/img/*.png and injects metadata into game/index.html between /*ASSETS_BEGIN*/ and /*ASSETS_END*/."""
import sys, os, json, re
from PIL import Image
SRC = sys.argv[1]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'game', 'img'); os.makedirs(OUT, exist_ok=True)
SPR_SCALE = 0.9   # flare art is 3x of our 64x32 tile; keep 2.7x of world px (sharp on QHD phones)
TILE_SCALE = 1.0  # tiles kept at native 3x of world px
LOOT_SCALE = 0.75
MAXH = 4096       # GPU-safe page height
EXT = '.webp'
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
        x = y = rowh = 0; pos = {}; page = 0; pages = [[]]; dims = []
        for key, im in items:
            w, h = im.size
            if x + w > self.maxw: x = 0; y += rowh + 1; rowh = 0
            if y + h > MAXH:
                dims.append((self.maxw, y)); page += 1; pages.append([]); x = y = rowh = 0
            pos[key] = (x, y, w, h, page); pages[page].append((key, im)); x += w + 1; rowh = max(rowh, h)
        dims.append((self.maxw if (y or page) else x, y + rowh + 1))
        urls = []
        for pi, its in enumerate(pages):
            W, H = dims[pi]; sheet = Image.new('RGBA', (max(W, 1), max(H, 1)), (0, 0, 0, 0))
            for key, im in its: sheet.paste(im, pos[key][:2])
            fn = name + ('' if pi == 0 else '_%d' % pi) + EXT
            sheet.save(os.path.join(OUT, fn), quality=90, method=5) if EXT == '.webp' else sheet.save(os.path.join(OUT, fn), optimize=True)
            urls.append('img/' + fn)
        self.urls = urls if len(urls) > 1 else urls[0]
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
        meta[an]['f'] = [[list(pos[k][:4]) + [ox, oy, pos[k][4]] for (k, ox, oy) in row] for row in meta[an]['f']]
    return {'img': pk.urls, 'a': meta}

def tiles(name, defs, ids, scale=TILE_SCALE):
    T = {}; img = None
    for line in open(os.path.join(SRC, 'tilesetdefs', defs)):
        line = line.strip()
        if line.startswith('img='): img = line[4:]
        if line.startswith('tile='):
            v = list(map(int, line[5:].split(',')[:7])); T[v[0]] = (img,) + tuple(v[1:])
    pk = Packer(); meta = {}
    if ids is None: ids = sorted(T)
    for i in ids:
        img, x, y, w, h, ox, oy = T[i]
        c = load(img).crop((x, y, x + w, y + h)).resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)
        pk.add(i, c); meta[i] = (round(ox * scale, 1), round(oy * scale, 1))
    pos = pk.pack(name)
    return {'img': pk.urls, 't': {str(i): list(pos[i][:4]) + list(meta[i]) + [pos[i][4]] for i in ids}}

def loot(names):
    pk = Packer(1024); meta = {}
    for n in names:
        a = parse_anim('animations/loot/%s.txt' % n, ['power'])['power']
        f = a['frames'][(a['n'] - 1, 0)]; img, x, y, w, h, ox, oy = f
        c = load(img).crop((x, y, x + w, y + h)); c = c.resize((max(1, round(w * LOOT_SCALE)), max(1, round(h * LOOT_SCALE))), Image.LANCZOS)
        pk.add(n, c); meta[n] = (round(ox * LOOT_SCALE, 1), round(oy * LOOT_SCALE, 1))
    pos = pk.pack('loot')
    return {'img': pk.urls, 'l': {n: list(pos[n][:4]) + list(meta[n]) for n in names}}

MON_ANIMS = ['stance', 'run', 'swing', 'shoot', 'cast', 'hit', 'die']
A = {'spr': {}, 'hero': {}, 'heroF': {}}
for key, f in [('zombie', 'zombie'), ('skel', 'skeleton'), ('archer', 'skeleton_archer'), ('imp', 'skeleton_mage'),
               ('bat', 'fire_ant'), ('brute', 'minotaur'), ('boss', 'wyvern_fire'),
               # 디아2 액트1 대응 (3단계): 폴른=고블린, 폴른 주술사=고블린 정예, 가시쥐=작은 개미귀신, 굶주린 송장=검은 좀비,
               # 달 부족=홉고블린, 해골 병사(약)=약한 해골, 묘비=저주받은 무덤
               ('fallen', 'goblin'), ('fshaman', 'goblin_elite'), ('qrat', 'antlion_small'), ('zdark', 'zombie_dark'),
               ('goat', 'hobgoblin'), ('goatarch', 'hobgoblin_archer'), ('skelw', 'skeleton_weak'), ('grave', 'cursed_grave')]:
    A['spr'][key] = sprite('m_' + key, 'animations/enemies/%s.txt' % f, MON_ANIMS)
for key, f in [('merchant', 'wandering_trader'), ('elder', 'guild_man'), ('captain', 'knight'), ('smith', 'peasant_man2'), ('wp', 'return_obelisk1'),
                 ('healer', 'peasant_woman1'), ('caravan', 'peasant_man1')]:
    A['spr'][key] = sprite('n_' + key, 'animations/npcs/%s.txt' % f, ['stance'])
HERO_ANIMS = ['stance', 'run', 'swing', 'hit', 'die', 'cast', 'block']
for p in ['head_short', 'default_chest', 'cloth_shirt', 'leather_chest', 'chain_cuirass', 'plate_cuirass', 'default_legs', 'cloth_pants',
          'leather_pants', 'chain_greaves', 'plate_greaves', 'default_feet', 'leather_boots', 'chain_boots', 'plate_boots', 'default_hands',
          'leather_gloves', 'chain_gloves', 'plate_gauntlets', 'leather_hood', 'chain_coif', 'plate_helm', 'dagger', 'shortsword', 'hand_axe',
          'longsword', 'war_hammer', 'greatsword', 'buckler', 'shield', 'kite_shield']:
    A['hero'][p] = sprite('h_' + p, 'animations/avatar/male/%s.txt' % p, HERO_ANIMS)
# 여성 레이어: 용병 + 디아2 타락한 로그(검은 사냥꾼·창잡이·순찰자, 피의 까마귀)
for p in ['head_long', 'default_chest', 'leather_chest', 'chain_cuirass', 'plate_cuirass', 'leather_pants', 'leather_boots', 'default_hands',
          'shortbow', 'leather_hood', 'chain_coif', 'plate_helm', 'longbow', 'shortsword', 'greatstaff', 'leather_gloves', 'mage_hood', 'mage_vest', 'mage_skirt']:
    A['heroF'][p] = sprite('f_' + p, 'animations/avatar/female/%s.txt' % p, ['stance', 'run', 'shoot', 'swing', 'cast', 'hit', 'die'])
A['tiles'] = {
  'dungeon': tiles('t_dungeon', 'tileset_dungeon.txt', None),
  'grass': tiles('t_grass', 'tileset_grassland.txt', None),
  'cave': tiles('t_cave', 'tileset_cave.txt', None),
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

# ---------------- UI pieces (Flare menus, CC-BY-SA 3.0) ----------------
import numpy as np
UI = os.path.join(OUT, 'ui'); os.makedirs(UI, exist_ok=True)
M = lambda p: load('images/menus/' + p)
def save(im, n): im.save(os.path.join(UI, n), optimize=True)
save(M('character.png'), 'panel.png')
save(M('tab_active.png'), 'header.png'); save(M('tab_inactive.png'), 'header2.png')
b = M('buttons/button_default.png'); hh = b.height // 4
for i, n in enumerate(['btn', 'btn_dn', 'btn_hi', 'btn_dis']): save(b.crop((0, i * hh, b.width, (i + 1) * hh)), n + '.png')
for src, n in [('buttons/button_plus.png', 'plus'), ('buttons/button_x.png', 'x')]:
    bb = M(src); h4 = bb.height // 4; save(bb.crop((0, 0, bb.width, h4)), n + '.png'); save(bb.crop((0, h4 * 2, bb.width, h4 * 3)), n + '_hi.png')
save(M('slot_empty.png'), 'slot.png'); save(M('slot_selected.png'), 'slot_sel.png')
t = M('tooltips.png'); save(t.resize((512, 512), Image.LANCZOS), 'tip.png')
for n in ['bar_hp', 'bar_mp', 'bar_hp_background', 'bar_xp', 'bar_xp_background', 'bar_enemy_hp', 'bar_enemy_hp_background', 'minimap', 'portrait_border', 'dialog_box']:
    save(M(n + '.png'), n + '.png')
tr = M('actionbar_trim.png')
save(tr.crop((706, 14, 764, 70)), 'knot.png')
for i, n in enumerate(['ico_char', 'ico_inv', 'ico_skill', 'ico_quest']): save(tr.crop((963 + i * 64, 7, 1023 + i * 64, 66)), n + '.png')
bgj = Image.open(os.path.join(SRC, 'images/menus/backgrounds/dungeon.jpg')).convert('RGB'); bgj.thumbnail((1600, 1600)); bgj.save(os.path.join(UI, 'title.jpg'), quality=82)
# stone strip texture for the action bar, cut from the panel's inner leather/stone
pc = M('character.png'); stone = pc.crop((60, 300, 580, 420)).convert('RGB')
arr = np.asarray(stone).astype(np.float32) * 0.7; Image.fromarray(arr.clip(0, 255).astype('uint8')).save(os.path.join(UI, 'stone.jpg'), quality=85)
# procedural bronze ring for orbs and round buttons
S = 512; y, x = np.mgrid[0:S, 0:S].astype(np.float32); cx = cy = (S - 1) / 2; r = np.hypot(x - cx, y - cy) / (S / 2)
ang = np.arctan2(y - cy, x - cx)
ring = ((r > 0.80) & (r < 0.995)).astype(np.float32)
# bevel: light from top-left
shade = 0.55 + 0.45 * np.cos(ang + 2.35) * np.where(r > 0.9, 1, -1)
band = np.clip(1 - np.abs(r - 0.9) / 0.095, 0, 1) ** 0.6
notch = 0.85 + 0.15 * (np.cos(ang * 24) > 0.6)
groove = 1 - 0.55 * np.exp(-((r - 0.9) / 0.012) ** 2)
lum = (0.35 + 0.65 * band) * shade * notch * groove
col = np.stack([lum * 214, lum * 170, lum * 104, ring * 255], -1)
inner = (r <= 0.80) & (r > 0.76); col[inner] = [10, 8, 6, 255]
img = Image.fromarray(np.clip(col, 0, 255).astype('uint8'), 'RGBA').resize((256, 256), Image.LANCZOS); save(img, 'ring.png')
print('ui pieces', len(os.listdir(UI)))
# --- cleanup pass: blank the stat boxes painted into character.png, crop the enemy bar frame ---
pc = M('character.png').copy(); patch = pc.crop((10, 360, 630, 605)); pc.paste(patch, (10, 55)); save(pc, 'panel.png')
eb = M('bar_enemy_hp_background.png').crop((0, 32, 256, 64)); save(eb, 'bar_enemy_hp_background.png')
print('ui cleanup done')

# ---------------- skill icons: Painterly Spell Icons by J. W. Bjerk (eleazzaar), CC-BY-SA 3.0 ----------------
PAINT = os.environ.get('PAINTERLY', '/tmp/claude-0/ext/painterly_all')
SKI = {'bash': 'slice-orange-3', 'shout': 'horror-red-3', 'whirl': 'wind-red-3', 'leap': 'explosion-orange-3', 'portal': 'rip-sky-3', 'heal': 'heal-jade-3', 'guard': 'protect-red-3', 'haste': 'haste-fire-3'}
for k, n in SKI.items():
    p = os.path.join(PAINT, n + '.jpg')
    if os.path.exists(p): Image.open(p).convert('RGB').resize((128, 128), Image.LANCZOS).save(os.path.join(UI, 'sk_' + k + '.jpg'), quality=90)
# ---------------- spell effects (Flare powers) ----------------
FX = {}
for n in ['cleave', 'quake', 'blast', 'fireball', 'shield_orange', 'heal', 'runes_orange', 'spark_red', 'spark_orange', 'plasmaball', 'thunderstrike', 'sparkle', 'dark_mist']:
    FX[n] = sprite('fx_' + n, 'animations/powers/%s.txt' % n, ['power'], scale=SPR_SCALE)
# ---------------- HUD statues from the dungeon tileset ----------------
TD = {}; timg = None
for line in open(os.path.join(SRC, 'tilesetdefs', 'tileset_dungeon.txt')):
    line = line.strip()
    if line.startswith('img='): timg = line[4:]
    if line.startswith('tile='): v = list(map(int, line[5:].split(',')[:7])); TD[v[0]] = (timg,) + tuple(v[1:])
for tid, n in [(130, 'statue_l'), (199, 'beast_l')]:
    im, x, y, w, h, ox, oy = TD[tid]; c = load(im).crop((x, y, x + w, y + h)); save(c, n + '.png'); save(c.transpose(Image.FLIP_LEFT_RIGHT), n.replace('_l', '_r') + '.png')
A['fx'] = FX
js = json.dumps(A, separators=(',', ':'))
s = open(idx).read(); s = re.sub(r'/\*ASSETS_BEGIN\*/.*?/\*ASSETS_END\*/', lambda m: '/*ASSETS_BEGIN*/const ASSETS=' + js + ';/*ASSETS_END*/', s, flags=re.S); open(idx, 'w').write(s)
print('fx + skill icons done', len(FX))

# ---- HD overrides: Real-ESRGAN x4 upscaled UI/icon art (tools/ui_hd), so phone QHD screens stay crisp ----
HD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ui_hd')
if os.path.isdir(HD):
    import shutil
    for f in os.listdir(HD):
        dst = os.path.join(OUT, 'icons.png') if f == 'icons.png' else os.path.join(UI, f)
        shutil.copy(os.path.join(HD, f), dst)
    print('hd overrides', len(os.listdir(HD)))
