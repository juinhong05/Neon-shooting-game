"""Assemble an articulated patrol suit from anatomical lofts and joint shells."""
def make(material, headers, fmt):
    colors=["alloy","ceramic","fabric","steel","visor","red","coral","gold","roof"]
    lines=["[gd_scene format=3]",*headers]+[material(c,moving=True) for c in colors]
    lines+=['[sub_resource type="SphereMesh" id="joint"]\nradial_segments = 24\nrings = 12',
            '[node name="Sentinel" type="Node3D"]']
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
