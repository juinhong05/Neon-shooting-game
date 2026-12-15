"""Bake the entire arena, models and fallback audio using Python's standard library."""
from collections import defaultdict
from pathlib import Path
import array
import json
import math
import random
import wave
import districts
import sculpt
import sentinel

OUT = Path(__file__).resolve().parents[1] / "generated"
OUT.mkdir(exist_ok=True)
RANDOM = random.Random(619)
H, CORE = 37, 32
DISTRICTS = [name.upper() for name in districts.NAMES]
FRAMES = [
    ((1,0,0),(0,1,0),(0,0,1)), ((0,0,1),(-1,0,0),(0,-1,0)),
    ((1,0,0),(0,0,1),(0,-1,0)), ((0,0,-1),(1,0,0),(0,-1,0)),
    ((-1,0,0),(0,0,-1),(0,-1,0)), ((1,0,0),(0,-1,0),(0,0,-1)),
]
PALETTE = {
    "road":"141b2c", "walk":"31384e", "curb":"47536a", "asphalt":"343c50",
    "tower":"25314a", "tower2":"3b405a", "steel":"1d2942", "roof":"51627b",
    "glass":"192e46", "window":"97c1cd", "dim":"48657a", "warm":"ffd1a0",
    "white":"d6dddc", "stripe":"cca678", "dark":"151f31", "cyan":"41f4df",
    "coral":"ff795f", "iris":"ad9bff", "gold":"ffbf68", "lime":"b6ef99",
    "blue":"78bbff", "red":"ff433e", "office":"a9c6bf", "amberglass":"d9b78e",
    "alloy":"737e87","ceramic":"c1b7a3","fabric":"30383d","visor":"202e39", **districts.COLORS,
}
ACCENTS = ["cyan","coral","iris","gold","lime","blue"]
for f,lighting in enumerate(districts.LIGHTING):
    PALETTE[f"lamp_{f}"]=lighting.lamp
LIT = {"window","warm","cyan","coral","iris","gold","lime","blue","red","paper"}
boxes = defaultdict(list)
lots, signs, billboards = [], [], []

def fmt(xs):
    return ", ".join(f"{x:.5f}".rstrip("0").rstrip(".") if x else "0" for x in xs)

def mul(face, local):
    return tuple(sum(local[j]*face[j][i] for j in range(3)) for i in range(3))

def transform(axes, position):
    return [axis[i] for i in range(3) for axis in axes] + list(position)

def box(face_id, color, p, size, shape="Box", angle=0):
    frame = FRAMES[face_id]
    center = mul(frame, (p[0], p[1]-H, p[2]))
    if angle:
        c,s=math.cos(angle),math.sin(angle)
        frame=(mul(frame,(c,0,s)),frame[1],mul(frame,(-s,0,c)))
    # MultiMesh stores three rows of a 3x4 matrix per instance.
    data = []
    for i in range(3):
        data.extend(frame[j][i]*size[j] for j in range(3))
        data.append(center[i])
    boxes[color,shape].append(data)

