class_name WorldOverlays
extends RefCounted

const MODES := ["Overview","Elevation","Biomes","Fertility","Moisture","Farm suitability",
	"Resources","Buildability","Starting sites","Traversal"]
const RESOURCE_COLORS := {"timber":Color("#97d06b"),"stone":Color("#d0c8b5"),"clay":Color("#ce9b75"),
	"water":Color("#6ed8e9"),"forage":Color("#f4bc58"),"grazing":Color("#bad898")}
const BUILD_COLORS := [Color("#80bd72"),Color("#908065"),Color("#4f9db7"),
	Color("#c87760"),Color("#eca954"),Color("#747c4e")]


static func legend(mode: String) -> String:
	match mode:
		"Elevation": return "Dark lowland → pale high ground"
		"Biomes": return "Green grasslands / woodland · teal wetlands · grey rock · brown exposed soil"
		"Fertility","Farm suitability": return "Dark / low → pale green / high"
		"Moisture": return "Dry earth → wet teal"
		"Resources": return "Green timber · grey stone · terracotta clay · cyan water · amber forage · pale green grazing"
		"Buildability": return "Green buildable · brown restricted · blue water · red steep · amber occupied · olive resource"
		"Starting sites": return "Gold selected · green qualified · brown fallback candidates · cyan water access"
		"Traversal": return "Green traversable · dark blocked · gold crossing candidates"
		_: return "North up · gold selected start · cyan rivers"


static func texture(data: WorldData, mode: String) -> ImageTexture:
	var size := data.config.size
	var image := Image.create_empty(size,size,false,Image.FORMAT_RGB8)
	for z in size:
		for x in size:
			var i := z*size+x
			var color: Color = BiomeGenerator.definition(data.biome[i]).color
			if data.water[i]>0:
				color = Color("#4f9db7")
			match mode:
				"Elevation":
					color = Color("#263e37").lerp(Color("#edddac"),data.cell_height(i)/31.0)
				"Fertility":
					var f_val := SoilSystem.fertility_at(data,data.simulation,Vector2i(x,z)) if not data.simulation.is_empty() else float(data.fertility[i])/255.0
					color = Color("#333a2f").lerp(Color("#e0ed94"),f_val)
				"Moisture":
					var m_val := SoilSystem.moisture_at(data,data.simulation,Vector2i(x,z)) if not data.simulation.is_empty() else float(data.moisture[i])/255.0
					color = Color("#927754").lerp(Color("#5ab7c8"),m_val)
				"Farm suitability":
					color = Color("#352e29").lerp(Color("#b9da61"),float(data.agriculture[i])/255.0)
				"Resources","Starting sites":
					color = color.darkened(.52)
				"Buildability":
					color = BUILD_COLORS[BuildabilityAnalyzer.status(data,Vector2i(x,z))]
				"Traversal":
					color = Color("#36414a") if data.traversal[i]==0 or data.edits.occupancy.has(i) 						else Color("#b5d18a").lerp(Color("#7f5b47"),float(data.traversal[i]-16)/50.0)
			image.set_pixel(x,z,color)
	if mode=="Resources":
		for record in data.resources:
			if data.resource_state(record.id).available:
				_mark(image,record.cell,RESOURCE_COLORS.get(record.type,Color.WHITE),1)
	if mode=="Starting sites":
		for candidate in data.candidates:
			_mark(image,candidate.cell,Color("#8fb279") if candidate.qualified else Color("#9d7358"),2)
		for candidate in data.access:
			_mark(image,candidate,Color("#61c7da"),2)
	if mode=="Traversal":
		for candidate in data.crossings:
			_mark(image,candidate,Color("#f7c964"),2)
	if mode in ["Overview","Starting sites"]:
		_mark(image,data.starting_site,Color("#f5d582"),4)
	return ImageTexture.create_from_image(image)


static func _mark(image: Image, point: Vector2i, color: Color, radius: int) -> void:
	var rect := Rect2i(point-Vector2i.ONE*radius,Vector2i.ONE*(radius*2+1))
	image.fill_rect(rect.intersection(Rect2i(Vector2i.ZERO,image.get_size())),color)

