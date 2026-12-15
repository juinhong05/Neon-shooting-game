"""Architecture, street furniture and weather for the six inside faces."""
from typing import NamedTuple
import math

class Lighting(NamedTuple):
    lamp: str
    lamp_energy: float
    overhead: str
    overhead_energy: float
    fog: str
    density: float
    helmet_energy: float

# All lights are placed in face-local coordinates, so adjacent districts keep
# their own lighting even when both are visible from the same street.
LIGHTING = [
    Lighting("ffc487", 9.0, "7185a8", 0.0, "152332", .028, .48),  # Rainport
    Lighting("ffa467", 6.5, "ffcbaf", 1.8, "4e3540", .006, .83),   # Torii Ward
    Lighting("eff9ff", 2.8, "e2efff", 7.5, "8094a9", .012, .55),  # Frostline
    Lighting("ff8050", 7.5, "ffad77", 3.6, "513331", .010, 1.0),   # Foundry
    Lighting("e1eebc", 3.4, "b7e8c6", 5.6, "466658", .008, .72),   # Canopy
    Lighting("9fb7ff", 5.5, "b3adff", 1.15, "302e52", .005, .95),  # Star Array
]

NAMES = ["Rainport", "Torii Ward", "Frostline", "Foundry", "Canopy", "Star Array"]
ROADS = ["wet", "slate", "ice", "slag", "moss", "orbital"]
COLORS = {
    "wet":"1b3346", "slate":"363341", "ice":"91aaba", "slag":"422c2e",
    "moss":"253c34", "orbital":"282844", "snow":"e6f4f5", "pine":"325a52",
    "wood":"5a3332", "vermilion":"cd4a3c", "tile":"263446", "paper":"ffd49a",
    "rust":"924935", "leaf":"518365", "fern":"85ac6d", "pearl":"acb7ce",
}

def pagoda(box, f, x, z, w, d, h):
    tiers = 3 if h > 7 else 2
    rise = min(2.7, h / tiers)
    for i in range(tiers):
        a, b = w*(1-.20*i), d*(1-.20*i)
        y = i*rise
        box(f,"wood",(x,y+rise*.50,z),(a,rise,b))
        for side in [-1,1]:
            front=z+side*(b/2+.04)
            box(f,"paper",(x,y+rise*.52,front),(a*.86,rise*.61,.065))
            for j in range(7):
                box(f,"wood",(x+(j-3)*a*.135,y+rise*.52,front+side*.045),(.09,rise*.63,.09))
            box(f,"wood",(x,y+rise*.49,front+side*.05),(a*.86,.09,.09))
        box(f,"tile",(x,y+rise-.10,z),(a+1.46,.94,b+1.46),"Eaves")
        for side in [-1,1]:
            box(f,"vermilion",(x+side*a*.46,y+rise*.48,z-b*.5),(.17,rise,.17),"Cylinder")
        if i==tiers-1:
            box(f,"alloy",(x,y+rise+.56,z),(.13,.72,.13),"Cylinder")
    return tiers*rise

