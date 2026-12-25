"""Escreve os .import com compressao/mipmaps certos antes da primeira importacao."""
import os,glob
D='../game/tex/'
for f in glob.glob(D+'*.png'):
    b=os.path.basename(f)[:-4]; imp=f+'.import'
    if os.path.exists(imp): continue
    mode,nm,mip=2,2,'true'
    if b=='terrain_n': nm=1
    if b in('feathers','noise','waves','control','branch','leaves','tufts') or b.startswith('imp'): mode=0
    open(imp,'w').write(f'''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode={mode}
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map={nm}
compress/channel_pack=0
mipmaps/generate={mip}
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
''')
