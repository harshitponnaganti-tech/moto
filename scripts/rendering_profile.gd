extends RefCounted
class_name SuperbikeRenderingProfile

# Shared, mobile-conscious rendering setup for garage and race scenes.
static func configure_environment(
	env: Environment,
	use_sky: bool,
	sky_top: Color,
	sky_horizon: Color
) -> void:
	if use_sky:
		var sky_material := ProceduralSkyMaterial.new()
		sky_material.sky_top_color = sky_top
		sky_material.sky_horizon_color = sky_horizon
		sky_material.ground_bottom_color = Color(0.075, 0.09, 0.075)
		sky_material.ground_horizon_color = Color(0.38, 0.43, 0.39)
		sky_material.sun_angle_max = 18.0
		var sky := Sky.new()
		sky.sky_material = sky_material
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.62
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = sky_horizon
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = sky_top
		env.ambient_light_energy = 0.58

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.0

static func create_pbr_material(
	color: Color,
	metallic: float = 0.0,
	roughness: float = 0.5,
	clearcoat: float = 0.0,
	albedo_map: Texture2D = null,
	normal_map: Texture2D = null,
	roughness_map: Texture2D = null,
	metallic_map: Texture2D = null
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = clampf(metallic, 0.0, 1.0)
	material.roughness = clampf(roughness, 0.04, 1.0)
	material.metallic_specular = 0.65

	if clearcoat > 0.0:
		material.clearcoat_enabled = true
		material.clearcoat = clampf(clearcoat, 0.0, 1.0)
		material.clearcoat_roughness = 0.2

	if albedo_map != null:
		material.albedo_texture = albedo_map
	if normal_map != null:
		material.normal_enabled = true
		material.normal_texture = normal_map
		material.normal_scale = 1.0
	if roughness_map != null:
		material.roughness_texture = roughness_map
	if metallic_map != null:
		material.metallic_texture = metallic_map

	return material
