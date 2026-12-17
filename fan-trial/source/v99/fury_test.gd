extends SceneTree
func _initialize() -> void:
	var g: RefCounted = load("res://claws.gd").new()
	g.preset(true)
	g.reset(5)
	g.hero = Vector2(200,160)
	for i: int in 120:
		g.step(1.0/60.0,Vector2.ZERO)
		if g.fury_time>=0:
			break
	assert(g.fury_time>=0)
	var swings: int = g.swings
	g.hero = Vector2(200,380)
	for i: int in 420:
		g.step(1.0/60.0,Vector2.ZERO)
	assert(g.swings==swings and g.route.is_empty())
	assert(g.ledger["Frenzy"].hits==4 and g.ledger["Rend"].hits==1 and g.ledger["Crosscut"].hits==1)
	assert(g.enemies[0].bleed_left==0 and g.enemies[0].venom==0)
	g.preset(false)
	g.reset(5)
	g.hero=Vector2(200,600)
	for i: int in 150:
		g.step(1.0/60.0,Vector2.ZERO)
	assert(g.ledger["Frenzy"].hits>4 and g.enemies[0].last_damage==0)
	print("PASS")
	quit()
