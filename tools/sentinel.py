"""Assemble an articulated patrol suit from anatomical lofts and joint shells."""
import math

def proxy(out):
    """One low-detail mesh for a suit beyond combat range."""
    vertices, normals, faces = [], [], []
    forms = [
        ((0,1.26,0),(.29,.36,.18)), ((0,1.74,0),(.19,.22,.18)),
        ((0,.92,0),(.22,.15,.16)),
        ((-.15,.47,0),(.11,.46,.13)), ((.15,.47,0),(.11,.46,.13)),
        ((-.32,1.16,-.07),(.11,.27,.12)), ((.32,1.16,-.07),(.11,.27,.12)),
    ]
    for center,scale in forms:
        start=len(vertices)
        for row in range(9):
            latitude=-math.pi/2+.015+row*(math.pi-.03)/8
            for col in range(12):
                angle=col*math.tau/12
                v=(math.cos(latitude)*math.cos(angle),math.sin(latitude),math.cos(latitude)*math.sin(angle))
                vertices.append(tuple(center[i]+v[i]*scale[i] for i in range(3)))
                n=tuple(v[i]/scale[i] for i in range(3))
                magnitude=math.sqrt(sum(value*value for value in n))
                normals.append(tuple(value/magnitude for value in n))
        for row in range(8):
            for col in range(12):
                a=start+row*12+col+1
                b=start+row*12+(col+1)%12+1
                faces.append((a,a+12,b+12,b))
    lines=["v "+" ".join(f"{v:.6f}" for v in p) for p in vertices]
    lines+=["vn "+" ".join(f"{v:.6f}" for v in n) for n in normals]
    lines+=["f "+" ".join(f"{i}//{i}" for i in face) for face in faces]
    (out/"sentinel_distant.obj").write_text("\n".join(lines)+"\n")