def building(f, x, z, w, d, h, accent):
    if f!=0:
        height=districts.themed_building(box,f,x,z,w,d,h)
        lots.append([f,x,z,w,d,height])
        districts.facade_details(box,f,x,z,w,d,height)
        return
    lots.append([f,x,z,w,d,h])
    floors=max(2,round(h/1.72))
    box(f,"glass",(x,h/2+.13,z),(w,h,d),"Facade")
    # Continuous curtain wall, with shaped slab edges and bays around the corners.
    ring=[]
    for j in range(24):
        theta=math.tau*(j+.5)/24
        a,b=math.cos(theta),math.sin(theta)
        ring.append((math.copysign(abs(a)**(2/5.2),a)*w*.5,math.copysign(abs(b)**(2/5.2),b)*d*.5))
    for n in range(floors+1):
        y=.17+n*h/floors
        box(f,"roof",(x,y,z),(w+.24,.17,d+.24),"Facade")
    for j,(ax,az) in enumerate(ring):
        bx,bz=ring[(j+1)%len(ring)]
        length=math.hypot(bx-ax,bz-az)
        angle=math.atan2(bz-az,bx-ax)
        nx,nz=(bz-az)/length,(ax-bx)/length
        px=x+(ax+bx)*.5+nx*.045
        pz=z+(az+bz)*.5+nz*.045
        box(f,"roof",(x+ax*1.012,h/2+.17,z+az*1.012),(.065,h,.065),"Cylinder")
        for n in range(floors):
            if length<.40 or RANDOM.random()<.38: continue
            y=.21+(n+.50)*h/floors
            light=RANDOM.choice(["office","office","amberglass","dim"])
            box(f,light,(px,y,pz),(length*.81,h/floors*.65,.045),"Box",angle)
            box(f,"steel",(px+nx*.032,y+.10,pz+nz*.032),(length*.83,.047,.05),"Box",angle)
    box(f,"steel",(x,h+.57,z),(w*.73,.82,d*.73),"Facade")
    box(f,"roof",(x,h+1.02,z),(w*.75,.15,d*.75),"Facade")
    for offset in [-.22,.22]:
        box(f,"steel",(x+w*offset,h+1.17,z),(.69,.31,.69),"Cylinder")
        box(f,"dim",(x+w*offset,h+1.35,z),(.58,.05,.58),"Cylinder")
    # A recessed lobby and an overhanging entrance canopy.
    front=z-d*.5
    box(f,"steel",(x,1.24,front-.07),(w*.58,2.32,.15),"Bevel")
    for side in [-1,1]:
        box(f,"glass",(x+side*w*.13,1.23,front-.16),(w*.24,2.17,.05))
        box(f,"warm",(x+side*w*.29,1.30,front-.17),(.05,1.94,.05))
    box(f,"roof",(x,2.54,front-.48),(w*.78,.18,1.08),"Bevel")
    districts.facade_details(box,f,x,z,w,d,h)

def city(f):
    accent = ACCENTS[f]
    # Asphalt sheets, crosswalks and directional lane markings.
    box(f,districts.ROADS[f],(0,-.057,0),(64,.12,64))
    for lane in [-16,0,16]:
        for k in range(-30,32,4):
            if min(abs(k-v) for v in [-16,0,16])<3.3:
                continue
            box(f,"stripe",(lane,.013,k),(.105,.018,1.75))
            box(f,"stripe",(k,.013,lane),(1.75,.018,.105))
        for target in [-16,0,16]:
            for step in [-2,-1,0,1,2]:
                box(f,"white",(lane+step*.82,.025,target+3.4),(.44,.018,1.05))
    for x in [-24,-8,8,24]:
        for z in [-24,-8,8,24]:
            box(f,"curb",(x,.07,z),(10.9,.14,10.9))
            box(f,"snow" if f==2 else "walk",(x,.147,z),(10.65,.021,10.65))
            # Paving joints and tactile edges are geometry made by the generator.
            for offset in [-4,-2,0,2,4]:
                box(f,"curb",(x+offset,.160,z),(.025,.008,10.5))
                box(f,"curb",(x,.160,z+offset),(10.5,.008,.025))
            for offset in range(9):
                box(f,"stripe",(x-1.2+offset*.30,.166,z+5.05),(.14,.015,.39))
            # Vary tower footprints and leave generous pedestrian passages.
            if RANDOM.random()<.45:
                building(f,x-.2,z,6.2,7.1,RANDOM.uniform(4.8,15.5),accent)
            else:
                building(f,x-2.55,z-.5,3.6,6.5,RANDOM.uniform(4,9.5),accent)
                building(f,x+2.35,z+1.1,3.4,4.2,RANDOM.uniform(2.2,6),accent)
            box(f,"alloy",(x+4.7,1.86,z-4.7),(.13,3.72,.13),"Cylinder")
            box(f,"steel",(x+4.7,.27,z-4.7),(.29,.45,.29),"Cylinder")
            box(f,"alloy",(x+4.7,3.74,z-5.07),(.13,.12,.86),"Bevel")
            box(f,"steel",(x+4.7,3.67,z-5.60),(.40,.14,.65),"Bevel")
            box(f,f"lamp_{f}",(x+4.7,3.59,z-5.60),(.34,.037,.58),"Bevel")
            if x*z<0 and abs(x)==8 and abs(z)==8:
                # Illuminated roof-mounted district signage faces its main avenue.
                h=lots[-1][-1]+1.0
                sx=lots[-1][1]
                sz=lots[-1][2]
                side=-1 if z>0 else 1
                box(f,"dark",(sx,h+1.05,sz),(6.45,2.3,.32))
                box(f,accent,(sx,h+2.22,sz),(6.45,.12,.36))
                billboards.append((f,sx,h+1.03,sz+side*.19,side))
            districts.street_details(box,f,x,z,lots)
            # Street seating sits inside the sidewalk and participates in collision.
            bench_x,bench_z=x-4.45,z+3.4
            for offset in [-.22,0,.22]:
                box(f,"wood",(bench_x,.58,bench_z+offset),(1.45,.09,.17),"Bevel")
            for offset in [-.54,.54]:
                box(f,"steel",(bench_x+offset,.35,bench_z),(.095,.48,.60),"Bevel")
            box(f,"wood",(bench_x,.96,bench_z+.29),(1.45,.60,.09),"Bevel")
            lots.append([f,bench_x,bench_z,1.45,.70,1.27])
    for k in [-30,-16,0,16,30]:
        for s in [-1,1]:
            box(f,accent,(k,.035,s*31.55),(2.5,.04,.13))
            box(f,accent,(s*31.55,.035,k),(.13,.04,2.5))
    for x,z in [(-9,-16),(8,16)]:
        signs.append((f,x,z))

