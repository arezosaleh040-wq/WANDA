extends Node3D

const ROAD_LENGTH := 1200.0
const FINISH_Z := -1080.0
const PLAYER_SPEED := 42.0
const BOT_COUNT := 7

var player: Node3D
var bots: Array[Dictionary] = []
var camera: Camera3D
var hud: Label
var result_panel: Label
var steer := 0.0
var race_over := false
var player_speed := PLAYER_SPEED
var elapsed := 0.0

func _ready() -> void:
    await _show_loading_screen()
    _build_environment()
    _build_track()
    _build_scenery()
    player = _make_car(Color(0.02, 0.48, 1.0), true)
    add_child(player)
    player.position = Vector3(0, 0, -8)
    for i in range(BOT_COUNT):
        var bot := _make_car([Color(0.92,0.08,0.06), Color(0.98,0.62,0.03), Color(0.08,0.78,0.38), Color(0.68,0.12,0.86), Color(0.9,0.9,0.92), Color(0.05,0.75,0.8), Color(0.9,0.22,0.42)][i], false)
        add_child(bot)
        bot.position = Vector3([-5.0,-1.7,1.7,5.0,-5.0,1.7,5.0][i], 0, -14.0 - float(i % 3) * 5.0)
        bots.append({"node": bot, "speed": 36.0 + float((i * 7) % 13), "lane": bot.position.x, "phase": float(i) * 1.7})
    _build_camera()
    _build_hud()

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.34, 0.68)
    sky_mat.sky_horizon_color = Color(0.72, 0.84, 0.96)
    sky_mat.ground_bottom_color = Color(0.18, 0.22, 0.19)
    sky_mat.ground_horizon_color = Color(0.62, 0.68, 0.62)
    sky_mat.sun_angle_max = 18.0
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.65
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.05
    env.glow_enabled = true
    env.glow_intensity = 0.22
    env.fog_enabled = true
    env.fog_light_color = Color(0.72, 0.81, 0.9)
    env.fog_density = 0.0015
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.name = "HighQualitySun"
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_color = Color(1.0, 0.91, 0.77)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 180.0
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    add_child(sun)

    var probe := ReflectionProbe.new()
    probe.name = "CarPaintReflectionProbe"
    probe.position = Vector3(0, 3, -18)
    probe.size = Vector3(28, 12, 45)
    probe.intensity = 1.25
    probe.max_distance = 55.0
    add_child(probe)

func _mat(color: Color, roughness := 0.7, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, name := "Mesh") -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = material
    parent.add_child(mi)
    return mi

func _build_track() -> void:
    var road_mat := _mat(Color(0.075,0.082,0.09), 0.94)
    var road := _box(self, Vector3(18,0.25,ROAD_LENGTH), Vector3(0,-0.16,-ROAD_LENGTH/2.0), road_mat, "Asphalt")
    road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var edge_mat := _mat(Color(0.88,0.88,0.82), 0.55)
    var red_mat := _mat(Color(0.82,0.06,0.045), 0.6)
    _box(self, Vector3(0.22,0.03,ROAD_LENGTH), Vector3(-8.65,0.0,-ROAD_LENGTH/2.0), edge_mat, "LeftEdge")
    _box(self, Vector3(0.22,0.03,ROAD_LENGTH), Vector3(8.65,0.0,-ROAD_LENGTH/2.0), edge_mat, "RightEdge")
    var dash_mat := _mat(Color(0.92,0.91,0.78), 0.8)
    for z in range(-20, -int(ROAD_LENGTH), -24):
        _box(self, Vector3(0.12,0.025,10), Vector3(0,0.005,float(z)), dash_mat, "LaneDash")
    for side in [-1.0, 1.0]:
        _box(self, Vector3(0.55,0.12,ROAD_LENGTH), Vector3(side*9.3,-0.05,-ROAD_LENGTH/2.0), red_mat, "Kerb")
    var finish_mat := _mat(Color(0.96,0.96,0.96), 0.7)
    for x in range(-8, 8):
        for row in range(2):
            var c := Color(0.95,0.95,0.95) if (x + row) % 2 == 0 else Color(0.04,0.04,0.04)
            _box(self, Vector3(1.0,0.035,1.0), Vector3(float(x)+0.5,0.025,FINISH_Z+float(row)), _mat(c,0.8), "FinishTile")
    var gantry_mat := _mat(Color(0.12,0.16,0.22), 0.38, 0.65)
    _box(self, Vector3(0.5,7.0,0.5), Vector3(-10,3.4,FINISH_Z), gantry_mat, "FinishLeftPost")
    _box(self, Vector3(0.5,7.0,0.5), Vector3(10,3.4,FINISH_Z), gantry_mat, "FinishRightPost")
    _box(self, Vector3(20.5,0.8,0.65), Vector3(0,6.6,FINISH_Z), gantry_mat, "FinishBeam")

