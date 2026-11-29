class_name WorldGenerator
extends RefCounted

const PHASES := ["Drainage","Elevation and slopes","Soil","Biomes","Buildability and start",
	"Resources","Vegetation","Validation"]

var data: WorldData
var phase := 0
var error := ""
var drainage: Dictionary
var cancelled := false


func begin(config: WorldConfig) -> bool:
	error = config.validation_error()
	if not error.is_empty():
		return false
	data = WorldData.new()
	data.initialize(WorldConfig.from_snapshot(config.snapshot()))
	phase = 0
	cancelled = false
	return true


func step() -> bool:
	if cancelled or data==null or phase>=PHASES.size():
		return false
	match phase:
		0:
			drainage = HydrologyGenerator.build(data)
		1:
			TerrainGenerator.build(data,drainage)
		2:
			SoilGenerator.build(data,drainage.distances)
		3:
			BiomeGenerator.build(data,drainage.distances)
		4:
			BuildabilityAnalyzer.build(data,drainage.distances)
			BuildabilityAnalyzer.select_start(data,drainage.distances)
		5:
			ResourceGenerator.build(data)
		6:
			VegetationGenerator.build(data,drainage.distances)
			drainage.clear()
		7:
			data.rebuild_indices()
			error = GenerationValidator.validate(data)
	phase += 1
	return phase<PHASES.size()


func cancel() -> void:
	cancelled = true
	data = null
	drainage.clear()
	error = "Generation cancelled."


func generate(config: WorldConfig) -> WorldData:
	if not begin(config):
		return null
	while step():
		pass
	return data if error.is_empty() else null