def round_point(vec):
    base = [max(-CORE,min(CORE,n)) for n in vec]
    diff = [v-b for v,b in zip(vec,base)]
    length = math.sqrt(sum(n*n for n in diff))
    return tuple(b+5*n/length for n,b in zip(diff,base))

def shell():
    coords = [-37+i*.5 for i in range(11)] + [32+i*.5 for i in range(11)]
    lines, offset = [], 1
    for frame in FRAMES:
        for z in coords:
            for x in coords:
                lines.append("v "+fmt(round_point(mul(frame,(x,-H,z)))).replace(",",""))
        stride = len(coords)
        for iz in range(stride-1):
            for ix in range(stride-1):
                a = offset + iz*stride+ix
                lines.extend([f"f {a} {a+stride} {a+1}",f"f {a+1} {a+stride} {a+stride+1}"])
        offset += stride*stride
    (OUT/"shell.obj").write_text("\n".join(lines)+"\n")

def art_headers():
    lines=[f'[ext_resource type="ArrayMesh" path="res://generated/{name}.obj" id="{name}"]' for name in [*sculpt.PROFILES,"Gable"]]
    for kind in ["metal","stone","timber"]:
        for layer in ["grain","normal"]:
            name=f"{kind}_{layer}"
            lines.append(f'[ext_resource type="Texture2D" path="res://generated/{name}.png" id="{name}"]')
    return lines

def material(color, moving=False):
    hx=PALETTE[color]
    rgb=tuple(int(hx[i:i+2],16)/255 for i in (0,2,4))
    kind="stone"
    roughness,metallic=.78,0
    if color in ["steel","roof","alloy","rust","pearl","dim","ceramic","silver","tile"]:
        kind="metal"
        roughness,metallic=(.32,.63) if color!="ceramic" else (.24,.22)
    elif color in ["glass","visor","office","amberglass"]:
        kind=None
        roughness,metallic=.13,.48
    elif color in ["wood","pine"]:
        kind="timber"
    lines=[f'[sub_resource type="StandardMaterial3D" id="m_{color}"]',f'albedo_color = Color({fmt(rgb)}, 1)',f'roughness = {roughness}',f'metallic = {metallic}']
    luminous=color in LIT or color.startswith("lamp_")
    if kind and not luminous:
        lines+=['uv1_triplanar = true',f'uv1_world_triplanar = {str(not moving).lower()}','uv1_scale = Vector3(0.85,0.85,0.85)',
                f'albedo_texture = ExtResource("{kind}_grain")','normal_enabled = true',f'normal_scale = {0.13 if kind=="metal" else 0.32}',f'normal_texture = ExtResource("{kind}_normal")']
    if luminous or color in ["office","amberglass"]:
        energy=.42 if color in ["office","amberglass"] else 1.35
        lines+=['emission_enabled = true',f'emission = Color({fmt(rgb)}, 1)',f'emission_energy_multiplier = {energy}']
    return "\n".join(lines)

