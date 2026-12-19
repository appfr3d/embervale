extends SceneTree
const Store=preload("res://sim/storage.gd")
const SLOT:="rotation_test"
const PATH:="user://"+SLOT

func _init()->void:
	var s:=Store.Sim.new(73,100,0,4)
	s.start_war(0,1)
	for tick in [100,200,300]:
		s.ticks=tick
		assert(Store.save(s,SLOT))
	assert(Store.load_slot(SLOT).ticks==300)
	var bytes:=FileAccess.get_file_as_bytes(PATH)
	var status:={}
	for cut in [0,3,bytes.size()/2,bytes.size()-1]:
		var f:=FileAccess.open(PATH,FileAccess.WRITE)
		f.store_buffer(bytes.slice(0,cut))
		f.close()
		assert(Store.load_slot(SLOT,status).ticks==200 and status.recovered)
	bytes[-1]^=1
	var bad:=FileAccess.open(PATH,FileAccess.WRITE)
	bad.store_buffer(bytes)
	bad.close()
	assert(Store.load_slot(SLOT).ticks==200)
	assert(Store.save(s,SLOT))
	assert(not Store.commit(PATH,{"version":9}))
	assert(Store.load_slot(SLOT).ticks==300)
	DirAccess.remove_absolute(PATH)
	assert(Store.exists(SLOT) and Store.load_slot(SLOT).ticks==200)
	DirAccess.remove_absolute(PATH+".bak")
	DirAccess.remove_absolute(PATH+".tmp")
	assert(Store.load_slot(SLOT)==null)
	print("RECOVERY ALL PASSED")
	quit()
