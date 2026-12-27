extends "res://scripts/view.gd"
func _draw():
	draw_texture_rect(FOREST,SCREEN,false)
	for mask in 4:
		pair=[mask,(mask+1)%4]
		for i in 8:
			elapsed=0.075*i
			combo=1 if i<4 else 3
			attacking=0.16*(1-(i%4)/3.0)
			stride_distance=i*17.0
			moving=i<4
			look=Vector2.RIGHT
			aim=Vector2.from_angle([0.0,0.0,0.0,0.0,-PI/2,PI/4,PI,3*PI/4][i])
			swing_dir=aim
			actor(mask,Vector2(162+i*136,158+mask*136),aim)