func _build_scenery() -> void:
    var grass := _mat(Color(0.18,0.34,0.17), 1.0)
    var concrete := _mat(Color(0.42,0.45,0.48), 0.9)
    var glass := _mat(Color(0.12,0.28,0.42), 0.18, 0.55)
    var trunk := _mat(Color(0.22,0.12,0.07), 0.95)
    var leaves := _mat(Color(0.12,0.32,0.16), 0.9)
    _box(self, Vector3(180,0.15,ROAD_LENGTH+100), Vector3(0,-0.38,-ROAD_LENGTH/2.0), grass, "Landscape")
    for i in range(34):
        var z := -35.0 - float(i)*31.0
        for side in [-1.0,1.0]:
            var x := side * (17.0 + float((i*7)%9))
            if i % 3 == 0:
                var h := 8.0 + float((i*5)%15)
                var b := _box(self, Vector3(8.0,h,10.0), Vector3(x,h/2.0-0.1,z), concrete, "TracksideBuilding")
                _box(b, Vector3(8.08,h*0.55,0.08), Vector3(0,0,5.05), glass, "WindowBand")
            else:
                _box(self, Vector3(0.55,3.2,0.55), Vector3(x,1.4,z), trunk, "TreeTrunk")
                var crown := MeshInstance3D.new()
                var sphere := SphereMesh.new()
                sphere.radius = 2.2
                sphere.height = 4.8
                crown.mesh = sphere
                crown.position = Vector3(x,4.2,z)
                crown.material_override = leaves
                add_child(crown)
    var barrier := _mat(Color(0.7,0.73,0.75),0.6,0.35)
    for side in [-1.0,1.0]:
        _box(self, Vector3(0.4,1.0,ROAD_LENGTH), Vector3(side*11.0,0.45,-ROAD_LENGTH/2.0), barrier, "SafetyBarrier")

func _make_car(color: Color, is_player: bool) -> Node3D:
    var root := Node3D.new()
    root.name = "PlayerCar" if is_player else "RacerAI"
    var paint := _mat(color, 0.19, 0.88)
    paint.clearcoat_enabled = true
    paint.clearcoat = 0.8
    paint.clearcoat_roughness = 0.12
    var dark := _mat(Color(0.025,0.035,0.05),0.22,0.35)
    var glass := _mat(Color(0.035,0.12,0.19),0.12,0.7)
    var chrome := _mat(Color(0.62,0.68,0.74),0.16,0.92)
    _box(root, Vector3(2.0,0.62,4.35), Vector3(0,0.78,0), paint, "MetallicBody")
    _box(root, Vector3(1.58,0.68,2.15), Vector3(0,1.38,-0.22), glass, "GlassCabin")
    _box(root, Vector3(1.82,0.16,0.45), Vector3(0,1.13,-2.05), paint, "FrontBumper")
    _box(root, Vector3(1.9,0.18,0.42), Vector3(0,1.08,2.05), dark, "RearDiffuser")
    _box(root, Vector3(1.9,0.1,0.55), Vector3(0,1.65,1.55), paint, "RearSpoiler")
    var head := _mat(Color(0.78,0.9,1.0),0.18,0.3)
    head.emission_enabled = true
    head.emission = Color(0.55,0.75,1.0)
    var tail := _mat(Color(0.9,0.025,0.018),0.25)
    tail.emission_enabled = true
    tail.emission = Color(0.8,0.015,0.005)
    for side in [-1.0,1.0]:
        _box(root, Vector3(0.42,0.14,0.08), Vector3(side*0.62,0.88,-2.2), head, "LEDHeadlight")
        _box(root, Vector3(0.48,0.13,0.08), Vector3(side*0.62,0.83,2.2), tail, "RearLight")
        for axle in [-1.0,1.0]:
            var wheel := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = 0.47
            cyl.bottom_radius = 0.47
            cyl.height = 0.28
            wheel.mesh = cyl
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(side*1.0,0.47,axle*1.35)
            wheel.material_override = dark
            root.add_child(wheel)
            var rim := MeshInstance3D.new()
            var rim_mesh := CylinderMesh.new()
            rim_mesh.top_radius = 0.23
            rim_mesh.bottom_radius = 0.23
            rim_mesh.height = 0.295
            rim.mesh = rim_mesh
            rim.rotation_degrees.z = 90
            rim.position = wheel.position
            rim.material_override = chrome
            root.add_child(rim)
    return root

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0,5.2,9.5)
    camera.fov = 72
    add_child(camera)
    camera.current = true
    camera.look_at(Vector3(0,1,-12), Vector3.UP)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(24,22)
    hud.add_theme_font_size_override("font_size",28)
    hud.add_theme_color_override("font_color",Color.WHITE)
    layer.add_child(hud)
    var left := Button.new()
    left.text = "◀"
    left.position = Vector2(28,560)
    left.size = Vector2(120,110)
    left.add_theme_font_size_override("font_size",42)
    layer.add_child(left)
    left.button_down.connect(_press_left)
    left.button_up.connect(_release_left)
    var right := Button.new()
    right.text = "▶"
    right.position = Vector2(164,560)
    right.size = Vector2(120,110)
    right.add_theme_font_size_override("font_size",42)
    layer.add_child(right)
    right.button_down.connect(_press_right)
    right.button_up.connect(_release_right)
    result_panel = Label.new()
    result_panel.visible = false
    result_panel.position = Vector2(350,260)
    result_panel.size = Vector2(580,180)
    result_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_panel.add_theme_font_size_override("font_size",40)
    result_panel.add_theme_color_override("font_color",Color(1.0,0.85,0.25))
    layer.add_child(result_panel)

