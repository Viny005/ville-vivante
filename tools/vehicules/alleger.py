"""Allège un GLB sans toucher aux maillages : JPEG pour les textures opaques, palette pour les masques.
Usage : python3 alleger.py entree.glb sortie.glb [--teintable]
--teintable ramène la peinture à un blanc sali, que le jeu teinte avec la couleur de carrosserie voulue."""
import io, json, struct, sys
import numpy as np
from PIL import Image


def convertir(nom, donnees, teintable):
    im = Image.open(io.BytesIO(donnees))
    if im.mode == 'P' and 'transparency' in im.info:
        im = im.convert('RGBA')
    if teintable and nom.endswith('peinture'):
        a = np.asarray(im.convert('RGB')).astype(np.float32)
        base = np.median(a.reshape(-1, 3), axis=0)
        im = Image.fromarray(np.clip(a / base * 236, 0, 255).astype(np.uint8))
    alpha = im.mode == 'RGBA' and im.getextrema()[3][0] < 250
    tampon = io.BytesIO()
    if alpha:
        im.quantize(256, method=Image.Quantize.FASTOCTREE).save(tampon, 'PNG')
        return tampon.getvalue(), 'image/png'
    im = im.convert('RGB')
    if nom.endswith('_orm') or nom.startswith('teeth'):
        im.thumbnail((1024, 1024) if nom.endswith('_orm') else (512, 512), Image.LANCZOS)
    im.save(tampon, 'JPEG', quality=88)
    return tampon.getvalue(), 'image/jpeg'


def alleger(entree, sortie, teintable=False):
    b = open(entree, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    corps = b[28 + n:]
    images = {im['bufferView']: im for im in j.get('images', [])}
    neuf = bytearray()
    for i, vue in enumerate(j['bufferViews']):
        o = vue.get('byteOffset', 0)
        morceau = corps[o:o + vue['byteLength']]
        if i in images:
            d, mime = convertir(images[i]['name'], morceau, teintable)
            if len(d) < len(morceau) or teintable:
                morceau = d
                images[i]['mimeType'] = mime
        neuf += b'\0' * (-len(neuf) % 4)
        vue['byteOffset'] = len(neuf)
        vue['byteLength'] = len(morceau)
        neuf += morceau
    neuf += b'\0' * (-len(neuf) % 4)
    j['buffers'][0]['byteLength'] = len(neuf)
    s = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
    s += b' ' * (-len(s) % 4)
    with open(sortie, 'wb') as f:
        f.write(b[:8] + struct.pack('<III', 28 + len(s) + len(neuf), len(s), 0x4E4F534A) + s
                + struct.pack('<II', len(neuf), 0x004E4942) + neuf)
    print(sortie, len(b) // 1024, '->', (28 + len(s) + len(neuf)) // 1024, 'Ko')


if __name__ == '__main__':
    alleger(sys.argv[1], sys.argv[2], '--teintable' in sys.argv)
