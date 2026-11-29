extends "res://scenes/world/world_demo.gd"

signal placement_feedback(message: String)

const CAPTURE_DIR := "res://docs/evidence/P03"
const CATEGORIES := ["housing","livestock","storage","production","infrastructure","agriculture"]

var construction: ConstructionManager
var construction_view: ConstructionPresentation
var panel_construction: PanelContainer
var catalogue: ItemList
var category: OptionButton
var report: Label
var catalogue_info: Label
var width_option: OptionButton
var confirm_dialog: ConfirmationDialog
var preview_node: Node3D
var tool_id := ""
var selected_id := ""
var editing_id := ""
var demolish_id := ""
var placement_rotation := 0
var anchors: Array[Vector2i] = []
var hover := Vector2i(-1,-1)
var drag_start := Vector2i(-1,-1)
var pressed := false
var thumbnails: Dictionary = {}


func _ready() -> void:
	await super._ready()
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or construction==null:
		return
	if args.has("--capture-p03"):
		capture = true
		await P03Evidence.new(self).capture()
		get_tree().quit()
	elif args.has("--benchmark-p03"):
		benchmark = true
		await P03Evidence.new(self).measure()
		get_tree().quit()
	else:
		await _bake_icons()


func _present(candidate: WorldData) -> bool:
	if not await super._present(candidate):
		return false
	for child in buildings_root.get_children():
		buildings_root.remove_child(child)
		child.queue_free()
	construction = ConstructionManager.new(candidate)
	construction_view = ConstructionPresentation.new(candidate,population,buildings_root)
	construction.changed.connect(_construction_changed)
	for id in data.edits.entities:
		construction_view.render(id)
	for id in data.edits.infrastructure:
		construction_view.render(id)
	preview_node = Node3D.new()
	map_root.add_child(preview_node)
	_cancel()
	selected_id = ""
	return true