def make(material, headers, fmt):
    colors=["alloy","ceramic","fabric","steel","visor","red","coral","gold","roof"]
    lines=["[gd_scene format=3]",*headers,
           '[ext_resource type="ArrayMesh" path="res://generated/sentinel_distant.obj" id="distant"]']+[material(c,moving=True) for c in colors]
    lines+=['[sub_resource type="SphereMesh" id="joint"]\nradial_segments = 24\nrings = 12',
            '[node name="Sentinel" type="Node3D"]']
    lines.append('[node name="Distant" type="MeshInstance3D" parent="."]\nvisible = false\nmesh = ExtResource("distant")\nmaterial_override = SubResource("m_roof")')
    def pivot(name,parent,pos):
        lines.append(f'[node name="{name}" type="Node3D" parent="{parent}"]\nposition = Vector3({fmt(pos)})')
    def part(name,parent,shape,color,pos,scale):
        mesh='SubResource("joint")' if shape=="joint" else f'ExtResource("{shape}")'
        lines.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\nposition = Vector3({fmt(pos)})\nscale = Vector3({fmt(scale)})\nmesh = {mesh}\nmaterial_override = SubResource("m_{color}")')
    pivot("Spine",".",(0,.91,0))
    part("Pelvis","Spine","Guard","alloy",(0,.02,0),(.41,.24,.30))
    part("Undersuit","Spine","Chest","fabric",(0,.32,.01),(.52,.61,.34))
    part("Breastplate","Spine","Chest","fabric",(0,.40,-.049),(.60,.45,.34))
    # Overlapping pectoral shells sit proud of the undersuit with a recessed sternum.
    for side,sign in [("L",-1),("R",1)]:
        part(side+"Pectoral","Spine","Guard","ceramic",(sign*.127,.424,-.146),(.251,.255,.166))
        part(side+"Clavicle","Spine","Bevel","roof",(sign*.133,.532,-.127),(.203,.054,.092))
        part(side+"BeltPod","Spine","Bevel","fabric",(sign*.177,.058,-.101),(.127,.131,.119))
        part(side+"Buckle","Spine","Bevel","alloy",(sign*.177,.064,-.164),(.081,.035,.023))
        for i in range(3):
            part(side+"Vent"+str(i),"Spine","Bevel","visor",(sign*.126,.366+i*.024,-.218),(.101,.012,.017))
    part("Sternum","Spine","Guard","ceramic",(0,.366,-.156),(.087,.204,.094))
    part("ChestLamp","Spine","Visor","red",(-.156,.461,-.223),(.074,.021,.019))
    part("Collar","Spine","Visor","alloy",(0,.63,0),(.39,.095,.31))
    for i in range(3):
        part("Abdominal%d"%i,"Spine","Guard","alloy",(0,.10+i*.065,-.095),(.37+i*.025,.082,.195))
    part("Powerpack","Spine","Bevel","steel",(0,.35,.18),(.43,.44,.21))
    for side,sign in [("L",-1),("R",1)]:
        part(side+"Harness","Spine","Bevel","fabric",(sign*.22,.36,-.19),(.044,.37,.043))
        part(side+"Latch","Spine","Bevel","alloy",(sign*.22,.32,-.217),(.067,.064,.022))
        for height in [.33,.50]:
            part(side+"Fastener"+str(height),"Spine","joint","alloy",(sign*.18,height,-.229),(.024,.024,.014))
        part(side+"PackRail","Spine","Bevel","alloy",(sign*.175,.36,.30),(.038,.40,.029))
    part("Helmet","Spine","Helmet","roof",(0,.82,-.008),(.37,.42,.36))
    part("Faceplate","Spine","Visor","visor",(0,.825,-.064),(.365,.211,.310))
    part("Optics","Spine","Visor","red",(0,.835,-.105),(.315,.033,.238))
    part("Respirator","Spine","Guard","alloy",(0,.699,-.103),(.222,.11,.178))
    for i in range(4):
        part("Filter"+str(i),"Spine","Bevel","visor",((i-1.5)*.032,.70,-.186),(.014,.065,.024))
    for side,sign in [("Left",-1),("Right",1)]:
        hip=side+"Hip"
        knee=hip+"/Knee"
        arm="Spine/"+side+"Arm"
        elbow=arm+"/Elbow"
        pivot(hip,".",(sign*.152,.94,0))
        part("Thigh",hip,"Guard","ceramic",(0,-.193,0),(.236,.43,.25))
        pivot("Knee",hip,(0,-.405,0))
        part("Joint",knee,"joint","fabric",(0,0,0),(.187,.19,.20))
        part("Kneecap",knee,"Guard","alloy",(0,.006,-.073),(.187,.144,.124))
        part("Greave",knee,"Guard","alloy",(0,-.202,.018),(.198,.355,.195))
        part("Shin",knee,"Guard","ceramic",(0,-.185,-.047),(.152,.29,.147))
        part("Boot",knee,"Bevel","fabric",(0,-.422,-.049),(.219,.156,.335))
        pivot(side+"Arm","Spine",(sign*.31,.51,0))
        part("Pauldron",arm,"Guard","ceramic",(sign*.015,-.018,0),(.245,.212,.276))
        part("UpperArm",arm,"Guard","fabric",(0,-.162,0),(.175,.29,.181))
        pivot("Elbow",arm,(0,-.302,0))
        part("Joint",elbow,"joint","alloy",(0,0,0),(.169,.158,.159))
        part("Bracer",elbow,"Guard","ceramic",(0,-.124,0),(.164,.25,.18))
        part("Glove",elbow,"Guard","fabric",(0,-.28,-.012),(.131,.14,.14))
        part(side+"Temple","Spine","joint","alloy",(sign*.165,.804,0),(.083,.142,.155))
        part("ShoulderRim",arm,"Visor","roof",(sign*.015,-.061,0),(.245,.045,.272))
        for i in range(3):
            part("ArmorSeam"+str(i),arm,"Bevel","roof",(sign*.096,-.025+i*.025,-.025),(.015,.012,.16))
        part("WristSeal",elbow,"Visor","roof",(0,-.221,0),(.17,.036,.175))
        for i in range(4):
            part("Knuckle"+str(i),elbow,"Bevel","alloy",((i-1.5)*.028,-.28,-.081),(.021,.045,.019))
    lines.append('[node name="Rifle" type="Node3D" parent="Spine"]\nposition = Vector3(0.105,0.255,-0.392)\nrotation = Vector3(0.06,0.55,-0.04)')
    part("Receiver","Spine/Rifle","Bevel","alloy",(0,0,-.035),(.115,.138,.35))
    part("Buttstock","Spine/Rifle","Guard","fabric",(0,.017,.194),(.103,.132,.24))
    part("Magazine","Spine/Rifle","Bevel","steel",(0,-.096,-.048),(.070,.15,.099))
    part("Handguard","Spine/Rifle","Bevel","roof",(0,.01,-.248),(.098,.091,.23))
    part("Barrel","Spine/Rifle","Bevel","alloy",(0,.014,-.37),(.052,.052,.16))
    part("Muzzle","Spine/Rifle","Visor","red",(0,.014,-.449),(.045,.039,.015))
    part("Scope","Spine/Rifle","Bevel","visor",(0,.106,-.024),(.066,.068,.106))
    for i in range(4):
        part("Rib"+str(i),"Spine/Rifle","Bevel","fabric",(0,.012,-.173-i*.038),(.107,.097,.014))
    lines.append('[node name="ScannerGlow" type="OmniLight3D" parent="Spine"]\nposition = Vector3(0,0.80,-0.25)\nlight_color = Color(1,0.15,0.055,1)\nlight_energy = 0.29\nomni_range = 2.6')
    return "\n\n".join(lines)+"\n"
