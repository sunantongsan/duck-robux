"""Build the self-contained Studio place from source and original game sprites."""
from pathlib import Path
import json
import xml.etree.ElementTree as ET
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"

def picture(key):
    if key == "tile":
        image = Image.new("RGBA", (128, 72))
        draw = ImageDraw.Draw(image)
        draw.polygon([(1,35),(64,1),(127,35),(127,39),(64,71),(1,39)], fill="#567743")
        draw.polygon([(1,34),(64,1),(127,34),(64,67)], fill="#9abc72", outline="#82a660",width=2)
        return image
    image = Image.open(ART / (key+".webp")).convert("RGBA")
    return image.crop(image.getchannel("A").getbbox())

def encode(image, size):
    image=image.copy()
    image.thumbnail((size,size),Image.Resampling.LANCZOS)
    pixels=image.load()
    colors=image.convert("RGB").quantize(colors=120)
    palette=colors.getpalette()
    encoded=bytes(colors.getpixel((x,y))+1 if pixels[x,y][3]>=72 else 0
                  for y in range(image.height) for x in range(image.width))
    return "{w=%d,h=%d,p=%s,d=%s}" % (image.width,image.height,
        json.dumps(bytes(palette).hex()),json.dumps(encoded.hex()))

def instance(parent, cls, name):
    obj=ET.SubElement(parent,"Item",{"class":cls,"referent":"RBX"+name})
    props=ET.SubElement(obj,"Properties")
    ET.SubElement(props,"string",name="Name").text=name
    return obj,props

def script(parent,cls,name,source):
    _,props=instance(parent,cls,name)
    ET.SubElement(props,"ProtectedString",name="Source").text=source

def main():
    root=ET.Element("roblox",version="4")
    shared,_=instance(root,"ReplicatedStorage","ReplicatedStorage")
    instance(shared,"RemoteEvent","DuckCommand")
    code=lambda name:(ROOT/"src"/(name+".lua")).read_text()
    script(shared,"ModuleScript","Rules",code("Rules"))
    sprites=["hq","pump","tank","camp","tower","flame","lookout","colonel","duck","tile"]
    art,props=instance(shared,"ModuleScript","Art")
    ET.SubElement(props,"ProtectedString",name="Source").text=(
        "local t={} for _,m in ipairs(script:GetChildren()) do t[m.Name]=require(m) end return t")
    for key in sprites:
        img=picture(key)
        data="return {full="+encode(img,144)+",small="+encode(img,26)+"}"
        script(art,"ModuleScript",key,data)
    script(shared,"ModuleScript","Premium",code("Premium"))
    script(shared,"ModuleScript","Sprites",code("Sprites"))
    server,_=instance(root,"ServerScriptService","ServerScriptService")
    script(server,"Script","BaseService",code("Server"))
    starter,_=instance(root,"StarterPlayer","StarterPlayer")
    scripts,_=instance(starter,"StarterPlayerScripts","StarterPlayerScripts")
    script(scripts,"LocalScript","DuckVillage",code("Client"))
    ET.indent(root)
    ET.ElementTree(root).write(ROOT/"Nova-Duck-Roblox.rbxlx",encoding="utf-8",xml_declaration=False)
if __name__=="__main__":
    main()