func _make_panel() -> void:
	super._make_panel()
	panel_construction = PanelContainer.new()
	toolbar.get_parent().add_child(panel_construction)
	panel_construction.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel_construction.offset_left = 12
	panel_construction.offset_bottom = -12
	panel_construction.offset_top = -280
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#24251eeb")
	style.border_color = Color("#847159")
	style.set_border_width_all(1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel_construction.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	panel_construction.add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	category = OptionButton.new()
	for group in CATEGORIES:
		category.add_item(group.capitalize())
	category.item_selected.connect(func(index: int) -> void:
		_cancel()
		_catalogue_category(index))
	bar.add_child(category)
	_button(bar,"Inspect",func() -> void: _choose(""))
	_button(bar,"Rotate · R",_rotate)
	_button(bar,"Finish · Enter",_confirm)
	_button(bar,"Cancel · Esc",_cancel)
	_button(bar,"Demolish",func() -> void: _choose("demolish"))
	width_option = OptionButton.new()
	width_option.add_item("1 m path")
	width_option.add_item("3 m path")
	width_option.item_selected.connect(func(_index: int) -> void: _update_preview(hover))
	bar.add_child(width_option)
	catalogue = ItemList.new()
	catalogue.custom_minimum_size = Vector2(650,106)
	catalogue.max_columns = 8
	catalogue.fixed_column_width = 125
	catalogue.icon_mode = ItemList.ICON_MODE_TOP
	catalogue.fixed_icon_size = Vector2i(56,48)
	catalogue.item_selected.connect(func(index: int) -> void: _choose(str(catalogue.get_item_metadata(index))))
	column.add_child(catalogue)
	catalogue_info = Label.new()
	column.add_child(catalogue_info)
	report = Label.new()
	report.custom_minimum_size.x = 650
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(report)
	var lower := HBoxContainer.new()
	column.add_child(lower)
	if _allow_manual_construction():
		_button(lower,"Advance stage · Dev",_advance)
	_button(lower,"Open / close gate",_toggle_gate)
	_button(lower,"Redraw road or field",_redraw)
	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.title = "Confirm demolition"
	confirm_dialog.confirmed.connect(_commit_demolition)
	add_child(confirm_dialog)
	_catalogue_category(0)
	report.text = "Select a building or infrastructure tool. Click the valley to inspect existing works."


func _catalogue_category(index: int) -> void:
	catalogue.clear()
	for id in AssetRegistry.catalogue_ids():
		var definition := AssetRegistry.building(id)
		if definition.category!=CATEGORIES[index]:
			continue
		var at := catalogue.add_item(definition.name,thumbnails.get(id))
		catalogue.set_item_metadata(at,id)
		if id==tool_id:
			catalogue.select(at)


func _bake_icons() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(112,96)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var studio := Node3D.new()
	viewport.add_child(studio)
	_light(studio)
	var lamp := Camera3D.new()
	lamp.projection = Camera3D.PROJECTION_ORTHOGONAL
	lamp.size = 7.3
	studio.add_child(lamp)
	lamp.position = Vector3(6,5.7,6)
	lamp.look_at(Vector3(0,1.25,0))
	lamp.make_current()
	var registry := AssetRegistry.new()
	for id in AssetRegistry.catalogue_ids():
		var source := registry.building_visual(id)
		if source==null:
			continue
		var model := source.instantiate()
		studio.add_child(model)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		thumbnails[id] = ImageTexture.create_from_image(viewport.get_texture().get_image())
		studio.remove_child(model)
		model.queue_free()
	viewport.queue_free()
	_catalogue_category(category.selected)


func _say(message: String) -> void:
	if is_instance_valid(report):
		report.text = message
	placement_feedback.emit(message)


func _choose(id: String) -> void:
	_cancel()
	tool_id = id
	selected_id = ""
	if id.is_empty():
		catalogue_info.text = ""
		_say("Click a building, gate or route to inspect it.")
		return
	if id=="demolish":
		catalogue_info.text = ""
		_say("Click a site or a piece of infrastructure to remove it.")
		return
	var spec := AssetRegistry.building(id)
	var group := CATEGORIES.find(spec.category)
	if group>=0:
		category.select(group)
		_catalogue_category(group)
	var costs: Array[String] = []
	for kind in spec.requirements:
		if spec.requirements[kind]>0:
			costs.append("%s %d" % [kind, spec.requirements[kind]])
	var action := "Click to place · R rotates" if spec.get("tool","building")=="building" else "Click control points · Enter finishes"
	if id=="gate":
		action = "Click an existing fence cell"
	elif id=="bridge":
		action = "Click two aligned dry banks, or click a narrow channel to suggest a span"
	elif id=="fence":
		action = "Drag a segment, or click control points and press Enter"
	_update_catalogue_info(spec,costs)
	_say("%s · %s" % [spec.name,action])


func _cancel() -> void:
	tool_id = ""
	if is_instance_valid(catalogue):
		catalogue.deselect_all()
	anchors.clear()
	editing_id = ""
	pressed = false
	_clear_preview()
	if is_instance_valid(catalogue_info):
		catalogue_info.text = ""
	_say("Plan cleared. Select a tool or click to inspect.")


func _rotate() -> void:
	placement_rotation = (placement_rotation+1)%4
	_update_preview(hover)


func _update_catalogue_info(spec: Dictionary,costs: Array[String]) -> void:
	var size := PlacementValidator.footprint(spec,placement_rotation)
	catalogue_info.text = "%s · %s" % [spec.name,", ".join(costs) if not costs.is_empty() else "No material estimate"]
	if spec.get("tool","building")=="building":
		catalogue_info.text += " · %d × %d m · maximum grade %.0f%%" % [size.x,size.y,spec.placement.max_slope*100.0]


func _width() -> int:
	return 3 if width_option.selected==1 else 1


func _confirm() -> void:
	if busy or construction==null or tool_id.is_empty() or tool_id=="demolish":
		return
	var definition := AssetRegistry.building(tool_id)
	var kind: String = definition.get("tool","building")
	var response := construction.build(tool_id,hover,placement_rotation) if kind=="building" else construction.plan(kind,anchors,_width(),editing_id)
	if not response.ok:
		_say(response.reason)
		return
	selected_id = response.id
	if kind=="gate":
		_refresh_fences()
	if kind!="building":
		anchors.clear()
		editing_id = ""
	_clear_preview()
	_inspect(selected_id)
	_say(response.reason)


func _allow_manual_construction() -> bool:
	return true


func _advance() -> void:
	if _allow_manual_construction() and not busy and construction!=null and construction.advance(selected_id):
		_inspect(selected_id)


func _toggle_gate() -> void:
	if not busy and construction!=null and construction.toggle_gate(selected_id):
		_inspect(selected_id)


func _redraw() -> void:
	if busy or construction==null:
		return
	var record: Dictionary = data.edits.infrastructure.get(selected_id,{})
	if record.get("kind","") not in ["road","field"]:
		_say("Inspect a road or field first.")
		return
	_choose(record.kind)
	editing_id = record.id
	_say("Draw a replacement for the selected "+record.kind+". The existing plan stays until confirmed.")


func _commit_demolition() -> void:
	if not busy and construction!=null and construction.demolish(demolish_id,true):
		_refresh_fences()
		_say("Removed from the settlement.")
		selected_id = ""


func _inspect(id: String) -> void:
	var entity: Dictionary = data.edits.entities.get(id,{})
	var plan: Dictionary = data.edits.infrastructure.get(id,{})
	if not entity.is_empty():
		var info := AssetRegistry.building(entity.definition)
		_say("%s · %s · %d° · %s" % [info.name,ConstructionManager.STAGES[entity.get("stage",4)],
			entity.get("rotation",0)*90,id])
	elif not plan.is_empty():
		var details := "%d cells" % plan.cells.size()
		if plan.has("fertility"):
			details += " · fertility %.0f%% · moisture %.0f%%" % [100.0*plan.fertility,100.0*plan.moisture]
		if plan.has("capacity"):
			details += " · grazing capacity %d" % plan.capacity
		if plan.has("open"):
			details += " · open" if plan.open else " · closed"
		_say("%s · %s" % [AssetRegistry.building(plan.kind).name,details])


func _click(cell: Vector2i) -> void:
	if cell.x<0:
		return
	if tool_id.is_empty() or tool_id=="demolish":
		var index := WorldGrid.index(cell,data.config.size)
		var id: String = data.edits.occupancy.get(index,"")
		var owners := ConstructionOccupancy.entries(data,cell)
		if id.is_empty() and not owners.is_empty():
			id = owners[-1]
		selected_id = id
		if id.is_empty():
			_say("Cell %s · no construction" % str(cell))
			return
		if tool_id=="demolish":
			demolish_id = id
			if construction.needs_confirmation(id):
				confirm_dialog.dialog_text = "Remove this work and clear its occupancy and navigation entries?"
				confirm_dialog.popup_centered()
			else:
				_commit_demolition()
		else:
			_inspect(id)
		return
	var kind: String = AssetRegistry.building(tool_id).get("tool","building")
	if kind=="building":
		hover = cell
		_confirm()
		return
	if kind=="bridge" and anchors.is_empty() and data.water[WorldGrid.index(cell,data.config.size)]>0:
		anchors = InfrastructurePlans.bridge_at(data,cell)
		if anchors.size()==2:
			_update_preview(cell)
			_say("Suggested bridge span. Press Enter to confirm.")
			return
	if anchors.size()<96 and (anchors.is_empty() or anchors[-1]!=cell):
		anchors.append(cell)
	if kind=="gate":
		_confirm()
	elif kind=="bridge" and anchors.size()==2:
		_confirm()
		if anchors.size()==2:
			anchors.clear()
	else:
		_update_preview(cell)


func _clear_preview() -> void:
	if not is_instance_valid(preview_node):
		return
	for child in preview_node.get_children():
		preview_node.remove_child(child)
		child.queue_free()


func _update_preview(cell: Vector2i) -> void:
	_clear_preview()
	if construction_view==null or cell.x<0 or tool_id in ["","demolish"]:
		return
	var spec := AssetRegistry.building(tool_id)
	var kind: String = spec.get("tool","building")
	var result: Dictionary
	var cells: Array[Vector2i] = []
	if kind=="building":
		var costs: Array[String] = []
		for material in spec.requirements:
			costs.append("%s %d" % [material,spec.requirements[material]])
		_update_catalogue_info(spec,costs)
		result = construction.validate_building(tool_id,cell,placement_rotation)
		var size := PlacementValidator.footprint(spec,placement_rotation)
		for z in size.y:
			for x in size.x:
				var point := cell+Vector2i(x,z)
				if WorldGrid.index(point,data.config.size)>=0:
					cells.append(point)
	else:
		var path: Array[Vector2i] = anchors.duplicate()
		if path.is_empty() or (path[-1]!=cell and (kind!="bridge" or path.size()<2)):
			path.append(cell)
		if kind=="gate":
			path.assign([cell])
		result = InfrastructurePlans.validate(data,kind,path,_width(),editing_id)
		if result.ok:
			cells.assign(result.cells)
		else:
			cells = InfrastructurePlans.raster_line(path)
	var offset := 1.4 if kind=="bridge" else .105
	if kind=="bridge" and result.ok:
		for point in cells:
			var rise := float(result.deck)-construction_view.ground(Vector2(point)+Vector2.ONE*.5).y
			construction_view.draw_cells(preview_node,[point],"#8fca79",rise,.48)
	else:
		construction_view.draw_cells(preview_node,cells,"#8bce76" if result.ok else "#e67f68",offset,.48)
	if kind=="building":
		var visual := population.registry.building_visual(tool_id)
		if visual!=null:
			var ghost := visual.instantiate() as Node3D
			preview_node.add_child(ghost)
			ghost.position = construction_view.ground(Vector2(cell)+Vector2(PlacementValidator.footprint(spec,placement_rotation))*.5)
			ghost.rotation.y = -placement_rotation*PI*.5
			for part in ghost.find_children("*","MeshInstance3D",true,false):
				part.material_override = construction_view._material("#9bd789" if result.ok else "#eb8974",.43)
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_say("%s · %s%s" % [spec.name,result.reason,
		" · fertility %.0f%%, moisture %.0f%%" % [100.0*result.fertility,100.0*result.moisture] if result.has("fertility") else ""])


func _mouse_cell(pointer: Vector2) -> Vector2i:
	var local := pointer-display.position
	if not Rect2(Vector2.ZERO,display.size).has_point(local):
		return Vector2i(-1,-1)
	var point := local*Vector2(world_view.size)/display.size
	var ray_start := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var previous := ray_start
	for length in range(4,580,4):
		var at := ray_start+direction*length
		var height := terrain.data.get_height(at)
		if is_finite(height) and at.y<height:
			for step in 8:
				var pivot := previous.lerp(at,.5)
				var y := terrain.data.get_height(pivot)
				if is_finite(y) and pivot.y<y:
					at = pivot
				else:
					previous = pivot
			var cell := WorldGrid.cell_at(at)
			return cell if WorldGrid.index(cell,data.config.size)>=0 else Vector2i(-1,-1)
		previous = at
	return Vector2i(-1,-1)


func _unhandled_input(event: InputEvent) -> void:
	if not world_input_enabled or not ready_to_view or busy or capture or benchmark:
		return
	if event is InputEventMouseMotion:
		var cell := _mouse_cell(event.position)
		if cell!=hover:
			hover = cell
			_update_preview(hover)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var cell := _mouse_cell(event.position)
		if event.pressed:
			pressed = true
			drag_start = cell
		elif pressed:
			pressed = false
			if tool_id=="fence" and drag_start.x>=0 and cell.x>=0 and drag_start!=cell:
				anchors.assign([drag_start,cell])
				_confirm()
			else:
				_click(cell)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: _cancel()
			KEY_R: _rotate()
			KEY_ENTER: _confirm()
	super._unhandled_input(event)


func _construction_changed(ids: PackedStringArray, heights: PackedInt32Array) -> void:
	if not heights.is_empty():
		for index in heights:
			var cell := WorldGrid.coordinates(index,data.config.size)
			terrain.data.set_height(Vector3(cell.x,0,cell.y),data.cell_height(index))
		terrain.data.update_maps(Terrain3DRegion.TYPE_HEIGHT,false,false)
	for id in ids:
		construction_view.render(id)
	if is_instance_valid(population.cover):
		population.cover.refresh()
	if is_instance_valid(population.detail):
		population.detail.refresh()
	for mode in ["Buildability","Traversal","Elevation"]:
		textures.erase(mode)
	if preview_panel.visible and map_mode in ["Buildability","Traversal","Elevation"]:
		_on_overlay(overlay_select.selected)


func _refresh_fences() -> void:
	for record in data.edits.infrastructure.values():
		if record.kind=="fence":
			construction_view.render(record.id)


func _save_path() -> String:
	return "user://p03-settlement.world"


func _load_path() -> String:
	return _save_path() if FileAccess.file_exists(_save_path()) else SAVE_FILE


func _swap_model() -> void:
	if busy or construction_view==null or not data.edits.entities.has("starter-jhupro"):
		return
	var target_model := "jhupro_aged.glb" if model_replaced else "jhupro_dark.glb"
	if population.registry.replace_building_visual("jhupro","complete","res://assets/art_direction/"+target_model):
		model_replaced = not model_replaced
		construction_view.render("starter-jhupro")
		_say("Starter Jhupro visual switched.")