def model(name, pieces):
    pieces=list(pieces)
    for i in range(4):
        pieces.append((f"Finger{i}","fabric",(-.067,-.127,.10+i*.031),(.083,.072,.036)))
    for i in range(5):
        pieces.append((f"Vent{i}","steel",(-.104,.066,-.26+i*.036),(.029,.051,.017)))
    pieces.extend([("EjectionPort","dark",(-.102,.058,-.002),(.019,.049,.091)),
                   ("Release","alloy",(-.114,.015,.030),(.02,.025,.042)),
                   ("Palm","fabric",(.049,-.123,.15),(.151,.126,.185)),
                   ("ForearmSleeve","fabric",(.037,-.170,.294),(.195,.173,.248))])
    write_model(name,pieces)

def write_model(name, pieces, custom_meshes=None):
    custom_meshes=custom_meshes or {}
    colors=sorted({p[1] for p in pieces})
    lines=['[gd_scene format=3]',*art_headers()]
    for mesh in sorted(set(custom_meshes.values())):
        lines.append(f'[ext_resource type="ArrayMesh" path="res://generated/{mesh}.obj" id="{mesh}"]')
    lines.extend(material(c,moving=True) for c in colors)
    lines.append(f'[node name="{name}" type="Node3D"]')
    for title,c,p,s in pieces:
        shape="Guard" if title in ["Grip","Glove","SupportHand","Cuff","Palm","ForearmSleeve"] or title.startswith("Finger") else "Bevel"
        shape=custom_meshes.get(title,shape)
        lines.append(f'[node name="{title}" type="MeshInstance3D" parent="."]\nposition = Vector3({fmt(p)})\nscale = Vector3({fmt(s)})\nmesh = ExtResource("{shape}")\nmaterial_override = SubResource("m_{c}")')
    (OUT/(name+".tscn")).write_text("\n\n".join(lines)+"\n")

def sword_model():
    # A sharpened diamond section narrows towards the curved point.
    vertices=[]
    faces=[]
    for y,center,width,ridge in [(.04,0,.029,.010),(.13,0,.039,.014),(.61,.017,.032,.010),(.77,.036,.021,.007)]:
        vertices.extend([(center-width,y,0),(center,y,-ridge),(center+width,y,0),(center,y,ridge)])
    for ring in range(3):
        for side in range(4):
            a=1+4*ring+side
            b=1+4*ring+(side+1)%4
            faces.append((a,a+4,b+4,b))
    vertices.append((.074,.91,0))
    faces.extend((13+i,17,13+(i+1)%4) for i in range(4))
    faces.append((1,2,3,4))
    obj=["v "+" ".join(map(str,v)) for v in vertices]+["f "+" ".join(map(str,f)) for f in faces]
    (OUT/"sabre_blade.obj").write_text("\n".join(obj)+"\n")
    parts=[
        ("Blade","alloy",(0,0,0),(1,1,1)),("Collar","gold",(0,.054,0),(.083,.068,.050)),
        ("Guard","steel",(0,.015,0),(.235,.039,.080)),("Inset","cyan",(0,.016,-.041),(.141,.014,.009)),
        ("Grip","fabric",(0,-.106,0),(.054,.216,.059)),("Pommel","alloy",(0,-.224,0),(.067,.038,.071)),
        ("Palm","fabric",(.032,-.122,.009),(.083,.141,.083)),
        ("Cuff","steel",(.064,-.199,.052),(.102,.094,.115))]
    parts.extend((f"Finger{i}","dark",(-.017,-.064-i*.032,-.025),(.070,.030,.046)) for i in range(4))
    write_model("sabre",parts,{"Blade":"sabre_blade"})

def color_value(hex_color):
    rgb=[int(hex_color[i:i+2],16)/255 for i in (0,2,4)]
    return f'Color({fmt(rgb)}, 1)'

