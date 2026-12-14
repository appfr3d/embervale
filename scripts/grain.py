"""Generate repeatable terrain noise channels (requires Pillow)."""
from PIL import Image
from random import Random
rng=Random(372)
def noise(s):
    return Image.frombytes('L',(s,s),rng.randbytes(s*s)).resize((256,256), Image.Resampling.BICUBIC)
Image.merge('RGB',[noise(i) for i in (7,37,256)]).save('art/grain.png')
