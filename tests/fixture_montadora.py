"""Synthetic local inputs only. Runs the real archive loop; no PoB labels or real builds."""
import json, math, pathlib, struct, sys
root=pathlib.Path(sys.argv[1]);root.mkdir(parents=True,exist_ok=True)
slots=["Helmet","Body Armour","Gloves","Boots","Amulet","Ring 1","Ring 2","Belt","Flask 1","Flask 2","Charm 1","Charm 2"]
items="".join(f'<Item id="{i+1}">\nRarity: RARE\nFixture Item {i}\nFixture Base\n+10 life\n</Item>\n' for i in range(len(slots)))
sets="".join(f'<Slot name="{slot}" itemId="{i+1}"/>\n' for i,slot in enumerate(slots))
xml=f'<PathOfBuilding><Build className="FixtureClass" ascendClassName="FixtureAsc" level="50"/><Tree nodes="1"/><Skills><Skill enabled="true"><Gem enabled="true" nameSpec="FixtureSkill" skillId="Fixture"/></Skill></Skills><Items>{items}<ItemSet>{sets}</ItemSet></Items></PathOfBuilding>'
(root/"doador.xml").write_text(xml)
(root/"manifest.txt").write_text("doador.xml\tDPS=1\tEHP=1\n")
(root/"ancora.txt").write_text("Fixture Anchor\nFixture Base\n+10 life\n")
vocab={k:[] for k in ("classes","ascendencias","gems","slots","raridades","bases","mods","nos")}
vocab["dim"]=1
vocab["layout"]={k:0 for k in ("classe","ascendencia","nivel","nos","gems","skillPrincipal","slotRaridade","bases","mods")}
vocab["layout"]["modsValor"]=1
(root/"vocab.json").write_text(json.dumps(vocab))
# TNIM1 serialized synthetic constant prediction; no model or data fetched.
def u32(n): return struct.pack("<I",n)
fields=[]
for i in range(5):
    for key,shape,value in [("l1.weight",(1,256),0),("l1.bias",(256,),0),("l2.weight",(256,128),0),("l2.bias",(128,),0),("l3.weight",(128,2),0),("l3.bias",(2,),[math.log(30001),math.log(9001)])]:
        name=f"net{i}.{key}".encode();count=math.prod(shape)
        vals=([value]*count if isinstance(value,(int,float)) else value)
        fields.append(u32(len(name))+name+b"\x04"+u32(len(shape))+b"".join(map(u32,shape))+struct.pack("<"+"f"*count,*vals))
(root/"weights.bin").write_bytes(b"TNIM1"+u32(len(fields))+b"".join(fields))
