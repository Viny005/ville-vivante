"""Generate original tileable grayscale surface textures. No external assets."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

N=512
out=Path(__file__).parent
rng=np.random.default_rng(4318)
def noise(n):
    field=rng.uniform(0,255,(n,n)).astype('uint8')
    # Wrap interpolation at the border to produce seamlessly tiled patterns.
    f=np.pad(field,((1,1),(1,1)),mode='wrap')
    img=Image.fromarray(f).resize((N+2*N//n,N+2*N//n),Image.Resampling.BICUBIC)
    m=N//n
    return np.asarray(img.crop((m,m,m+N,m+N)),dtype=float)/255-.5

def save(name, value, height, strength):
    rgb=np.round(np.clip(value,0,1)*255).astype('uint8')
    Image.fromarray(rgb).convert('RGB').save(out/f"{name}_color.png",optimize=True)
    dx=(np.roll(height,-1,1)-np.roll(height,1,1))*strength
    dy=(np.roll(height,-1,0)-np.roll(height,1,0))*strength
    length=np.sqrt(dx**2+dy**2+1)
    normal=np.stack([-.5*dx/length+.5,.5*dy/length+.5,.5/length+.5],axis=2)
    Image.fromarray(np.round(normal*255).astype('uint8')).save(out/f"{name}_normal.png",optimize=True)
fine=noise(256)
sand=noise(128);grit=noise(64);mid=noise(24);mottled=noise(8);coarse=noise(4)
save("asphalt",.80+.35*fine+.20*sand+.20*mid+.18*coarse,.65*fine+.2*sand+.15*grit,2.4)
save("plaster",.87+.16*fine+.18*grit+.29*mid+.35*mottled+.21*coarse,.20*fine+.20*grit+.38*mid+.18*mottled,2.6)
save("concrete",.88+.20*fine+.15*sand+.18*mid+.32*mottled,.30*sand+.27*grit+.35*mid,2.1)
save("foliage",.86+.25*fine+.20*grit+.22*mid+.25*mottled,.10*fine+.35*mid,1.3)
