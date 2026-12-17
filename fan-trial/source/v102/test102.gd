extends SceneTree
func _initialize() -> void:
	var model: GDScript=load("res://claws.gd") as GDScript
	var c: RefCounted=model.new()
	c.preset(false)
	c.reset(5)
	c.hero=Vector2(200,580)
	for frame: int in 300:
		c.step(1.0/60,Vector2.ZERO)
		if c.spin_left>0:
			break
	print(c.spin_center)
	assert(c.spin_center==Vector2(200,650))
	c.hero=Vector2(200,380)
	for frame: int in 160:
		c.step(1.0/60,Vector2.ZERO)
	print(c.ledger["Crimson Cyclone"].hits)
	assert(c.ledger["Crimson Cyclone"].hits==120)
	c.reset(5)
	c.hero=Vector2(200,380)
	c.spin_center=Vector2(200,650)
	c.spin_left=2.5
	for i: int in c.enemies.size():
		c.enemies[i].position=c.spin_center+Vector2([0,98,99][mini(2,i)],0)
	for frame: int in 155:
		c.step(1.0/60,Vector2.ZERO)
	assert(c.ledger["Crimson Cyclone"].hits==20)
	assert(c.enemies[0].bleed_left>0 and c.enemies[1].bleed_left>0 and c.enemies[2].bleed_left==0)
	c.preset(true)
	c.reset(5)
	c.hero=Vector2(200,165)
	for frame: int in 1800:
		c.step(1.0/60,Vector2.ZERO)
	var amount: float=c.ledger["Bleed"].total
	print("Bleed DPS ",amount/30," share ",100*amount/(c.basic_total+c.skill_total))
	c.hero=Vector2(200,380)
	for frame: int in 420:
		c.step(1.0/60,Vector2.ZERO)
	assert(c.ledger["Bleed"].total>amount and c.wounds.is_empty())
	print("PASS")
	quit()
