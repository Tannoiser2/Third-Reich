extends SceneTree
## Prova dei gesti con le dita sulla vista 3D: la rotazione segue le dita, due dita che salgono
## inclinano la vista, staccando un dito la vista non salta, un dito sposta, il pizzico ingrandisce.
## godot --headless --path . -s tests/prova_tocco.gd

var errori := 0
var passate := 0

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if ok:
		passate += 1
	else:
		errori += 1

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	invia(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		invia(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo)
func gira_due(c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			invia(e)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func prova_3d(c3: Vector2, terra: Vector3) -> void:
	# (a) rotazione: due dita girano in senso orario, un punto della mappa gira in senso orario attorno al centro
	var s0 := proietta(terra)
	var a3 := c3 + Vector2(-150, 0)
	var b3 := c3 + Vector2(150, 0)
	tocca(0, a3, true)
	tocca(1, b3, true)
	gira_due(c3, a3, b3, 20)
	var s1 := proietta(terra)
	var giro := (s0 - c3).angle_to(s1 - c3)
	controlla(giro > 0.05, "3D: la mappa gira nello stesso verso delle dita (%.1f gradi)" % rad_to_deg(giro))
	# (b) stacco un dito e trascino l'altro: la vista non cambia
	tocca(0, ruota_intorno(c3, a3, 20), false)
	var prima := camera().global_transform
	b3 = ruota_intorno(c3, b3, 20)
	trascina(1, b3, b3 + Vector2(-90, 120))
	await process_frame
	controlla(camera().global_transform.origin.distance_to(prima.origin) < 0.001 and camera().global_transform.basis.is_equal_approx(prima.basis), "3D: staccando un dito la vista non salta")
	tocca(1, b3 + Vector2(-90, 120), false)
	# (c) un dito solo sposta
	prima = camera().global_transform
	tocca(0, c3, true)
	trascina(0, c3, c3 + Vector2(120, -80))
	tocca(0, c3 + Vector2(120, -80), false)
	await process_frame
	controlla(camera().global_transform.origin.distance_to(prima.origin) > 0.05, "3D: un dito sposta la vista")
	# (d) pizzico: le dita si allontanano, la camera si avvicina
	var d0 := distanza()
	tocca(0, c3 + Vector2(-100, 0), true)
	tocca(1, c3 + Vector2(100, 0), true)
	trascina(0, c3 + Vector2(-100, 0), c3 + Vector2(-160, 0))
	tocca(0, c3 + Vector2(-160, 0), false)
	tocca(1, c3 + Vector2(100, 0), false)
	controlla(distanza() < d0 * 0.9, "3D: il pizzico ingrandisce (distanza %.2f -> %.2f)" % [d0, distanza()])
	# (e) due dita che salgono insieme: cambia l'inclinazione
	var p_prima := inclinazione()
	tocca(0, c3 + Vector2(-120, 100), true)
	tocca(1, c3 + Vector2(120, 100), true)
	trascina(0, c3 + Vector2(-120, 100), c3 + Vector2(-120, 20))
	trascina(1, c3 + Vector2(120, 100), c3 + Vector2(120, 20))
	tocca(0, c3 + Vector2(-120, 20), false)
	tocca(1, c3 + Vector2(120, 20), false)
	controlla(absf(inclinazione() - p_prima) > 0.1, "3D: due dita che salgono insieme inclinano la vista (%.2f -> %.2f)" % [p_prima, inclinazione()])

func fine() -> void:
	print("PROVA TOCCO: ", ("tutto a posto (%d verifiche)" % passate) if errori == 0 else ("%d errori, %d verifiche passate" % [errori, passate]))
	quit(1 if errori > 0 else 0)

# ---------------------------------------------------------------- adattamento a Third Reich (Vista3D, angoli in gradi)
var v: Vista3D
var cliccati := []

func invia(e: InputEvent) -> void:
	v._unhandled_input(e)

func proietta(p: Vector3) -> Vector2:
	v._aggiorna_camera()
	return v.cam.unproject_position(p)

func camera() -> Camera3D:
	v._aggiorna_camera()
	return v.cam

func distanza() -> float:
	return v.distanza

## in radianti, come le altre viste
func inclinazione() -> float:
	return deg_to_rad(v.beccheggio)

func _initialize() -> void:
	root.size = Vector2i(1200, 800)
	var D := Dati.new()
	D.carica()
	v = Vista3D.new()
	root.add_child(v)
	v.prepara(D, "advanced")
	for i in 3:
		await process_frame
	v.bersaglio = Vector3.ZERO
	v.distanza = 30.0
	v._aggiorna_camera()
	await prova_3d(proietta(v.bersaglio), v.bersaglio + Vector3(3.0, 0, 1.2))
	# tocco breve su un esagono
	v.esagono_cliccato.connect(func(id): cliccati.append(id))
	v._aggiorna_camera()
	var p := proietta(v.bersaglio)
	tocca(0, p, true)
	tocca(0, p, false)
	controlla(cliccati.size() == 1, "3D: il tocco breve seleziona l'esagono (%s)" % str(cliccati))
	fine()
