class_name WorldTerrainPresentation
extends RefCounted

const RIVER_MESH := preload("res://addons/waterways/water_helper_methods.gd")
const EXTENSION := 380

var data: WorldData
var terrain: Terrain3D


func _init(source: WorldData) -> void:
	data = source


func add_boundary_haze(root: Node3D) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scenes/world/map_boundary_haze.gdshader")
	material.set_shader_parameter("map_size",float(data.config.size))
	material.render_priority = 127
	var haze := MeshInstance3D.new()
	haze.name = "MapBoundaryHaze"
	haze.mesh = quad
	haze.material_override = material
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.extra_cull_margin = 4096.0
	root.add_child(haze)


func build(root: Node3D, surfaces: Array, texture_factory: Callable, palette: Array) -> Terrain3D:
	var size := data.config.size
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D_512m"
	terrain.region_size = 256
	terrain.vertex_spacing = data.config.vertex_spacing
	terrain.mesh_size = 48
	terrain.cull_margin = 26.0
	root.add_child(terrain)
	terrain.material.world_background = Terrain3DMaterial.FLAT
	terrain.material.auto_shader = false
	terrain.material.set_shader_param("blend_sharpness",.48)
	terrain.assets = Terrain3DAssets.new()
	terrain.change_region_size(Terrain3D.SIZE_512)
	for id in surfaces.size():
		var asset := Terrain3DTextureAsset.new()
		asset.name = String(surfaces[id]).capitalize()
		asset.uv_scale = .23 if id in [0,1,3] else .34
		asset.detiling_rotation = .35
		asset.albedo_color = Color(1.30,1.22,1.12) if id==3 else palette[id]
		# Muted earth tints stop the bank reading as a bright halo against the meadow.
		if id==6:
			asset.albedo_color = Color("#b8ad9a")
		elif id==7:
			asset.albedo_color = Color("#a39c90")
		asset.normal_depth = .46
		asset.albedo_texture = texture_factory.call(surfaces[id],false)
		asset.normal_texture = texture_factory.call(surfaces[id],true)
		terrain.assets.set_texture(id,asset)
	_import_playable()
	return terrain


func _import_playable() -> void:
	var size := data.config.size
	var count := size*size
	var edited_heights := data.height.duplicate()
	for index in data.edits.terrain:
		edited_heights[index] = data.edits.terrain[index]
	var heights := Image.create_from_data(size,size,false,Image.FORMAT_RF,edited_heights.to_byte_array())
	var colors := Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
	var controls := PackedByteArray()
	controls.resize(count*4)
	var nuance := data.config.seeded_noise(991,.035)
	for z in size:
		for x in size:
			var i := z*size+x
			var grain := nuance.get_noise_2d(x,z)
			var forest := 0.0
			var bank := 0.0
			for dz in [-3,0,3]:
				for dx in [-3,0,3]:
					var sample := clampi(z+dz,0,size-1)*size+clampi(x+dx,0,size-1)
					forest += float(data.biome[sample] in [2,3])
					bank += float(data.water[sample]>0)
			var woods := .56 * smoothstep(.12,.93,forest/9.0 + grain*.12)
			var shore := .72 * smoothstep(.16,.85,bank/9.0 + grain*.19)
			var dry := .47 * smoothstep(.18,.53,.58-float(data.moisture[i])/255.0+grain*.20)
			var macro := nuance.get_noise_2d(x*.31,z*.31)
			var broad := nuance.get_noise_2d(x*.061,z*.061)
			var base := 0
			var overlay := 3 if woods>dry else 1
			var weight := maxf(woods,dry)
			if shore>weight:
				overlay = 6
				weight = shore
			if data.slope[i]>.45 and woods<.20 and shore<.20:
				overlay = 7
				weight = .56*smoothstep(.45,.90,data.slope[i]+grain*.08)
			var blend := clampi(roundi(weight*255.0),0,255)
			if data.water[i]>0:
				base = 6
				overlay = 7
			else:
				# Wet sediment band where the bank stays close to the channel.
				var wetness := float(bank)/9.0
				if wetness>=.40:
					base = 6
					overlay = 7 if grain>.04 else 2
					blend = clampi(roundi((.10+.26*smoothstep(.40,.95,wetness))*255.0),0,255)
				var from_edge := mini(mini(x,size-1-x),mini(z,size-1-z))
				blend = roundi(float(blend)*smoothstep(0.0,27.0,from_edge))
			controls.encode_u32(i*4,(base<<27)|(overlay<<22)|(blend<<14))
			var tint := clampf(.92+grain*.14+macro*.13+broad*.12,.70,1.14)
			if data.water[i]==0 and bank>=2:
				tint *= .94
			colors.set_pixel(x,z,Color(tint*(1.0+macro*.06+dry*.10),tint*(1.0+broad*.03),tint*(1.0-macro*.05-dry*.07),.72))
	var control_image := Image.create_from_data(size,size,false,Image.FORMAT_RF,controls)
	terrain.data.import_images([heights,control_image,colors],Vector3.ZERO,0.0,1.0)


