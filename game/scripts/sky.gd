extends Node3D
## Sol, lua, ceu, neblina e clima.
var sun := DirectionalLight3D.new()
var we := WorldEnvironment.new()
var env := Environment.new()
var smat: ShaderMaterial
var hour := 8.6
var day_minutes := 26.0
var cover := 0.42
var cover_t := 0.42
var rain := 0.0
var rain_t := 0.0
var weather_timer := 150.0
var wind_dir := 0.6
var wind_v := Vector3(5, 0, 2)
var wtime := 0.0
var sun_dir := Vector3.UP
var night := 0.0
var fogd := 1.0
var shadow_dist := 320.0
var light_e := 1.0
var freeze := false
# elevacao(graus) -> zenite, horizonte, sol, brilho
const K := [
	[-18.0, Color(0.006, 0.011, 0.030), Color(0.018, 0.028, 0.055), Color(0.0, 0.0, 0.0), Color(0, 0, 0)],
	[-8.0, Color(0.020, 0.040, 0.110), Color(0.095, 0.090, 0.150), Color(0.02, 0.01, 0.01), Color(0.16, 0.05, 0.03)],
	[-2.0, Color(0.055, 0.115, 0.270), Color(0.46, 0.27, 0.23), Color(0.30, 0.09, 0.03), Color(0.85, 0.30, 0.10)],
	[3.0, Color(0.100, 0.200, 0.430), Color(0.72, 0.47, 0.33), Color(1.00, 0.46, 0.19), Color(1.10, 0.52, 0.20)],
	[11.0, Color(0.120, 0.265, 0.560), Color(0.66, 0.62, 0.58), Color(1.18, 0.82, 0.52), Color(0.80, 0.52, 0.28)],
	[28.0, Color(0.105, 0.270, 0.620), Color(0.50, 0.65, 0.82), Color(1.24, 1.10, 0.92), Color(0.45, 0.38, 0.28)],
	[60.0, Color(0.085, 0.235, 0.590), Color(0.44, 0.62, 0.84), Color(1.28, 1.20, 1.06), Color(0.35, 0.32, 0.26)]]

func _ready() -> void:
	add_child(sun); add_child(we)
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.13; sun.directional_shadow_split_3 = 0.38
	sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.1; sun.shadow_blur = 1.1; sun.directional_shadow_fade_start = 0.85
	sun.directional_shadow_max_distance = shadow_dist; sun.light_angular_distance = 0.0; sun.shadow_opacity = 1.0
	smat = ShaderMaterial.new(); smat.shader = load("res://shaders/sky.gdshader"); smat.set_shader_parameter("noise_tex", World.tex.noise)
	var b = World.bin("cloud3d.bin"); var sl: Array[Image] = []
	for i in 64: sl.append(Image.create_from_data(64, 64, false, Image.FORMAT_RG8, b.slice(i * 8192, (i + 1) * 8192)))
	var t3 := ImageTexture3D.new(); t3.create(Image.FORMAT_RG8, 64, 64, 64, false, sl); smat.set_shader_parameter("cloud_tex", t3)
	var sk := Sky.new(); sk.sky_material = smat; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.18; env.tonemap_white = 5.0
	env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.25; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = 0.55; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.06
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": env.adjustment_saturation = 0.94; env.adjustment_contrast = 0.98
	we.environment = env
	step(0.0)

func ramp(e: float, i: int) -> Color:
	if e <= K[0][0]: return K[0][i]
	for j in range(1, K.size()):
		if e <= K[j][0]: return (K[j - 1][i] as Color).lerp(K[j][i], (e - K[j - 1][0]) / (K[j][0] - K[j - 1][0]))
	return K[-1][i]

