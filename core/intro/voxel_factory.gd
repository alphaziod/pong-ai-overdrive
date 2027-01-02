extends RefCounted

# Shared unit-cube factory with cached ShaderMaterials per hex color so all
# 2.5D voxels (Claude, CLI deck, letters, sparks) stay lightweight and consistent.
const BLOCK_SHADER: Shader = preload("block.gdshader")

var cube := BoxMesh.new()
var _materials: Dictionary = {}

func _init() -> void:
	cube.size = Vector3.ONE

func material_for(color_hex: String, unique: bool = false) -> ShaderMaterial:
	if not unique and _materials.has(color_hex):
		return _materials[color_hex]
	var mat := ShaderMaterial.new()
	mat.shader = BLOCK_SHADER
	mat.set_shader_parameter("ink", Color(color_hex))
	mat.set_shader_parameter("flash", 0.0)
	mat.set_shader_parameter("alpha_boost", 1.0)
	if not unique:
		_materials[color_hex] = mat
	return mat

func box(parent: Node3D, at: Vector3, size: Vector3, color_hex: String, unique_mat: bool = false) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	block.mesh = cube
	block.material_override = material_for(color_hex, unique_mat)
	block.position = at
	block.scale = size
	parent.add_child(block)
	return block
