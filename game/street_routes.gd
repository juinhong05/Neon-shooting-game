extends RefCounted

const Surface = preload("res://game/surface.gd")
const GRID := [-32,-24,-16,-8,0,8,16,24,32]
var points := PackedVector3Array()
var links: Array[Array] = []
var face_start := PackedInt32Array()
var next_hop := PackedInt32Array()
var goal := -1
var last_target := Vector3.INF

func _init() -> void:
	var seams := {}
	for face in range(6):
		face_start.append(points.size())
		var ids := {}
		for z in range(GRID.size()):
			for x in range(GRID.size()):
				# Mid-block nodes give hunters an approach to doorways and alleys.
				if x%2 and z%2: continue
				var id := points.size()
				var p := Surface.point(face,GRID[x],GRID[z])
				points.append(p)
				links.append([])
				ids[Vector2i(x,z)]=id
				for previous in [Vector2i(x-1,z),Vector2i(x,z-1)]:
					if ids.has(previous): connect_streets(id,ids[previous])
				if x in [0,8] or z in [0,8]:
					var joint := Surface.core_point(p)
					for other: int in seams.get(joint,[]): connect_streets(id,other)
					if not seams.has(joint): seams[joint]=[]
					seams[joint].append(id)
	face_start.append(points.size())
	next_hop.resize(points.size())

func connect_streets(a: int,b: int) -> void:
	links[a].append(b)
	links[b].append(a)

func anchor(p: Vector3, blocked: Callable) -> int:
	var face := Surface.district(p)
	var nearest := -1
	var best := INF
	for id in range(face_start[face],face_start[face+1]):
		var dist := points[id].distance_squared_to(p)
		if dist>=best: continue
		if blocked.call(p+Surface.up_at(p),points[id]+Surface.UP[face]): continue
		best=dist
		nearest=id
	return nearest

func track(p: Vector3, blocked: Callable) -> void:
	if goal>=0 and last_target.distance_squared_to(p)<2.25: return
	last_target=p
	var id := anchor(p,blocked)
	if id==goal or id<0: return
	goal=id
	# A single reverse search supplies shortest street routes for the whole squad.
	next_hop.fill(-1)
	next_hop[id]=id
	var queue := PackedInt32Array([id])
	var cursor := 0
	while cursor<queue.size():
		var here := queue[cursor]
		cursor+=1
		for adjacent: int in links[here]:
			if next_hop[adjacent]<0:
				next_hop[adjacent]=here
				queue.append(adjacent)
