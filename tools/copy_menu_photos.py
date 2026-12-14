# 카페 메뉴 사진과 로고를 앱(assets/menu, assets/brand)에 넣는다.
# 사진 파일 이름(확장자 뺀 것)이 메뉴 이름과 같으면 그 메뉴의 사진이 된다.
# 온도를 고르는 메뉴는 "아이스 <이름>" 사진을 기본으로, "핫 <이름>" 사진을 <메뉴 id>-hot.png 로 넣는다.
# 사진은 흰 바탕의 512x512 정사각형으로 맞춘다(앱이 정사각형 칸에 그대로 보여 준다).
# 사용: python tools/copy_menu_photos.py <앱(kiostep_app) 경로> paik=<빽다방 폴더> mega=<메가 폴더> compose=<컴포즈 폴더>
#   폴더 안의 하위 폴더(음료/디저트)까지 뒤지고, 이름에 "로고"가 든 사진은 그 카페 로고로 쓴다.
import io
import os
import re
import sys

from collections import deque

from PIL import Image

APP = sys.argv[1].rstrip('/\\')
FOLDERS = dict(a.split('=', 1) for a in sys.argv[2:])
SIZE = 512

dart = io.open(APP + '/lib/data/mock/mock_cafe_data.dart', encoding='utf-8').read()
items = re.findall(r"MenuItem\(id: '([^']+)', brandId: '([^']+)', categoryId: '[^']+', name: '([^']+)'", dart)


def square(src, dst, size=SIZE):
    im = Image.open(src).convert('RGBA')
    bg = Image.new('RGBA', im.size, (255, 255, 255, 255))
    im = Image.alpha_composite(bg, im).convert('RGB')
    im.thumbnail((size, size), Image.LANCZOS)
    out = Image.new('RGB', (size, size), (255, 255, 255))
    out.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
    out.save(dst, optimize=True)


def strip_bg(im, tol=60, soft=40):
    """테두리에서 이어진 배경색을 투명하게 뺀다. 경계는 색 차이만큼 반투명하게 남긴다."""
    im = im.convert('RGBA'); w, h = im.size; px = im.load()
    def d(a, b): return max(abs(a[0]-b[0]), abs(a[1]-b[1]), abs(a[2]-b[2]))
    alpha = [[255]*w for _ in range(h)]
    seen = [[False]*w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.append((x, 0, px[x, 0])); q.append((x, h-1, px[x, h-1]))
    for y in range(h):
        q.append((0, y, px[0, y])); q.append((w-1, y, px[w-1, y]))
    while q:
        x, y, ref = q.popleft()
        if not (0 <= x < w and 0 <= y < h) or seen[y][x]: continue
        c = px[x, y]
        if c[3] < 20: seen[y][x] = True; alpha[y][x] = 0
        else:
            dist = d(c, ref)
            if dist > tol + soft: continue
            seen[y][x] = True
            if dist > tol:  # 경계: 반투명
                alpha[y][x] = int(255 * (dist - tol) / soft); continue
            alpha[y][x] = 0

        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)): q.append((x+dx, y+dy, ref))
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]; px[x, y] = (r, g, b, min(a, alpha[y][x]))
    return im


def luma_key(im, dark_logo):
    """한 가지 색의 로고만 남기고 배경을 투명하게. dark_logo면 어두운 로고(밝은 배경), 아니면 반대."""
    im = im.convert('RGBA'); px = im.load(); w, h = im.size
    vals = sorted(max(px[x, y][:3]) for x in range(w) for y in range(h))
    lo, hi = vals[len(vals)//50], vals[-len(vals)//50]  # 가장 어두운·밝은 색(튀는 점 빼고)
    # 로고 색: 로고 쪽 끝에 가까운 픽셀들의 평균
    pick = [px[x, y][:3] for x in range(w) for y in range(h)
            if (max(px[x, y][:3]) <= lo + 10 if dark_logo else max(px[x, y][:3]) >= hi - 10)]
    col = tuple(sum(c[i] for c in pick)//len(pick) for i in range(3))
    out = Image.new('RGBA', im.size); op = out.load()
    for y in range(h):
        for x in range(w):
            v = max(px[x, y][:3])
            t = (hi - v) / (hi - lo) if dark_logo else (v - lo) / (hi - lo)
            t = min(1, max(0, (t - 0.15) / 0.7))  # 배경의 얼룩(그라데이션)은 0으로
            op[x, y] = col + (int(255 * t * px[x, y][3] / 255),)
    return out


# 로고 배경을 투명하게 빼서 앱의 카페 색 카드 위에 자연스럽게 올라가게 한다.
#   edge  : 테두리에 이어진 배경(빽다방의 흰 바탕)만 뺀다.
#   dark  : 밝은 배경 위의 어두운 한 색 로고(메가의 노란 바탕 위 검은 컵)만 남긴다.
#   light : 어두운 배경 위의 밝은 한 색 로고(컴포즈의 검은 바탕 위 노란 로고)만 남긴다.
LOGO_MODE = {'paik': 'edge', 'mega': 'dark', 'compose': 'light'}


def logo(src, dst, brand, size=SIZE):
    im = Image.open(src).convert('RGBA')
    mode = LOGO_MODE.get(brand)
    if mode == 'edge':
        im = strip_bg(im)
    elif mode in ('dark', 'light'):
        im = luma_key(im, mode == 'dark')
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(dst, optimize=True)


os.makedirs(APP + '/assets/menu', exist_ok=True)
os.makedirs(APP + '/assets/brand', exist_ok=True)
missing = []
for brand, folder in FOLDERS.items():
    photos = {}
    for root, _, files in os.walk(folder):
        for f in files:
            if f.lower().endswith(('.png', '.jpg', '.jpeg', '.webp')):
                photos[os.path.splitext(f)[0].strip()] = os.path.join(root, f)
    used = set()
    for key in [k for k in photos if '로고' in k]:
        logo(photos[key], '%s/assets/brand/%s.png' % (APP, brand), brand)
        used.add(key)
    for mid, b, name in items:
        if b != brand:
            continue
        if name in photos:
            square(photos[name], '%s/assets/menu/%s.png' % (APP, mid))
            used.add(name)
        elif '아이스 ' + name in photos:
            square(photos['아이스 ' + name], '%s/assets/menu/%s.png' % (APP, mid))
            used.add('아이스 ' + name)
            if '핫 ' + name in photos:
                square(photos['핫 ' + name], '%s/assets/menu/%s-hot.png' % (APP, mid))
                used.add('핫 ' + name)
        else:
            missing.append((brand, name))
    for key in sorted(set(photos) - used):
        print('쓰지 않은 사진', brand, key)
    print(brand, '사진', len(used), '장')
for brand, name in missing:
    print('사진 없는 메뉴', brand, name)