def district_lights(f,frame):
    setting=districts.LIGHTING[f]
    group=f"DistrictLight{f}"
    lines=[f'[node name="{group}" type="Node3D" parent="."]\nmetadata/fog_color = {color_value(setting.fog)}\nmetadata/fog_density = {setting.density}\nmetadata/helmet_energy = {setting.helmet_energy}\nmetadata/lamp_color = {color_value(setting.lamp)}']
    # Godot spotlights emit along local -Z, towards this district's pavement.
    axes=(frame[0],tuple(-v for v in frame[2]),frame[1])
    for x in [-24,-8,8,24]:
        for z in [-24,-8,8,24]:
            pos=mul(frame,(x+4.7,-H+3.48,z-5.60))
            xf=fmt(transform(axes,pos))
            shadow=str(abs(x)==8 and abs(z)==8 and f in (0,1)).lower()
            lines.append(f'[node name="Lamp{x}_{z}" type="SpotLight3D" parent="{group}"]\ntransform = Transform3D({xf})\nlight_color = {color_value(setting.lamp)}\nlight_energy = {setting.lamp_energy}\nspot_range = 11.0\nspot_angle = 65.0\nspot_angle_attenuation = 0.55\nspot_attenuation = 1.15\nshadow_enabled = {shadow}')
    if setting.overhead_energy>0:
        for x in [-15,15]:
            for z in [-15,15]:
                pos=mul(frame,(x,-H+21,z))
                xf=fmt(transform(axes,pos))
                lines.append(f'[node name="Fill{x}_{z}" type="SpotLight3D" parent="{group}"]\ntransform = Transform3D({xf})\nlight_color = {color_value(setting.overhead)}\nlight_energy = {setting.overhead_energy}\nspot_range = 38.0\nspot_angle = 53.0\nspot_angle_attenuation = 0.65\nspot_attenuation = 0.40\nshadow_enabled = true')
    return lines

