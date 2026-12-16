"""Export combat frames and walls from the installed Android game's original sheets."""
import io
import sys
import zipfile
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
kinds = 'fork sling giant thief bomber digger balloon chef nurse plane prop pot kite mop pig egret witch fan dog cat_spatula cat_pan cat_king colonel'.split()
sheet = Image.new('RGBA', (1024,1024))
with zipfile.ZipFile(sys.argv[1]) as bundle:
    def load(name):
        return Image.open(io.BytesIO(bundle.read('base/assets/duck/assets/'+name+'.webp'))).convert('RGBA')
    for row,kind in enumerate(kinds):
        src = load('u_'+kind)
        cw,ch=src.width//21,src.height//8
        for face in range(8):
            for phase,frame in enumerate((4,8,12,14)):
                cell=src.crop((frame*cw,face*ch,(frame+1)*cw,(face+1)*ch))
                cell.thumbnail((30,30),Image.Resampling.LANCZOS)
                sheet.paste(cell,((face*4+phase)*32+(32-cell.width)//2,32*row+1))
    for level in range(1,7):
        for i,part in enumerate(('post','linkx','linky')):
            cell=load('w_'+str(level)+'_'+part)
            cell.thumbnail((46,46),Image.Resampling.LANCZOS)
            sheet.paste(cell,((level-1)*144+i*48+1,769))
sheet.save(root/'art/Nova-Duck-Store-Troops.png',optimize=True)
