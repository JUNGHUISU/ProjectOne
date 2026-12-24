"""Original, editable placeholder pixel art. Run with Pillow only if replacing assets."""
from PIL import Image, ImageDraw
from pathlib import Path
import random
root=Path(__file__).parent
def art(name, draw, size=16):
    im=Image.new("RGBA",(size,size),(0,0,0,0)); d=ImageDraw.Draw(im); draw(d); im.save(root/f"{name}.png")
def floor(d):
    d.rectangle((0,0,15,15),fill="#41494b")
    d.line((0,15,15,15),fill="#303739"); d.line((15,0,15,14),fill="#333b3d")
    d.line((2,4,6,4,6,7,10,7),fill="#505759")
    d.point((10,11),fill="#626363"); d.point((3,12),fill="#303637")
def wall(d):
    d.rectangle((0,0,15,15),fill="#22292c")
    d.rectangle((0,0,15,10),fill="#596162")
    d.line((0,0,15,0),fill="#7a8080"); d.line((0,5,15,5),fill="#343b3e")
    d.line((5,1,5,4),fill="#383e40"); d.line((11,6,11,10),fill="#343b3e")
    d.rectangle((0,11,15,12),fill="#353f42")
def player(d):
    d.ellipse((2,12,14,15),fill="#202b2e")
    d.rectangle((5,10,7,14),fill="#465a48"); d.rectangle((9,10,11,14),fill="#465a48")
    d.rectangle((3,6,12,11),fill="#85936a"); d.rectangle((5,7,10,11),fill="#536647")
    d.rectangle((5,2,10,6),fill="#b7a68b"); d.rectangle((3,1,12,4),fill="#697c58")
    d.rectangle((4,4,11,5),fill="#253e42"); d.rectangle((7,8,13,9),fill="#b2b8ae")
    d.rectangle((11,7,14,8),fill="#3c494c"); d.point((7,2),fill="#a4ad7d")
def dog(d):
    d.ellipse((1,12,14,15),fill="#1b2324"); d.rectangle((3,7,11,11),fill="#915c54")
    d.rectangle((2,10,4,14),fill="#62413f"); d.rectangle((10,10,12,14),fill="#62413f")
    d.rectangle((10,4,14,9),fill="#aa7368"); d.rectangle((10,2,11,5),fill="#643e42")
    d.rectangle((13,5,14,5),fill="#f6d077"); d.rectangle((0,5,2,7),fill="#7e514d")
def cat(d):
    d.ellipse((2,12,14,15),fill="#1b2324"); d.rectangle((3,8,11,12),fill="#81758e")
    d.rectangle((10,5,14,10),fill="#9e8fa7"); d.polygon([(10,6),(10,2),(12,5)],fill="#776778")
    d.polygon([(12,5),(14,2),(14,7)],fill="#776778"); d.point((13,7),fill="#f4d079")
    d.line((3,9,1,6,3,3),fill="#a091b3",width=2); d.rectangle((4,12,5,14),fill="#655b70")
def bird(d):
    d.ellipse((1,12,14,15),fill="#222b2b"); d.polygon([(0,8),(6,5),(8,8),(15,4),(13,12),(6,13)],fill="#718c8e")
    d.rectangle((8,3,11,7),fill="#98a8a0"); d.polygon([(11,5),(15,6),(11,7)],fill="#d1ab66")
    d.point((10,4),fill="#f5d47d"); d.rectangle((5,12,6,14),fill="#9e805c")
def civilian(d):
    d.ellipse((3,12,13,15),fill="#202628"); d.rectangle((5,9,8,14),fill="#75676c"); d.rectangle((9,10,11,14),fill="#483f46")
    d.polygon([(4,6),(11,5),(13,10),(5,12)],fill="#966c59"); d.rectangle((6,1,11,5),fill="#a3936f")
    d.rectangle((7,3,8,3),fill="#ebcb73"); d.rectangle((10,3,10,3),fill="#e9cc77"); d.line((3,6,1,11),fill="#b59c78",width=2)
def boss(d):
    d.ellipse((1,12,14,15),fill="#23292a"); d.rectangle((3,8,12,13),fill="#9e5149")
    d.rectangle((2,11,4,14),fill="#653937"); d.rectangle((11,11,13,14),fill="#653937")
    for x,y in [(1,3),(6,1),(11,3)]:
        d.rectangle((x,y,x+3,y+5),fill="#c27b68"); d.rectangle((x,y-1 if y else y,x+1,y+1),fill="#753b3b")
        d.point((x+2,y+2),fill="#ffda79"); d.rectangle((x+1,y+5,x+3,y+6),fill="#5e3634")
def chest(d):
    d.rectangle((2,6,13,13),fill="#282f30"); d.rectangle((2,4,13,10),fill="#92764e")
    d.rectangle((2,4,13,5),fill="#c3a36c"); d.rectangle((4,5,5,12),fill="#505b5b"); d.rectangle((10,5,11,12),fill="#505b5b")
    d.rectangle((7,8,8,10),fill="#e1c071")
def rubble(d):
    d.polygon([(1,12),(4,6),(7,8),(11,4),(15,12)],fill="#737876")
    d.line((2,10,5,8,7,10,10,6),fill="#a0a19a",width=2)
    d.rectangle((8,12,14,13),fill="#4e5555")
def door(d):
    d.rectangle((1,1,14,14),fill="#303a3c"); d.rectangle((3,2,12,13),fill="#82795a")
    d.rectangle((5,3,10,7),fill="#34484a"); d.point((10,10),fill="#e1cc85")
def barrel(d):
    d.ellipse((4,2,11,5),fill="#d48c5d"); d.rectangle((4,4,11,13),fill="#985244"); d.ellipse((4,11,11,14),fill="#78413d"); d.rectangle((4,6,11,7),fill="#434a49"); d.rectangle((4,10,11,11),fill="#434a49")
def loot(d):
    d.rectangle((4,7,11,13),fill="#b4a16f"); d.rectangle((5,5,10,7),fill="#7e916f"); d.rectangle((7,8,8,12),fill="#526b5e")
def exit(d):
    d.rectangle((2,2,13,13),fill="#273e39"); d.rectangle((3,3,12,12),outline="#6da78a")
    d.polygon([(5,7),(9,7),(9,5),(12,8),(9,11),(9,9),(5,9)],fill="#95d0a3")
def warehouse(d):
    d.rectangle((1,1,14,14),fill="#58615e"); d.rectangle((2,3,13,13),fill="#776b50")
    for x in (3,9):
        for y in (4,9):
            d.rectangle((x,y,x+4,y+3),fill="#b09560"); d.line((x,y,x+4,y),fill="#dec58c")
def medical(d):
    d.rectangle((1,1,14,14),fill="#6e817a"); d.rectangle((3,3,12,12),fill="#b5c6b8")
    d.rectangle((6,4,9,11),fill="#a85d50"); d.rectangle((4,6,11,9),fill="#a85d50")
def workshop(d):
    d.rectangle((1,1,14,14),fill="#55605c"); d.rectangle((2,3,13,11),fill="#87948e")
    d.line((4,9,11,4),fill="#dfbc77",width=3); d.rectangle((2,12,13,14),fill="#333f3b")
for name, fn in list(globals().items()):
    if name in ('floor','wall','player','dog','cat','bird','civilian','boss','chest','rubble','door','barrel','loot','exit','warehouse','medical','workshop'):
        art(name,fn)