def bake():
    sword_model()
    sculpt.bake(OUT)
    sentinel.proxy(OUT)
    for f in range(6):
        city(f)
    shell()
    lines=['[gd_scene format=3]',*art_headers(),
        '[ext_resource type="Script" path="res://game/arena.gd" id="logic"]',
        '[ext_resource type="ArrayMesh" path="res://generated/shell.obj" id="shell"]',
        '[ext_resource type="Shader" path="res://game/edge.gdshader" id="edge"]',
        '[ext_resource type="Shader" path="res://game/rain_road.gdshader" id="rain_shader"]',
        '[ext_resource type="Shader" path="res://game/office_glass.gdshader" id="window_shader"]',
        '[sub_resource type="ShaderMaterial" id="shellmat"]\nshader = ExtResource("edge")',
        '[sub_resource type="ProceduralSkyMaterial" id="sky_mat"]\nsky_top_color = Color(0.06,0.10,0.17,1)\nsky_horizon_color = Color(0.20,0.25,0.33,1)\nground_horizon_color = Color(0.12,0.16,0.22,1)',
        '[sub_resource type="Sky" id="sky"]\nsky_material = SubResource("sky_mat")',
        '[sub_resource type="Environment" id="night"]\nbackground_mode = 2\nsky = SubResource("sky")\nambient_light_source = 2\nambient_light_color = Color(0.40,0.51,0.66,1)\nambient_light_sky_contribution = 0.0\nambient_light_energy = 0.19\nreflected_light_source = 2\ntonemap_mode = 2\nssao_enabled = true\nssao_radius = 1.2\nssao_intensity = 1.35\nssr_enabled = true\nssr_max_steps = 32\nglow_enabled = true\nglow_intensity = 0.45\nglow_strength = 0.65\nfog_enabled = true\nfog_sky_affect = 0.0\nfog_light_color = Color(0.08,0.14,0.20,1)\nfog_density = 0.010']
    for c in sorted({color for color,shape in boxes}):
        if c=="wet":
            lines.append('[sub_resource type="ShaderMaterial" id="m_wet"]\nshader = ExtResource("rain_shader")\nshader_parameter/pavement_grain = ExtResource("stone_grain")')
        elif c in ["office","amberglass"]:
            tint="0.83,0.91,0.98" if c=="office" else "1.0,0.78,0.52"
            lines.append(f'[sub_resource type="ShaderMaterial" id="m_{c}"]\nshader = ExtResource("window_shader")\nshader_parameter/room_tint = Color({tint},1)')
        else:
            lines.append(material(c))
    for (c,shape),data in boxes.items():
        key=f"{c}_{shape}"
        primitive = "Cylinder" if shape=="Cone" else shape
        settings = {"Cylinder":"height = 1.0\nradial_segments = 12\nrings = 1", "Cone":"height = 1.0\ntop_radius = 0.0\nradial_segments = 8\nrings = 1", "Sphere":"radial_segments = 12\nrings = 6"}.get(shape,"")
        custom=shape in sculpt.PROFILES or shape=="Gable"
        if not custom:
            lines.append(f'[sub_resource type="{primitive}Mesh" id="b_{key}"]\nmaterial = SubResource("m_{c}")\n{settings}')
        mesh=f'ExtResource("{shape}")' if custom else f'SubResource("b_{key}")'
        lines.append(f'[sub_resource type="MultiMesh" id="mm_{key}"]\ntransform_format = 1\nmesh = {mesh}\ninstance_count = {len(data)}\nbuffer = PackedFloat32Array('+ ", ".join(fmt(v) for v in data)+')')
    weather=[(0,"Rain","window",(.028,.46,.028),1550,13,15,.90,.08),
             (1,"Petals","coral",(.067,.028,.044),190,9,1.7,5.6,.24),
             (2,"Snow","snow",(.083,.071,.08),1250,12,2.65,4.75,.17)]
    for _,name,color,size,*_ in weather:
        shade={"Rain":"0.59,0.76,0.89,0.39","Petals":"0.85,0.48,0.54,0.85","Snow":"0.92,0.96,1,0.86"}[name]
        lines.append(f'[sub_resource type="StandardMaterial3D" id="{name}Mat"]\ntransparency = 1\nalbedo_color = Color({shade})\nroughness = 0.28')
        lines.append(f'[sub_resource type="SphereMesh" id="{name}Mesh"]\nradius = {size[0]*.50}\nheight = {size[1]*.77}\nradial_segments = 8\nrings = 3\nmaterial = SubResource("{name}Mat")')
    lines+=['[node name="Sixfold" type="Node3D"]\nscript = ExtResource("logic")',
        '[node name="Night" type="WorldEnvironment" parent="."]\nenvironment = SubResource("night")',
        '[node name="ContinuousShell" type="MeshInstance3D" parent="."]\ncast_shadow = 0\nmesh = ExtResource("shell")\nmaterial_override = SubResource("shellmat")']
    for c,shape in boxes:
        key=f"{c}_{shape}"
        shadow=0 if c in districts.ROADS or c in ["curb","walk","stripe"] else 1
        lines.append(f'[node name="{key}" type="MultiMeshInstance3D" parent="."]\ncast_shadow = {shadow}\nmaterial_override = SubResource("m_{c}")\nmultimesh = SubResource("mm_{key}")')
    for f,frame in enumerate(FRAMES):
        lines.extend(district_lights(f,frame))
    for f,name,color,size,count,y,speed,life,drift in weather:
        frame=FRAMES[f]
        flat=transform(frame,mul(frame,(0,y-H,0)))
        lines.append(f'[node name="{name}" type="CPUParticles3D" parent="."]\ntransform = Transform3D({fmt(flat)})\nlocal_coords = true\namount = {count}\nlifetime = {life}\npreprocess = {life}\nmesh = SubResource("{name}Mesh")\nemission_shape = 3\nemission_box_extents = Vector3(30,0.1,30)\ndirection = Vector3({drift},-1,0)\nspread = 3\ngravity = Vector3(0,0,0)\ninitial_velocity_min = {speed}\ninitial_velocity_max = {speed*1.08:.3f}')
    for i,(f,x,z) in enumerate(signs):
        frame=FRAMES[f]
        flat = transform((frame[0],tuple(-v for v in frame[2]),frame[1]),mul(frame,(x,-H+.044,z)))
        lines.append(f'[node name="Paint{i}" type="Label3D" parent="."]\ntransform = Transform3D({fmt(flat)})\ntext = "{f+1:02d} / {DISTRICTS[f]}"\npixel_size = 0.022\nfont_size = 58\noutline_size = 0\nmodulate = Color(0.68, 0.76, 0.78, 1)')
    for i,(f,x,h,z,side) in enumerate(billboards):
        frame=FRAMES[f]
        flat=transform((tuple(v*side for v in frame[0]),frame[1],tuple(v*side for v in frame[2])),mul(frame,(x,h-H,z)))
        lines.append(f'[node name="Beacon{i}" type="Label3D" parent="."]\ntransform = Transform3D({fmt(flat)})\ntext = "{DISTRICTS[f]}"\npixel_size = 0.022\nfont_size = 66\noutline_size = 0\ndouble_sided = false\nmodulate = Color(0.86, 1.0, 0.96, 1)')
    (OUT/"arena.tscn").write_text("\n\n".join(lines)+"\n")
    (OUT/"lots.json").write_text(json.dumps(lots,separators=(",",":")))
    (OUT/"sentinel.tscn").write_text(sentinel.make(material,art_headers(),fmt))
    furniture=[
        ("Magazine","dim",(0,-.13,-.075),(.123,.215,.13)),
        ("SupportHand","dark",(-.078,-.153,-.074),(.114,.12,.153)),
        ("Bolt","roof",(-.076,.092,-.045),(.105,.041,.13)),
        ("Grip","steel",(0,-.145,.10),(.12,.2,.14)),
        ("Glove","dark",(0,-.14,.16),(.18,.15,.21)),("Cuff","coral",(.016,-.16,.31),(.2,.16,.11))]
    model("carbine", [
        ("Frame","steel",(0,0,0),(.19,.15,.53)),("Shroud","white",(0,.039,-.16),(.215,.16,.34)),
        ("Nose","dark",(0,.035,-.38),(.14,.11,.20)),("Emitter","cyan",(0,.035,-.48),(.09,.065,.025)),
        ("Rail","dark",(0,.138,-.12),(.09,.045,.34)),("Sight","cyan",(0,.17,-.21),(.034,.035,.045)),
        ("SideLamp","cyan",(-.110,.04,-.14),(.012,.032,.20))]+furniture)
    model("helix",[
        ("Housing","steel",(0,.015,-.04),(.23,.17,.38)),("Sleeve","iris",(0,.045,-.16),(.24,.11,.18)),
        ("LeftBarrel","roof",(-.054,.04,-.31),(.080,.080,.23)),
        ("RightBarrel","roof",(.054,.04,-.31),(.080,.080,.23)),
        ("Emitter","iris",(0,.04,-.43),(.16,.050,.026)),
        ("RearSight","dark",(0,.15,.04),(.098,.09,.083))]+furniture)
    model("lance",[
        ("Stock","steel",(0,.025,0),(.20,.18,.47)),("Track","dark",(0,.055,-.34),(.14,.095,.52)),
        ("LeftRail","white",(-.086,.07,-.31),(.049,.09,.51)),
        ("RightRail","white",(.086,.07,-.31),(.049,.09,.51)),
        ("Emitter","gold",(0,.06,-.61),(.15,.058,.032)),
        ("Scope","steel",(0,.16,-.02),(.12,.11,.22)),("Lens","gold",(0,.16,.096),(.08,.06,.02))]+furniture)
    model("kestrel",[
        ("Slide","alloy",(0,.045,-.05),(.118,.113,.35)),("Rear","dark",(0,.12,.065),(.092,.045,.06)),
        ("Sight","coral",(0,.113,-.192),(.027,.032,.042)),("Emitter","coral",(0,.056,-.236),(.06,.052,.024))]+furniture)
    model("breach",[
        ("Breech","rust",(0,.04,-.015),(.218,.19,.32)),("TopBarrel","alloy",(0,.10,-.32),(.134,.105,.44)),
        ("Tube","steel",(0,-.004,-.32),(.108,.091,.40)),("Pump","wood",(0,.012,-.278),(.169,.145,.21)),
        ("Emitter","gold",(0,.1,-.55),(.096,.072,.018))]+furniture)
    model("bastion",[
        ("Housing","pine",(0,.045,-.065),(.242,.213,.46)),("FeedBox","steel",(-.104,-.096,.006),(.24,.19,.22)),
        ("Barrel","alloy",(0,.054,-.44),(.093,.091,.45)),("Sleeve","dark",(0,.057,-.30),(.147,.132,.29)),
        ("Sight","lime",(0,.174,-.11),(.048,.037,.045)),("Emitter","lime",(0,.052,-.67),(.082,.072,.025))]+furniture)
    write_model("medkit",[
        ("Case","ceramic",(0,.22,0),(.82,.40,.59)),("Seal","steel",(0,.36,0),(.84,.065,.61)),
        ("CrossX","lime",(0,.434,0),(.41,.035,.115)),("CrossZ","lime",(0,.435,0),(.115,.035,.39)),
        ("Stripe","lime",(0,.22,-.30),(.52,.087,.04))])
    write_model("ammo_cache",[
        ("Case","steel",(0,.24,0),(.94,.46,.60)),("Lid","alloy",(0,.48,0),(.98,.084,.63)),
        ("Band","gold",(0,.27,-.30),(.80,.063,.04))]+[
        (f"Round{i}","gold",((i-1)*.18,.55,0),(.09,.09,.28)) for i in range(3)])