def themed_building(box, f, x, z, w, d, h):
    """Return the height of the occupied body used for movement and hitscan."""
    if f==1:
        return pagoda(box,f,x,z,w,d,h)
    if f==2:
        h=min(h,7)
        box(f,"pine",(x,h/2,z),(w,h,d))
        box(f,"wood",(x,h+.74,z),(w+1.05,1.58,d+.82),"Gable")
        box(f,"snow",(x,h+.91,z),(w+1.17,1.57,d+.93),"Gable")
        for i in range(1,int(h/.50)):
            box(f,"wood",(x,h*i/int(h/.50),z),(w+.025,.044,d+.025))
        for side in [-1,1]:
            for col in [-1,0,1]:
                box(f,"amberglass",(x+col*w*.29,1.6,z+side*(d/2+.04)),(.58,1.03,.09))
        box(f,"slate",(x+w*.25,h+1.5,z+d*.22),(.58,2.0,.63))
    elif f==3:
        h=min(h,7.5)
        box(f,"rust",(x,h/2,z),(w,h,d),"Facade")
        box(f,"steel",(x,h+.48,z),(w+0.38,1.05,d+.25),"Gable")
        for y in [1.0,h*.72]:
            box(f,"steel",(x,y,z),(w+.28,.27,d+.28))
        for dx in [-.24,.24]:
            box(f,"slag",(x+dx*w,h+1.4,z),(.93,4.0,.93),"Cylinder")
            box(f,"gold",(x+dx*w,h+3.35,z),(1.00,.18,1.00),"Cylinder")
            for i in range(3):
                box(f,"alloy",(x+dx*w,h+.66+i*1.1,z),(.97,.12,.97),"Cylinder")
        for j in range(4):
            box(f,"gold",(x-w*.32+j*w*.21,1.65,z-d/2-.04),(.22,1.35,.08))
    elif f==4:
        for i in range(3):
            a,b=w*(1-i*.17),d*(1-i*.17)
            y=i*h/3
            box(f,"glass",(x,y+h/6,z),(a,h/3,b),"Facade")
            box(f,"ceramic",(x,y+h/3-.13,z),(a+.59,.26,b+.59),"Facade")
            box(f,"fern",(x,y+h/3,z),(a+.54,.19,b+.54),"Facade")
            for j in [-1,0,1]:
                box(f,"alloy",(x+a*.23*j,y+h/6,z-b*.5),(.053,h/3,.075),"Cylinder")
            for side in [-1,1]:
                box(f,"leaf",(x+side*a*.37,y+h*.22,z+b/2),(.43,h*.29,.18))
        box(f,"leaf",(x,h+.75,z),(w*.75,2.2,d*.72),"Sphere")
    else:
        h=min(h,8)
        box(f,"pearl",(x,h*.5,z),(w,h,d),"Facade")
        box(f,"orbital",(x,h+.10,z),(w+.3,.37,d+.3),"Facade")
        box(f,"blue",(x,h+.38,z),(w*.88,.13,d*.88),"Cylinder")
        box(f,"alloy",(x,h+.44+w*.24,z),(w*.88,w*.48,d*.88),"Dome")
        for i in range(3):
            box(f,"roof",(x,h*(.23+.25*i),z),(w+.09,.083,d+.09),"Facade")
        for side in [-1,1]:
            box(f,"glass",(x,h*.6,z+side*(d/2+.035)),(w*.85,.69,.09))
            box(f,"blue",(x,h*.6,z+side*(d/2+.10)),(w*.61,.10,.05))
    return h

def street_details(box, f, x, z, lots):
    px,pz=x+4.45,z+3.95
    if f==0:
        for j in range(5):
            box(f,"steel",(x-2+j*.44,.032,z+5.72),(.23,.018,.51))
        box(f,"cyan",(x,.18,z+5.30),(6.5,.06,.08))
    elif f==1:
        box(f,"wood",(px,1.42,pz),(.14,2.8,.14))
        box(f,"wood",(px-.4,2.78,pz),(.95,.12,.12))
        box(f,"coral",(px-.77,2.23,pz),(.51,.71,.51),"Sphere")
        box(f,"tile",(px-.77,1.90,pz),(.28,.08,.28))
        if abs(x)==8 and z==-8:
            # The gate straddles the avenue, leaving its traffic lane open.
            gate_z=-4.1 if x<0 else 11.9
            for side in [-1,1]:
                box(f,"vermilion",(side*3.9,2.6,gate_z),(.40,5.2,.40),"Cylinder")
                lots.append([f,side*3.9,gate_z,.4,.4,5.2])
            box(f,"vermilion",(0,4.15,gate_z),(9.0,.28,.38))
            box(f,"vermilion",(0,5.10,gate_z),(9.8,.36,.58))
            box(f,"tile",(0,5.37,gate_z),(10.2,.20,.72))
            for side in [-1,1]:
                box(f,"tile",(side*4.92,5.48,gate_z),(.69,.22,.74))
    elif f==2:
        box(f,"wood",(px,.85,pz),(.32,1.7,.32))
        for i in range(3):
            w=2.0-i*.46
            box(f,"pine",(px,1.30+i*.65,pz),(w,1.44,w),"Cone")
            box(f,"snow",(px,1.57+i*.65,pz),(w*.72,1.0,w*.72),"Cone")
    elif f==3:
        for j in range(3):
            box(f,"rust",(px,.48,pz-j*.82),(.72,.96,.72),"Cylinder")
            box(f,"gold",(px,.59,pz-j*.82),(.73,.12,.73),"Cylinder")
    elif f==4:
        box(f,"wood",(px,1.15,pz),(.37,2.30,.37),"Cylinder")
        for dx,dy,dz in [(-.65,2.46,0),(.58,2.91,.16),(0,3.35,-.2)]:
            box(f,"leaf" if dx else "fern",(px+dx,dy,pz+dz),(2.05,1.66,1.88),"Sphere")
    else:
        box(f,"pearl",(px,.92,pz),(.22,1.84,.22))
        box(f,"blue",(px,1.88,pz),(.62,.39,.62),"Sphere")

