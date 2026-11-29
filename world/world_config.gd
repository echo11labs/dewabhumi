class_name WorldConfig
extends Resource

@export var seed: int = 14791
@export var size: int = 512
@export var cell_metres: float = 1.0
@export var vertex_spacing: float = 1.0
@export var chunk_size: int = 64
@export_range(0.05,0.8) var water_coverage: float = .34
@export_range(0.0,1.0) var forest_coverage: float = .57
@export_range(0.0,1.0) var roughness: float = .52
@export_range(0.0,1.0) var fertility: float = .60


func validation_error() -> String:
	if size != 512 or cell_metres != 1.0 or vertex_spacing != 1.0:
		return "P02 supports a 512 m map with 1 m cells and terrain vertices."
	if chunk_size < 16 or chunk_size > 128 or size % chunk_size != 0:
		return "Chunk size must divide 512 and be between 16 and 128."
	if seed < -2147483648 or seed > 2147483647:
		return "Seed must be a signed 32-bit integer."
	for setting in [water_coverage, forest_coverage, roughness, fertility]:
		if not is_finite(setting) or setting < 0.0 or setting > 1.0:
			return "Coverage, roughness and fertility must be finite values from 0 to 1."
	return ""


func snapshot() -> Dictionary:
	return {"seed":seed, "size":size, "cell_metres":cell_metres, "vertex_spacing":vertex_spacing,
		"chunk_size":chunk_size, "water":water_coverage, "forest":forest_coverage,
		"roughness":roughness, "fertility":fertility}


static func from_snapshot(values: Dictionary) -> WorldConfig:
	var config := WorldConfig.new()
	for key in config.snapshot():
		if not values.has(key) or typeof(values[key]) not in [TYPE_INT,TYPE_FLOAT]:
			return null
	for key in ["seed","size","chunk_size"]:
		if not is_finite(float(values[key])) or float(values[key]) != floorf(float(values[key])):
			return null
	config.seed = int(values.seed)
	config.size = int(values.size)
	config.cell_metres = float(values.cell_metres)
	config.vertex_spacing = float(values.vertex_spacing)
	config.chunk_size = int(values.chunk_size)
	config.water_coverage = float(values.water)
	config.forest_coverage = float(values.forest)
	config.roughness = float(values.roughness)
	config.fertility = float(values.fertility)
	return config if config.validation_error().is_empty() else null


func seeded_noise(salt: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	var signed_seed := (seed * 134775813 + salt * 48271) & 0xffffffff
	noise.seed = signed_seed if signed_seed<=2147483647 else signed_seed-4294967296
	# FastNoiseLite's samples can alias across the sign bit. Split that half
	# of the seed space into a separate, deterministic coordinate domain.
	if seed<0:
		noise.offset = Vector3(751.23,183.79,0.0)
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise


func random_stream(salt: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = seed * 134775813 + salt * 48271
	return random