def movement_audio():
    rate=22050
    def write(name, samples):
        with wave.open(str(OUT/(name+".wav")),"wb") as out:
            out.setparams((1,2,rate,0,"NONE","not compressed"))
            out.writeframes(array.array("h",(int(32760*max(-1,min(1,v))) for v in samples)).tobytes())
    rng=random.Random(79)
    swish=[]
    filtered=0.0
    for i in range(int(rate*.31)):
        t=i/(rate*.31)
        filtered+=(rng.uniform(-1,1)-filtered)*(.14+.58*t)
        swish.append(filtered*(math.sin(math.pi*t)**2)*.86)
    write("swish",swish)
    for face in range(6):
        rng=random.Random(810+face)
        samples=[]
        smooth=0
        for i in range(int(.23*rate)):
            t=i/rate
            n=rng.uniform(-1,1)
            smooth=.75*smooth+.25*n
            attack=min(1,t/.004)
            heel=.53*math.exp(-30*t)*math.sin(math.tau*(86-80*t)*t)
            grit=(n-smooth)*math.exp(-23*t)*[.33,.10,.63,.24,.28,.13][face]
            toe=math.exp(-32*abs(t-.055))*smooth*.48
            ring=math.sin(math.tau*[380,210,115,1100,162,650][face]*t)*math.exp(-35*t)*[.09,.32,.06,.26,.03,.17][face]
            samples.append(attack*(heel+grit+toe+ring))
        write("step_"+str(face),samples)
        samples=[]
        smooth=0
        for i in range(rate*4):
            t=i/rate
            smooth=.94*smooth+.06*rng.uniform(-1,1)
            wind=smooth*(.70+.3*math.sin(t*math.pi))
            phase=math.tau*t
            tone=[wind*1.9,wind*.3+.17*math.sin(phase*585)*math.exp(-1.7*t),
                  wind*1.4,wind*.46+.22*math.sin(phase*53)*(1+.20*math.sin(phase*2)),
                  wind*.4+.12*math.sin(phase*1140)*(max(0,math.sin(phase*1.5))**8),
                  .12*math.sin(phase*92)+.09*math.sin(phase*138)][face]
            samples.append(tone*min(1,t/.12,(4-t)/.12))
        write("air_"+str(face),samples)

