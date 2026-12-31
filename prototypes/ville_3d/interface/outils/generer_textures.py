"""Textures originales (natte tressée, papier) et variantes de décor. NumPy + Pillow."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance
R = Path(__file__).resolve().parent.parent; rng = np.random.default_rng(7)

def bruit(n, k):
    a = rng.integers(0, 256, (k, k), dtype=np.uint8)
    return np.asarray(Image.fromarray(a).resize((n, n), Image.BICUBIC), np.float32)/255

def natte(n=2048, brins=64):
    """Natte en brins plats, armure sergé 2/2, bandes colorées fanées."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); p = n/brins
    i, j = (x//p).astype(int), (y//p).astype(int); u, v = (x % p)/p, (y % p)/p
    trame = ((i+j) % 4) < 2                      # brin horizontal au-dessus
    trav = np.where(trame, v, u); lon = np.where(trame, ((x+(j % 4)*p) % (2*p))/(2*p), ((y+(i % 4)*p) % (2*p))/(2*p))
    profil = np.clip(1-np.abs(trav*2-1)**6, 0, 1); haut = profil*(.55+.45*np.sin(np.pi*np.clip(lon, 0, 1)))
    base = np.array([176, 150, 104], np.float32); pal = {0: base, 1: np.array([122, 46, 38]), 2: np.array([40, 74, 62]), 3: np.array([198, 152, 52])}
    motif = np.zeros(brins, int); motif[[6, 7, 8, 10, 12, 13, 14]] = [1, 1, 1, 3, 1, 1, 1]; motif[[38, 39, 41, 42, 44, 45]] = [2, 2, 3, 3, 2, 2]
    t = np.stack([pal[k] for k in range(4)])
    coul = np.where(trame[..., None], base, t[motif[i]])
    var = rng.normal(1, .07, (brins, brins)); brin = np.where(trame, var[j, 0*i], var[0*j, i])
    fibre = np.where(trame, bruit(n, 8)[y.astype(int), x.astype(int)], 0)
    grain = rng.normal(0, 1, (n, n)).astype(np.float32)
    strie = np.where(trame, np.asarray(Image.fromarray(np.uint8(np.clip(128+grain*50, 0, 255))).resize((n//16, n)).resize((n, n)), np.float32), np.asarray(Image.fromarray(np.uint8(np.clip(128+grain*50, 0, 255))).resize((n, n//16)).resize((n, n)), np.float32))/255
    usure = .82+.3*bruit(n, 7); a = coul*(.35+.65*haut[..., None])*brin[..., None]*(.78+.44*strie[..., None])*usure[..., None]*.8
    Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(R/"objets/natte_couleur.webp", quality=88)
    h = haut*6+strie*1.2; dx, dy = np.gradient(h, axis=1), np.gradient(h, axis=0)
    nm = np.dstack([-dx, dy, np.ones_like(h)]); nm /= np.linalg.norm(nm, axis=2, keepdims=True)
    Image.fromarray(np.uint8((nm*.5+.5)*255)).save(R/"objets/natte_normale.webp", quality=90)

def papier(n=1024):
    f = 236+6*bruit(n, 6)+5*bruit(n, 60)+rng.normal(0, 2.2, (n, n)); a = np.dstack([f, f-3, f-14])
    tache = np.clip(bruit(n, 5)-.62, 0, 1)*50; a -= tache[..., None]*np.array([.4, .8, 1.5])
    Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(R/"objets/papier.webp", quality=88)

def decors():
    src = Image.open(R.parent.parent/"akwa/preview/akwa.png").convert("RGB"); W, H = src.size
    jour = src.resize((1920, 1080), Image.LANCZOS); jour.save(R/"decor/akwa_jour.webp", quality=92)
    v = src.crop((742, 330, 742+930, 330+523)).resize((1920, 1080), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.2, 70, 2)); v.save(R/"decor/akwa_vehicule.webp", quality=92)
    # Crépuscule : étalonnage + sources lumineuses peintes sur les zones réellement émissives
    a = np.asarray(jour, np.float32)/255; lum = a.mean(2, keepdims=True)
    y, x = np.mgrid[0:1080, 0:1920].astype(np.float32); k = 1920/W
    nuit = (a**1.55)*np.array([.20, .27, .40])*1.05
    ciel = np.clip((a.min(2)-.68)/.12, 0, 1)*np.clip((560-y)/120, 0, 1)*(x > 1020); ciel = np.asarray(Image.fromarray(np.uint8(ciel*255)).filter(ImageFilter.GaussianBlur(2)), np.float32)[..., None]/255
    teinte = np.array([.10, .15, .26])+np.clip(y/520, 0, 1)[..., None]**2*np.array([.40, .22, .10]); nuit = nuit*(1-ciel)+teinte*ciel*(.6+.5*lum)
    def masque(poly, flou):
        from PIL import ImageDraw
        m = Image.new("L", (1920, 1080)); ImageDraw.Draw(m).polygon([(int(px*k), int(py*k)) for px, py in poly], fill=255)
        return np.asarray(m.filter(ImageFilter.GaussianBlur(flou)), np.float32)[..., None]/255
    vitrine = masque([(60, 180), (350, 230), (350, 535), (66, 560)], 3)
    nuit = nuit*(1-vitrine)+(a**1.15)*np.array([.98, .97, .86])*vitrine
    ens = masque([(62, 68), (380, 160), (380, 232), (62, 165)], 2); nuit = nuit*(1-ens)+a*np.array([.62, .64, .66])*ens
    def halo(px, py, rx, ry, c, f, matiere=True):
        g = np.exp(-(((x-px*k)/(rx*k))**2+((y-py*k)/(ry*k))**2))[..., None]*np.array(c)*f
        return (a*1.25*g) if matiere else g
    nuit += halo(300, 640, 330, 130, (1, .95, .82), 1.0)+halo(520, 700, 260, 160, (1, .93, .78), .45)
    nuit += halo(1080, 560, 270, 230, (1, .72, .38), .62)+halo(1150, 72, 34, 14, (1, .78, .48), 1.0, False)+halo(1150, 72, 170, 130, (1, .62, .3), .20, False)
    for px, py in ((523, 264), (705, 297)): nuit += halo(px, py, 13, 13, (1, .86, .6), .95, False)+halo(px, py, 70, 75, (1, .75, .42), .55)
    for px, py, r in ((1171, 402, 5), (1190, 402, 5), (1205, 396, 3.5), (1217, 396, 3.5), (1247, 396, 3.5), (1259, 396, 3.5), (1378, 408, 4)): nuit += halo(px, py, r, r, (1, .95, .8), 1.2, False)+halo(px, py, r*6, r*4, (1, .85, .6), .28, False)
    for px, py in ((1269, 418), (1325, 418)): nuit += halo(px, py, 6, 4, (1, .1, .05), .9, False)
    nuit += rng.normal(0, .012, (1080, 1920, 1))
    Image.fromarray(np.uint8(np.clip(nuit, 0, 1)*255)).save(R/"decor/akwa_soir.webp", quality=92)

def reflets():
    """Ciel couvert et sol clair, très flous : sert seulement aux reflets des objets posés sur la table."""
    y = np.linspace(0, 1, 256)[:, None, None]; ciel, sol = np.array([196, 206, 214.]), np.array([112, 104, 94.])
    k = 1/(1+np.exp((y-.52)*26)); p = np.repeat(sol+(ciel-sol)*k, 512, 1)
    x = np.linspace(0, 2*np.pi, 512)[None, :, None]; p *= .86+.14*np.cos(x-1.1)
    Image.fromarray(np.uint8(np.clip(p, 0, 255))).save(R/"objets/reflets.webp", quality=90)

if "--decors" in sys.argv:
    (R/"decor").mkdir(exist_ok=True); decors()   # images provisoires, non versionnées
else:
    natte(); papier(); reflets()
