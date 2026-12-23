#!/usr/bin/env python3
"""Construit la version navigateur dans web/dist/ :
  - compile web/belote_web.lpr (et belotecore.pas) avec pas2js ;
  - convertit les images du jeu en WebP, à la taille où elles sont affichées.

Usage : python3 web/build.py --pas2js /chemin/vers/pas2js
Il faut Pillow (pip install pillow)."""
import argparse, os, re, shutil, struct, subprocess, sys, zlib
from PIL import Image

WEB = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(WEB)
DIST = os.path.join(WEB, 'dist')
BUILD = os.path.join(WEB, 'build')

# les figures s'appellent jack_of_spades2.png, etc.
VALEURS = {'7': '7', '8': '8', '9': '9', 'X': '10', 'V': 'jack', 'D': 'queen', 'R': 'king', 'A': 'ace'}
FIGURES = 'VDR'
COULEURS = {'P': 'spades', 'C': 'hearts', 'T': 'clubs', 'K': 'diamonds'}

# image source -> (nom dans dist/img, taille ou None, qualité)
IMAGES = [
    ('mainmenu.png', 'mainmenu.webp', None, 82),
    ('background.png', 'background.webp', None, 78),
    ('tapis.png', 'tapis.webp', None, 85),
    ('une.png', 'une.webp', None, 85),
    ('deux.png', 'deux.webp', None, 85),
    ('compte.png', 'compte.webp', None, 80),
    ('Giovanni.png', 'Giovanni.webp', None, 90),
    ('paul.png', 'paul.webp', None, 90),
    ('maritinel.png', 'maritinel.webp', None, 90),
    ('piq.png', 'piq.webp', None, 95),
    ('coeur.png', 'coeur.webp', None, 95),
    ('trefl.png', 'trefl.webp', None, 95),
    ('carreau.png', 'carreau.webp', None, 95),
]
CARTE = (240, 349)   # deux fois la taille d'affichage dans la main


def webp(src, dst, size, quality):
    im = Image.open(src)
    im = im.convert('RGBA') if im.mode in ('RGBA', 'LA', 'P') else im.convert('RGB')
    if size:
        im = im.resize(size, Image.LANCZOS)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    im.save(dst, 'WEBP', quality=quality, method=6)


def imagelist(lfm, objet):
    """Les images d'un TImageList d'une fiche Lazarus (format « Lz » :
    nombre, largeur, hauteur, taille, puis les pixels BGRA compressés)."""
    s = open(os.path.join(ROOT, lfm), encoding='latin-1').read()
    i = s.index('object ' + objet + ':')
    j = s.index('Bitmap = {', i)
    k = s.index('}', j)
    b = bytes.fromhex(re.sub(r'\s', '', s[j + 10:k]))
    n, w, h = struct.unpack('<III', b[2:14])
    raw = zlib.decompress(b[b.index(b'\x78\xda', 14):])
    return [Image.frombytes('RGBA', (w, h), raw[i * w * h * 4:(i + 1) * w * h * 4], 'raw', 'BGRA')
            for i in range(n)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--pas2js', default='pas2js')
    args = ap.parse_args()

    os.makedirs(BUILD, exist_ok=True)
    os.makedirs(DIST, exist_ok=True)
    cmd = [args.pas2js, '-Tbrowser', '-Jc', '-Jirtl.js', '-O1', '-vew',
           '-Fu' + ROOT, '-FU' + BUILD, '-o' + os.path.join(DIST, 'belote.js'),
           os.path.join(WEB, 'belote_web.lpr')]
    r = subprocess.run(cmd, capture_output=True, text=True)
    out = '\n'.join(l for l in (r.stdout + r.stderr).splitlines()
                    if 'packages/rtl' not in l)   # avertissements de la RTL de pas2js
    print(out)
    if r.returncode != 0:
        sys.exit(r.returncode)

    img = os.path.join(DIST, 'img')
    for src, dst, size, q in IMAGES:
        webp(os.path.join(ROOT, src), os.path.join(img, dst), size, q)
    for v, nv in VALEURS.items():
        for c, nc in COULEURS.items():
            suffixe = '2' if v in FIGURES else ''
            webp(os.path.join(ROOT, 'imagecartes', f'{nv}_of_{nc}{suffixe}.png'),
                 os.path.join(img, 'cartes', v + c + '.webp'), CARTE, 85)
    webp(os.path.join(ROOT, 'imagecartes', 'dos.jpg'), os.path.join(img, 'cartes', 'dos.webp'), CARTE, 85)

    # l'écran des résultats : 0 = dedans, 1 = gagné (unit6.lfm)
    for nom, im in zip(('dedans', 'gagne'), imagelist('unit6.lfm', 'ImageList1')):
        im.convert('RGB').save(os.path.join(img, nom + '.webp'), 'WEBP', quality=82, method=6)

    for f in ('index.html', 'belote.css'):
        shutil.copy(os.path.join(WEB, f), os.path.join(DIST, f))
    total = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(DIST) for f in fs)
    print(f'web/dist: {total // 1024} Ko')


if __name__ == '__main__':
    main()