def audio():
    for name,length,start,end,noise in [("shot",.32,175,45,.18),("charge",.30,360,1050,.05),("hit",.12,950,580,.11),("down",.38,430,55,.28),("hurt",.25,110,63,.23),("clear",.65,420,940,.04),("jump",.22,130,340,.37),("land",.23,96,38,.84),("latch",.09,380,87,.9),("rack",.13,195,480,.7)]:
        rng=random.Random(44)
        data=array.array("h")
        phase=0.
        for i in range(int(22050*length)):
            t=i/(22050*length)
            phase+=math.tau*(start+(end-start)*t)/22050
            signal=math.sin(phase)+noise*(rng.random()*2-1)
            sample=15500*signal*min(t*100,1)*(1-t)**3
            if name=="shot":
                seconds=i/22050
                crack=rng.uniform(-1,1)*math.exp(-seconds*110)
                body=math.sin(math.tau*74*seconds)*math.exp(-seconds*18)
                tail=rng.uniform(-1,1)*math.exp(-seconds*24)
                sample=21000*(.64*crack+.48*body+.24*tail)*min(1,seconds/.001)
            data.append(int(max(-32767,min(32767,sample))))
        with wave.open(str(OUT/(name+".wav")),"wb") as out:
            out.setparams((1,2,22050,0,"NONE","not compressed"))
            out.writeframes(data.tobytes())

if __name__ == "__main__":
    bake()
    audio()
    movement_audio()
    print(f"Baked six districts, {len(lots)} buildings and {sum(map(len,boxes.values()))} mesh instances.")