func _process(delta: float) -> void:
    if race_over:
        return
    elapsed += delta
    var keyboard := Input.get_axis("ui_left","ui_right")
    var direction := steer if abs(steer) > 0.01 else keyboard
    player.position.x = move_toward(player.position.x, clamp(player.position.x + direction * delta * 11.0, -7.0, 7.0), delta * 9.0)
    player.position.z -= player_speed * delta
    player.rotation.z = lerp(player.rotation.z, -direction * 0.10, delta * 5.0)
    for i in range(bots.size()):
        var data := bots[i]
        var car: Node3D = data["node"]
        var phase: float = data["phase"]
        var lane: float = data["lane"]
        car.position.x = lane + sin(elapsed*0.75 + phase) * 0.75
        car.position.z -= float(data["speed"]) * delta
        car.rotation.z = sin(elapsed*0.75 + phase) * 0.035
    camera.position = camera.position.lerp(Vector3(player.position.x*0.35,5.2,player.position.z+17.5),delta*3.0)
    camera.look_at(player.position + Vector3(0,0.9,-13),Vector3.UP)
    var place := 1
    for data in bots:
        var car: Node3D = data["node"]
        if car.position.z < player.position.z:
            place += 1
    hud.text = "TORQVANTA  |  SPEED  %03d km/h  |  POSITION  %d/8" % [int(player_speed*3.6),place]
    if player.position.z <= FINISH_Z:
        race_over = true
        result_panel.visible = true
        result_panel.text = "RACE FINISHED\nPOSITION  %d / 8" % place

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_tree().quit()

func _press_left() -> void:
    steer = -1.0

func _release_left() -> void:
    if steer < 0.0:
        steer = 0.0

func _press_right() -> void:
    steer = 1.0

func _release_right() -> void:
    if steer > 0.0:
        steer = 0.0


func _show_loading_screen() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 20
    add_child(layer)
    var background := ColorRect.new()
    background.color = Color(0.015, 0.025, 0.055, 1.0)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(background)

    var image_rect := TextureRect.new()
    image_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    image_rect.modulate.a = 0.0
    layer.add_child(image_rect)

    var title := Label.new()
    title.text = "TORQVANTA RACING"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.anchor_left = 0.1
    title.anchor_right = 0.9
    title.anchor_top = 0.76
    title.anchor_bottom = 0.84
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(title)

    var bar := ProgressBar.new()
    bar.anchor_left = 0.16
    bar.anchor_right = 0.84
    bar.anchor_top = 0.87
    bar.anchor_bottom = 0.91
    bar.min_value = 0
    bar.max_value = 100
    bar.value = 8
    bar.show_percentage = true
    layer.add_child(bar)

    var hint := Label.new()
    hint.text = "LOADING RACE WORLD..."
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.anchor_left = 0.1
    hint.anchor_right = 0.9
    hint.anchor_top = 0.92
    hint.anchor_bottom = 0.98
    hint.add_theme_font_size_override("font_size", 16)
    hint.add_theme_color_override("font_color", Color(0.72,0.82,0.95))
    layer.add_child(hint)

    var http := HTTPRequest.new()
    http.timeout = 25.0
    add_child(http)
    var image_url := "https://raw.githubusercontent.com/arezosaleh040-wq/WANDA/main/loading.png"
    var request_error := http.request(image_url)
    var response: Array = []
    if request_error == OK:
        var tween := create_tween()
        tween.tween_property(bar, "value", 82.0, 5.0)
        response = await http.request_completed
    if response.size() >= 4 and int(response[1]) == 200:
        var img := Image.new()
        if img.load_png_from_buffer(response[3]) == OK:
            image_rect.texture = ImageTexture.create_from_image(img)
            image_rect.modulate.a = 1.0
    bar.value = 100
    hint.text = "READY"
    await get_tree().create_timer(0.7).timeout
    var fade := create_tween()
    fade.set_parallel(true)
    fade.tween_property(background, "modulate:a", 0.0, 0.55)
    fade.tween_property(image_rect, "modulate:a", 0.0, 0.55)
    fade.tween_property(title, "modulate:a", 0.0, 0.55)
    fade.tween_property(bar, "modulate:a", 0.0, 0.55)
    fade.tween_property(hint, "modulate:a", 0.0, 0.55)
    await fade.finished
    http.queue_free()
    layer.queue_free()
