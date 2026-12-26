extends SceneTree
## Extrae del paquete original solo el esqueleto y los clips que usa la Viuda.
## Uso: godot --headless -s tools/bake_widow.gd   -> assets/anim/widow_rig.scn
const PACK := "res://dark-fantasy-witch-free-witch/BentoPack_Witch_Free/10_Witch/Character/Witch/FBX/Animations/"
const CLIPS := {
	"idle":["Idle/A_Witch_km_idle_breathe",true], "look":["Idle/A_Witch_km_idle_look_around",true],
	"stride":["Locomotion/A_Witch_km_crouch_fwd_inplace",true], "walk":["Locomotion/A_Witch_km_combat_walk_fwd_inplace",true],
	"run":["Locomotion/A_Witch_km_run_forward_inplace",true], "point":["Emotes/A_Witch_km_point_forward",false],
	"curse":["Combat_Magic/A_Witch_km_curse_point",false], "search":["Interaction/A_Witch_km_search_ground",true],
	"grab":["Combat_Attack/A_Witch_km_cast_push_two_hands",false], "slam":["Combat_Attack/A_Witch_km_attack_overhead",false]}
const SKIP := ["lid_","brow_","kilt_","mouth_","_twist_","weapon_"]
func _read(f: String) -> Node:
	var d := FBXDocument.new(); var st := FBXState.new(); var e := d.append_from_file(ProjectSettings.globalize_path(PACK + f + ".fbx"), st)
	if e != OK: push_error("no se pudo leer " + f); return null
	return d.generate_scene(st)
func _init() -> void:
	var rig: Node3D; var lib := AnimationLibrary.new()
	for k in CLIPS:
		var n := _read(CLIPS[k][0]); if n == null: quit(1); return
		var ap: AnimationPlayer = n.find_children("*","AnimationPlayer",true,false)[0]; var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		for t in range(a.get_track_count()-1, -1, -1):
			var b := str(a.track_get_path(t)).get_slice(":",1); var drop := b == "root" and a.track_get_type(t) == Animation.TYPE_POSITION_3D or a.track_get_type(t) == Animation.TYPE_SCALE_3D
			for s in SKIP: drop = drop or s in b
			if drop: a.remove_track(t)
			else: a.track_set_path(t, NodePath("Armature/Skeleton3D:" + b))
		a.loop_mode = Animation.LOOP_LINEAR if CLIPS[k][1] else Animation.LOOP_NONE; a.optimize(.002,.002,3); lib.add_animation(k, a)
		if rig == null:
			rig = Node3D.new(); rig.name = "Rig"; var sk: Skeleton3D = n.find_children("*","Skeleton3D",true,false)[0]; var ar := Node3D.new(); ar.name = "Armature"; ar.transform = sk.get_parent().transform; rig.add_child(ar); ar.owner = rig
			sk.owner = null; sk.get_parent().remove_child(sk)
			for c in sk.get_children(): c.free()
			ar.add_child(sk); sk.name = "Skeleton3D"; sk.owner = rig; sk.reset_bone_poses()
		n.free()
	var p := AnimationPlayer.new(); p.name = "Anim"; rig.add_child(p); p.owner = rig; p.add_animation_library("", lib)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/anim")); var ps := PackedScene.new(); ps.pack(rig)
	print("guardado: ", ResourceSaver.save(ps, "res://assets/anim/widow_rig.scn", ResourceSaver.FLAG_COMPRESS)); quit()