def facade_details(box, f, x, z, w, d, h):
    """Doors, flashing, framed glazing and service fixtures at human scale."""
    trim="wood" if f in [1,2] else "alloy"
    cladding="wood" if f==1 else ("pine" if f==2 else "ceramic")
    front=z-d*.5-.08
    door_width=min(1.25,w*.38)
    box(f,trim,(x,1.05,front),(door_width+.16,2.10,.10),"Bevel")
    box(f,"visor",(x,1.01,front-.065),(door_width,1.93,.05))
    box(f,"alloy",(x+door_width*.31,1.02,front-.11),(.027,.32,.035),"Cylinder")
    box(f,trim,(x,.13,front-.12),(door_width+.24,.12,.30),"Bevel")
    box(f,"roof",(x,2.20,front-.15),(door_width+.50,.10,.46),"Bevel")
    for side in [-1,1]:
        box(f,trim,(x+side*(w*.5-.10),h*.48,z-d*.5-.045),(.12,h*.96,.11),"Bevel")
        # Drain pipes and cuffs follow the footprint, keeping pavement lanes clear.
        pipe_x=x+side*(w*.5-.18)
        box(f,"roof",(pipe_x,h*.46,z+d*.5+.06),(.075,h*.92,.075),"Cylinder")
        for level in range(1,max(2,int(h/1.7))):
            y=level*1.7
            box(f,"alloy",(pipe_x,y,z+d*.5+.06),(.11,.06,.11),"Cylinder")
    if f in [2,3,5]:
        for level in range(max(1,int(h/2.2))):
            y=1.45+level*2.05
            if y+.6>h: continue
            for side in [-1,1]:
                px=x+side*w*.32
                box(f,trim,(px,y,front),(.84,1.10,.14),"Bevel")
                box(f,"amberglass" if f==2 else "office",(px,y,front-.08),(.68,.93,.025))
                box(f,trim,(px,y,front-.11),(.035,.96,.035))
                box(f,trim,(px,y-.06,front-.11),(.70,.038,.035))
                box(f,cladding,(px,y-.59,front-.10),(.95,.10,.28),"Bevel")
    if f in [0,3,4,5]:
        box(f,"steel",(x+w*.25,.71,z+d*.5+.09),(.65,1.06,.18),"Bevel")
        for i in range(5):
            box(f,"alloy",(x+w*.25,.42+i*.13,z+d*.5+.19),(.49,.037,.025))
        box(f,"roof",(x-w*.15,h+.20,z+d*.18),(.92,.38,.72),"Bevel")
        for i in range(6):
            box(f,"steel",(x-w*.15,h+.40,z+d*.18+(i-2.5)*.09),(.74,.028,.035))
    if f>=2:
        levels=3 if f==4 else max(1,int(h/2.05))
        for level in range(levels):
            y=(level+.5)*h/levels
            shrink=1-level*.17 if f==4 else 1
            for side in [-1,1]:
                px=x+side*(w*shrink*.5+.075)
                for bay in [-1,0,1]:
                    pz=z+bay*d*shrink*.27
                    box(f,trim,(px,y,pz),(.93,1.16,.12),"Bevel",math.pi/2)
                    box(f,"amberglass" if f==2 else "office",(px+side*.075,y,pz),(.76,.98,.035),"Box",math.pi/2)
                    box(f,trim,(px+side*.10,y,pz),(.036,1.0,.035),"Box",math.pi/2)
                    box(f,trim,(px+side*.10,y-.15,pz),(.78,.035,.035),"Box",math.pi/2)
                    box(f,cladding,(px,y-.64,pz),(1.03,.10,.32),"Bevel",math.pi/2)
