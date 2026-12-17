extends SceneTree
func _initialize() -> void:
	var model: GDScript=load("res://claws.gd") as GDScript
	var c: RefCounted=model.new()
	for mode: int in 3:
		c.preset(mode==1)
		if mode==2:
			c.ranks[5]=0
			c.ranks[10]=0
			c.ranks[8]=10
			c.ranks[19]=10
			c.paths.assign([0,16,8])
		assert(c.valid_build(c.ranks))
		for y: int in [580,165]:
			c.reset(5)
			c.hero=Vector2(200,y)
			for frame: int in 1800:
				c.step(1.0/60,Vector2.ZERO)
			print(mode," y ",y," dps ",(c.basic_total+c.skill_total)/30)
			if mode==2:
				for skill: String in ["Blade Dance","Crimson Cyclone","Evisceration"]:
					assert(c.ledger.has(skill))
	for mask: int in 32:
		c.paths.assign([mask,mask,mask])
		c.reset(5)
		c.hero=Vector2(200,580)
		for frame: int in 600:
			c.step(1.0/60,Vector2.ZERO)
		assert(c.rampages>0)
	print("PASS")
	quit()