func step(dt: float) -> void:
	wtime += dt
	if not freeze:
		hour = fmod(hour + dt * 24.0 / (day_minutes * 60.0) * (2.2 if night > 0.9 else 1.0), 24.0)
		weather_timer -= dt
		if weather_timer < 0.0:
			weather_timer = randf_range(110, 260); var r := randf()
			cover_t = 0.30 if r < 0.35 else (0.45 if r < 0.7 else (0.60 if r < 0.88 else 0.86)); rain_t = 0.0 if r < 0.88 else randf_range(0.4, 1.0)
			wind_dir += randf_range(-0.7, 0.7)
	cover = move_toward(cover, cover_t, dt * 0.012); rain = move_toward(rain, rain_t if cover > 0.7 else 0.0, dt * 0.03)
	var ws := lerpf(4.0, 9.0, clampf((cover - 0.4) * 2.0, 0, 1)); wind_v = wind_v.lerp(Vector3(cos(wind_dir), 0, sin(wind_dir)) * ws, clampf(dt * 0.05, 0, 1))
	var a := (hour - 6.0) / 12.0 * PI  # 6h nascer, 18h por
	var el := sin(a) * deg_to_rad(52.0) + deg_to_rad(2.5); var az := cos(a)
	sun_dir = Vector3(az * 1.0, 0, sqrt(maxf(0.0, 1.0 - az * az)) * (0.75 if sin(a) > 0 else -0.75)).normalized() * cos(el) + Vector3(0, sin(el), 0)
	sun_dir = sun_dir.normalized(); var e := rad_to_deg(asin(sun_dir.y)); night = smoothstep(1.0, -9.0, e)
	var moon := Vector3(-sun_dir.x, absf(sun_dir.y) * 0.8 + 0.35, -sun_dir.z * 0.6 + 0.3).normalized()
	var ov := smoothstep(0.55, 0.88, cover); var zen := ramp(e, 1); var hor := ramp(e, 2); var sc := ramp(e, 3); var gl := ramp(e, 4)
	var gz := (zen.r + zen.g + zen.b) / 3.0; var gh := (hor.r + hor.g + hor.b) / 3.0
	zen = zen.lerp(Color(gz * 1.1, gz * 1.15, gz * 1.22), ov * 0.8); hor = hor.lerp(Color(gh * 0.80, gh * 0.84, gh * 0.88), ov * 0.85); gl *= 1.0 - ov * 0.8; var sf := 1.0 - 0.72 * ov
	var is_moon := e < -3.5
	var ld := moon if is_moon else sun_dir; if not is_moon: ld = Vector3(ld.x, maxf(ld.y, 0.025), ld.z).normalized()
	sun.look_at_from_position(ld * 10.0, Vector3.ZERO, Vector3.UP if absf(ld.y) < 0.98 else Vector3.RIGHT)
	light_e = (smoothstep(-3.5, 3.0, e) * 2.05 * sf) if not is_moon else smoothstep(-3.5, -9.0, e) * 0.17 * sf
	sun.light_energy = light_e; sun.light_color = Color(0.62, 0.74, 1.0) if is_moon else Color(sc.r, sc.g, sc.b) / maxf(sc.r, 0.001)
	sun.visible = light_e > 0.004
	env.ambient_light_energy = lerpf(1.05, 1.15, night); env.tonemap_exposure = lerpf(1.16, 1.6, night)
	var fc := hor.lerp(zen, 0.18); env.fog_light_color = fc; env.fog_light_energy = 0.92
	env.fog_density = lerpf(0.000072, 0.00030, maxf(ov * 0.55, rain)) * fogd + 0.00005 * smoothstep(12.0, 0.0, absf(e))
	env.fog_height = 60.0; env.fog_height_density = 0.0
	if env.volumetric_fog_enabled:
		env.volumetric_fog_albedo = Color(0.9, 0.93, 1.0); env.volumetric_fog_density = lerpf(0.0011, 0.0045, maxf(rain, smoothstep(14.0, 2.0, absf(e)) * 0.6))
	var g := RenderingServer
	g.global_shader_parameter_set("sun_dir", sun_dir if not is_moon else moon); g.global_shader_parameter_set("sun_col", Vector3(sc.r, sc.g, sc.b) * sf if not is_moon else Vector3(0.55, 0.66, 0.9) * 0.16 * sf)
	g.global_shader_parameter_set("sky_hor", Vector3(hor.r, hor.g, hor.b)); g.global_shader_parameter_set("sky_zen", Vector3(zen.r, zen.g, zen.b))
	g.global_shader_parameter_set("wind", Vector4(wind_v.normalized().x, 0, wind_v.normalized().z, wind_v.length())); g.global_shader_parameter_set("wtime", wtime)
	g.global_shader_parameter_set("cloud_cover", cover); g.global_shader_parameter_set("night", night); g.global_shader_parameter_set("wetness", rain)
	smat.set_shader_parameter("glow_col", Vector3(gl.r, gl.g, gl.b)); smat.set_shader_parameter("moon_dir", moon)
	World.set_sun(ld)
