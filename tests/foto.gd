extends SceneTree
## Screenshot dell'interfaccia: xvfb-run godot --path . -s res://tests/foto.gd -- <modo> [passi]
var main
func _initialize():
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func shot(nome: String):
	for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/shot_%s.png" % nome)
	print("shot ", nome)
func _run():
	var args := OS.get_cmdline_user_args()
	var modo: String = args[0] if args.size() > 0 else "menu"
	await shot("menu")
	if modo == "menu":
		quit(); return
	main.modo = "advanced"
	main._nuova_partita({"asse": true, "alleati": false})
	await shot("inizio")
	var passi := int(args[1]) if args.size() > 1 else 0
	if modo == "avanti":
		# l'IA gioca anche per l'Asse per qualche passo
		main.umani = {"asse": false, "alleati": false}
		main.velocita = 0.0
		var k := 0
		while k < passi and not main.m.finita():
			main._passo_ia(main.m.richiesta())
			k += 1
		main.umani = {"asse": true, "alleati": false}
		main.vista.aggiorna(main.m.s, false)
		main._aggiorna()
		await shot("avanti")
		if args.size() > 2:
			main.vista.bersaglio = main.vista.mondo(args[2])
			main.vista.distanza = 8
			main.vista.beccheggio = 60
			main._sopra_esagono(args[2])
			await shot("avanti_vicino")
			print(main._testo_esagono(args[2]))
	if modo == "attacco":
		# vai al combattimento della Germania e prepara un attacco
		main.m.applica({"t": "fine"})
		main.m.applica({"t": "opz", "p": "GER", "o": "off"})
		main.m.applica({"t": "opz", "p": "ITA", "o": "pas"})
		main.m.applica({"t": "fine"})
		var bers: Array = main._bersagli(false)
		if bers.size() > 0:
			main._prepara_attacco(bers[0], false)
			main.vista.centra_su(bers[0])
			main.vista.distanza = 12
		main._aggiorna()
		await shot("attacco")
	if modo == "mov":
		# fase di movimento della Germania con un'unità selezionata
		main.m.applica({"t": "fine"})
		main.m.applica({"t": "opz", "p": "GER", "o": "off"})
		main.m.applica({"t": "opz", "p": "ITA", "o": "pas"})
		main._aggiorna()
		await shot("mov")
		for uid in main.m.s["u"]:
			if main.m.s["u"][uid]["n"] == "GER" and main.m.puo_muovere(uid):
				main._clic_esagono(main.m.s["u"][uid]["h"])
				break
		await shot("mov2")
	if modo == "frecce":
		# l'IA gioca per entrambi fino a un turno con combattimenti e sbarchi, poi si guarda la mappa
		if args.size() > 5:
			main.m = Motore.new(main.D)
			main.m.nuova(args[6] if args.size() > 6 else "advanced", int(args[5]))
			main._avvia()
		main.umani = {"asse": false, "alleati": false}
		main.velocita = 0.0
		var k := 0
		var obiettivo := args[1] if args.size() > 1 else "Estate 1942"
		while not main.m.finita() and k < 20000:
			var r: Dictionary = main.m.richiesta()
			if main.m.data_testo() == obiettivo and main.m.s["fase"] == "costruzione" and main.m.s["lato"] == (args[2] if args.size() > 2 else "asse"):
				break
			main._passo_ia(r)
			k += 1
		main.vista.centra_su(args[3] if args.size() > 3 else "N36")
		main.vista.distanza = float(args[4]) if args.size() > 4 else 16.0
		main._aggiorna()
		await shot("frecce")
	if modo == "tabella":
		main.m.applica({"t": "fine"})
		main.m.applica({"t": "opz", "p": "GER", "o": "off"})
		main.m.applica({"t": "opz", "p": "ITA", "o": "pas"})
		main.m.applica({"t": "fine"})
		var bers: Array = main._bersagli(false)
		main.vista.centra_su(bers[0])
		main.vista.distanza = 12
		main._prepara_attacco(bers[0], false)
		main._aggiorna()
		await main._decidi({"t": "attacca", "h": main.attacco["h"], "u": main.attacco["u"], "av": main.attacco.get("av", [])})
		print("tabella visibile=", main.tabella.visible, " toast=", main.toast.visible, " figli=", main.tabella.get_child_count(), " mostra=", main.mostra_tabelle, " vel=", main.velocita)
		for i in 12: await process_frame
		print("dopo: tabella visibile=", main.tabella.visible, " rect=", main.tabella.get_global_rect(), " vis_tree=", main.tabella.is_visible_in_tree(), " mod=", main.tabella.modulate, " off=", main.tabella.offset_top, ",", main.tabella.offset_bottom, " anch=", main.tabella.anchor_top, " par=", main.tabella.get_parent().get_global_rect(), " min=", main.tabella.get_combined_minimum_size())
		root.get_viewport().get_texture().get_image().save_png("/tmp/shot_tabella.png")
		print("shot tabella")
	if modo == "tiro":
		main._tabella_tiro({"tipo": "diplomazia", "dadi": [5, 4], "mod": 2, "esito": "nessun effetto", "paese": "TUR", "soglia": 13, "asse": true, "alleati": true})
		for i in 14: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/shot_tiro.png")
		print("shot tiro")
	if modo == "regole":
		main._mostra_regole()
		await shot("regole")
	if modo == "prova":
		for n in ["JUG", "HUN", "RUM", "BUL", "FIN", "SWE", "TUR", "SPA"]:
			main.m._nuova_unita(n, "fan", 2 if n != "BUL" else 1, 3, ["L29", "L30", "M29", "M30", "N29", "N30", "O29", "O30"][["JUG", "HUN", "RUM", "BUL", "FIN", "SWE", "TUR", "SPA"].find(n)])
		main.vista.aggiorna(main.m.s, false)
		main.vista.bersaglio = main.vista.mondo("M30")
		main.vista.distanza = 9
		await shot("prova")
	if modo == "vicino":
		main.vista.bersaglio = main.vista.mondo("M33")
		main.vista.distanza = 9
		main.vista.beccheggio = 48
		main._seleziona_info("M32")
		main._clic_esagono("L32")
		await shot("vicino")
	quit()
