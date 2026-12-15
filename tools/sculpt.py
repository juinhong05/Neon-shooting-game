"""Reusable lofted meshes and seamless surface maps, made entirely in Python."""
import math
import random
import struct
import zlib

# Bottom-to-top rings: height, width, depth and front/back offset.
PROFILES = {
    "Facade": (5.2,[(-.5,.94,.94,0),(-.487,1,1,0),(.445,1,1,0),(.48,.98,.98,0),(.5,.92,.92,0)]),
    "Bevel": (5.0,[(-.5,.86,.86,0),(-.466,.965,.965,0),(-.39,1,1,0),(.39,1,1,0),(.466,.965,.965,0),(.5,.86,.86,0)]),
    "Eaves": (12,[(-.5,.98,.98,0),(-.37,1,1,0),(-.28,.91,.91,0),(-.13,.73,.73,0),(.12,.51,.51,0),(.5,.30,.30,0)]),
    "Dome": (2,[(-.5,1,1,0)]+[(-.5+math.sin(i*math.pi/24),math.cos(i*math.pi/24),math.cos(i*math.pi/24),0) for i in range(1,12)]+[(.5,.016,.016,0)]),
    "Helmet": (2.45,[(-.5,.48,.66,-.05),(-.38,.76,.89,-.03),(-.16,.96,.96,-.015),(.08,1,1,0),(.29,.91,.93,.022),(.45,.63,.70,.025),(.5,.28,.37,.035)]),
    "Visor": (2.5,[(-.5,.71,.60,0),(-.36,.93,.91,0),(-.06,1,1,0),(.29,.99,.96,0),(.5,.74,.72,0)]),
    "Chest": (2.55,[(-.5,.61,.73,0),(-.34,.76,.86,0),(-.05,.94,1,-.01),(.22,1,.99,-.015),(.36,.93,.89,0),(.5,.58,.62,.02)]),
    "Guard": (2.35,[(-.5,.51,.56,-.035),(-.32,.75,.79,-.02),(-.02,.96,.97,0),(.27,1,1,0),(.43,.87,.86,.02),(.5,.62,.68,.025)]),
}

def unit(v):
    length=math.sqrt(sum(x*x for x in v))
    return tuple(x/length for x in v)

def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))

def cross(a,b):
    return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])

def vec(v):
    return " ".join(f"{x:.6f}" for x in v)

def loft(out,name,power,rings):
    sides=48
    vertices=[]
    for y,w,d,offset in rings:
        for i in range(sides):
            a=math.tau*i/sides
            x=math.copysign(abs(math.cos(a))**(2/power),math.cos(a))
            z=math.copysign(abs(math.sin(a))**(2/power),math.sin(a))
            lift=.25*(abs(x*z)**6)*(1-(y+.5)) if name=="Eaves" else 0
            vertices.append((x*w*.5,y+lift,z*d*.5+offset))
    lines=["v "+vec(v) for v in vertices]
    for row in range(len(rings)):
        for i in range(sides):
            around=sub(vertices[row*sides+(i+1)%sides],vertices[row*sides+(i-1)%sides])
            up=sub(vertices[min(row+1,len(rings)-1)*sides+i],vertices[max(0,row-1)*sides+i])
            lines.append("vn "+vec(unit(cross(up,around))))
    for row in range(len(rings)-1):
        for i in range(sides):
            a=row*sides+i+1
            b=row*sides+(i+1)%sides+1
            lines.append("f "+" ".join(f"{v}//{v}" for v in [a,a+sides,b+sides,b]))
    for row,direction in [(0,-1),(len(rings)-1,1)]:
        lines.append(f"vn 0 {direction} 0")
        indices=range(sides) if direction==-1 else reversed(range(sides))
        normal=len(vertices)+(1 if direction==-1 else 2)
        lines.append("f "+" ".join(f"{row*sides+i+1}//{normal}" for i in indices))
    (out/(name+".obj")).write_text("\n".join(lines)+"\n")

def gable(out):
    v=[(-.5,-.5,-.5),(.5,-.5,-.5),(0,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(0,.5,.5)]
    faces=[(2,1,0),(3,4,5),(0,1,4,3),(0,3,5,2),(2,5,4,1)]
    lines=["v "+vec(p) for p in v]
    for idx,face in enumerate(faces,1):
        normal=unit(cross(sub(v[face[1]],v[face[0]]),sub(v[face[2]],v[face[0]])))
        lines.append("vn "+vec(normal))
        lines.append("f "+" ".join(f"{i+1}//{idx}" for i in face))
    (out/"Gable.obj").write_text("\n".join(lines)+"\n")

def png(path,size,pixels):
    def chunk(tag,payload):
        return struct.pack(">I",len(payload))+tag+payload+struct.pack(">I",zlib.crc32(tag+payload))
    raw=b"".join(b"\0"+pixels[y*size*3:(y+1)*size*3] for y in range(size))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",size,size,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))

def surfaces(out):
    size=256
    for kind in ["stone","metal","timber"]:
        rng=random.Random(231)
        heights=[]
        for y in range(size):
            streak=rng.uniform(-.14,.14)
            for x in range(size):
                u,v=math.tau*x/size,math.tau*y/size
                grain=rng.uniform(-.16,.16)
                if kind=="stone":
                    h=grain+.11*math.sin(4*u+math.cos(3*v))+.08*math.sin(14*v+7*u)
                    if rng.random()<.032: h-=.46
                elif kind=="metal":
                    h=grain*.35+streak+.06*math.sin(41*v+math.sin(u))
                else:
                    h=grain*.46+.24*math.sin(23*v+1.7*math.sin(2*u)+math.sin(5*v+u))
                heights.append(h)
        color,normal=bytearray(),bytearray()
        for y in range(size):
            for x in range(size):
                h=heights[y*size+x]
                shade=int(max(0,min(255,222+65*h)))
                color.extend((shade,shade,shade))
                dx=heights[y*size+(x+1)%size]-heights[y*size+(x-1)%size]
                dy=heights[((y+1)%size)*size+x]-heights[((y-1)%size)*size+x]
                normal.extend(round((n*.5+.5)*255) for n in unit((-dx,-dy,1)))
        png(out/(kind+"_grain.png"),size,color)
        png(out/(kind+"_normal.png"),size,normal)

def bake(out):
    for name,(power,rings) in PROFILES.items():
        loft(out,name,power,rings)
    gable(out)
    surfaces(out)
    splash(out)

def splash(out):
    """Antialiased cube emblem for the loading screen, drawn from line segments."""
    size=512
    points=[(256,135),(361,195),(361,317),(256,378),(151,317),(151,195)]
    segments=list(zip(points,points[1:]+points[:1]))
    segments += [((256,256),points[i]) for i in [1,3,5]]
    pixels=bytearray()
    for y in range(size):
        for x in range(size):
            distance=1000
            for a,b in segments:
                dx,dy=b[0]-a[0],b[1]-a[1]
                t=max(0,min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy)))
                distance=min(distance,math.hypot(x-a[0]-t*dx,y-a[1]-t*dy))
            glow=math.exp(-distance/8)*.14
            strength=max(glow,min(1,max(0,3-distance)))
            pixels.extend(round(base+(color-base)*strength) for base,color in zip((14,24,34),(112,248,213)))
    png(out/"splash.png",size,pixels)