func add_outside_region(region: Vector2i) -> void:
	var size := data.config.size
	var heights := PackedFloat32Array()
	heights.resize(size*size)
	var noise := data.config.seeded_noise(1901,.013)
	var trunk: PackedVector3Array = data.rivers[0].points
	var tributary: PackedVector3Array = data.rivers[1].points
	var edge := Vector3.ZERO
	var channel_width := 0.0
	var trunk_extension := region.x==0 and region.y!=0
	var branch_extension := region.x<0 and region.y==0
	if trunk_extension:
		var sample := 0 if region.y<0 else size-1
		edge = trunk[sample]
		channel_width = data.rivers[0].widths[sample]
	elif branch_extension:
		edge = tributary[0]
		channel_width = data.rivers[1].widths[0]
	for z in size:
		var wz := region.y*size+z
		for x in size:
			var wx := region.x*size+x
			var boundary := Vector2i(clampi(wx,0,size-1),clampi(wz,0,size-1))
			var boundary_index := boundary.y*size+boundary.x
			var previous := data.cell_height(boundary_index)
			var distance_out := float(maxi(absi(wx-boundary.x),absi(wz-boundary.y)))
			var outside := 10.0+noise.get_noise_2d(wx,wz)*3.5
			if trunk_extension or branch_extension:
				var across := absf(float(wx)-edge.x) if trunk_extension else absf(float(wz)-edge.z)
				var surface := edge.y+(float(wz)-edge.z)*-.003 if trunk_extension else edge.y-float(wx)*.003
				if across<channel_width+13.0:
					outside = lerpf(surface-.86,surface+4.0,smoothstep(channel_width-.25,channel_width+11.0,across))
			var offset := z*size+x
			heights[offset] = lerpf(previous,outside,smoothstep(3.0,44.0,distance_out))
	var height_image := Image.create_from_data(size,size,false,Image.FORMAT_RF,heights.to_byte_array())
	terrain.data.import_images([height_image,null,null],Vector3(region.x*size,0,region.y*size),0.0,1.0)


func add_water(root: Node3D, material: ShaderMaterial) -> void:
	material.set_shader_parameter("roughness",.62)
	material.set_shader_parameter("albedo_color",Projection(Vector4(.36,.49,.37,0),Vector4(.14,.31,.29,1),Vector4.ZERO,Vector4.ZERO))
	material.set_shader_parameter("albedo_depth",1.35)
	material.set_shader_parameter("normal_scale",.43)
	material.set_shader_parameter("lab_specular",.075)
	for river in data.rivers:
		var original: PackedVector3Array = river.points
		var sizes: PackedFloat32Array = river.widths
		var main: bool = river.id=="main"
		var curve := Curve3D.new()
		curve.bake_interval = .8
		var start := original[0]
		var last := original[-1]
		var upstream := Vector3(0,EXTENSION*.003,-EXTENSION) if main else Vector3(-EXTENSION,EXTENSION*.003,0)
		curve.add_point(start+upstream)
		for i in original.size():
			var point := original[i]
			if not main:
				# Sink the short overlapping tip below the trunk surface.
				point.y -= .18*smoothstep(float(original.size()-14),float(original.size()-1),float(i))
			curve.add_point(point)
		if main:
			curve.add_point(last+Vector3(0,-EXTENSION*.003,EXTENSION))
		var steps := maxi(2,int(curve.get_baked_length()/.95))
		var widths: Array[float] = []
		for step in steps+1:
			var point := curve.sample_baked(curve.get_baked_length()*float(step)/steps)
			var index := clampi(roundi(point.z if main else point.x),0,sizes.size()-1)
			widths.append(sizes[index]+.61)
		var surface := MeshInstance3D.new()
		surface.name = "Waterways_"+String(river.id)
		surface.mesh = RIVER_MESH.generate_river_mesh(curve,steps,1,3,.65,widths)
		surface.material_override = material
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(surface)




