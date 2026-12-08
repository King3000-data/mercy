extends "res://tests/test_case.gd"
## v0.3 lead review: every crucifix accurate (carved corpus, 3 nails, titulus, no crown of thorns), clear
## of trees; no overhead dressing that floats into the top of the frame.

const CR := preload("res://scripts/world/crucifix.gd")
const D := preload("res://scripts/world/style_dressing.gd")
const L := preload("res://scripts/level/slice_level.gd")


func test_wayside_crucifix_has_carved_corpus_three_nails_and_titulus() -> void:
	var host := Node3D.new()
	add_child(host)
	var w: Node3D = CR.wayside(host, 3.2)
	host.add_child(w)
	var corpus := w.find_child("Corpus", true, false) as Node3D
	check(corpus != null, "wayside cross carries a corpus")
	var b := CR.bake(host)
	check(not b.is_empty(), "corpus bakes from the CC0 base body")
	check((b.body as ArrayMesh).get_surface_count() > 0 and (b.cloth as ArrayMesh).get_surface_count() > 0, "body and perizoma meshes")
	var iron := 0
	for mi in corpus.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh is CylinderMesh:
			iron += 1
	eq(iron, 3, "three nails (feet crossed on one nail)")
	var lb := w.find_children("*", "Label3D", true, false)
	check(lb.size() == 1 and (lb[0] as Label3D).text.replace("·", "") == "INRI", "titulus reads I.N.R.I.")
	# head fallen to His right (-x) and below the hands' line; feet below; arms span the beam
	check(b.span > 0.9, "arms outstretched along the beam (span %.2f)" % b.span)
	check(b.foot < -0.9, "feet hang well below the beam")
	host.queue_free()


func test_hero_trees_stand_clear_of_wayside_crucifixes() -> void:
	for s in L.SHRINES:
		for t in D.HERO_TREES:
			check(absf(float(t[0]) - float(s.u)) >= 4.0, "hero oak at u %.1f clear of crucifix at u %.1f" % [t[0], s.u])
