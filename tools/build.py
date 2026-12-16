"""Build the Studio place from source and the uploaded sprite atlas."""
from pathlib import Path
import json
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"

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
    for name in ("Catalog","Battle"):
        script(shared,"ModuleScript",name,code(name))
    script(shared,"ModuleScript","Rules",code("Rules"))
    regions=json.loads((ART/"regions.json").read_text())
    entries=[f"{key}={{{','.join(map(str, rect))}}}" for key, rect in regions.items()]
    script(shared,"ModuleScript","Art","return {"+",".join(entries)+"}")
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
