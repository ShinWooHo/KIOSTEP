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


def logo(src, dst, size=SIZE):
    im = Image.open(src).convert('RGBA')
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
        logo(photos[key], '%s/assets/brand/%s.png' % (APP, brand))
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
