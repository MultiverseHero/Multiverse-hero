extends SceneTree

func _initialize() -> void:
	var model: GDScript = load("res://claws.gd") as GDScript
	var c: RefCounted = model.new()
	for boss: bool in [false,true]:
		c.preset(boss)
		c.reset(5)
		assert(c.valid_build(c.ranks))
		c.hero=Vector2(200,165 if boss else 580)
		for frame: int in 1800:
			c.step(1.0/60,Vector2.ZERO)
			assert(c.fury<100 and c.extended<=1.501 and c.route.size()<=5)
		print("Boss preset ",boss," DPS ",(c.basic_total+c.skill_total)/30," rampages ",c.rampages)
		for label: String in c.ledger:
			print(label," ",c.ledger[label].hits)
		assert(c.rampages>=1 and c.ledger.has("Blade Dance") and c.ledger.has("Predator Leap"))
		if boss:
			assert(c.ledger.has("Evisceration") and c.ledger.has("Open Wounds"))
		else:
			assert(c.ledger.has("Blood Hunt") and c.ledger.has("Crimson Cyclone"))
		c.reset(5)
		c.hero=Vector2(200,165 if boss else 580)
		for frame: int in 200:
			c.step(1.0/60, Vector2.ZERO)
			if c.hunt==model.Hunt.DANCE:
				break
		assert(c.hunt==model.Hunt.DANCE)
		var start: int=c.swings
		c.hero=Vector2(200,380)
		for frame: int in 420:
			c.step(1.0/60, Vector2.ZERO)
		assert(c.swings==start and c.duration==0 and c.marks.is_empty())
		assert(c.ledger["Blade Dance"].hits>=8)
		if boss:
			assert(c.ledger["Blade Dance"].hits==8)
		else:
			assert(c.spin_ticks==10 and c.spin_left==0)
		c.hero=Vector2(200,580 if boss else 165)
		for frame: int in 40:
			c.step(1.0/60,Vector2.ZERO)
		assert(c.leap_buff>0)
	c.reset(5)
	c.gain(99)
	assert(c.rampage==0)
	c.gain(1)
	assert(c.rampage==4)
	for j: int in 40:
		c.hit(c.enemies[0],0.1,&"",true,1,"Test",1.0)
	assert(is_equal_approx(c.rampage,5.5))
	for frame: int in 335:
		c.step(1.0/60,Vector2.ZERO)
	assert(c.rampage==0 and c.fury==0)
	print("PASS")
	quit()
