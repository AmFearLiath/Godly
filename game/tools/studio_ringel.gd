extends RefCounted
## sh tools/bild.sh studio ringel body=ringel pose=front|face|walk|hold|forms|far


static func build(root: Node3D) -> Array:
	OmgGenome.load_table()
	var g := OmgGenome.wild(OmgRng.new(7))
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(90,90)
	plane.material_override = StandardMaterial3D.new()
	plane.material_override.albedo_color = Color("7a8771")
	root.add_child(plane)
	var shot: String = Omg.args.get("pose","front")
	var all := 4 if shot=="forms" else (2 if shot=="far" else 1)
	var look := Vector3(.35,1.66,.33)
	var camera := Vector3(4.08,2.1,-6.84)
	if shot=="face":
		camera = Vector3(-.84,2.66,-3.84)
		look = Vector3(0,2.47,-.39)
	if shot in ["hold","walk"]:
		camera = Vector3(7.13,2.62,-4.69)
	if shot=="forms":
		camera = Vector3(0,6.,-62.)
		root.cam.fov = 11.46
	if shot=="far":
		camera = Vector3(0,22.,-300.)
		root.cam.fov = 2.
	for i in all:
		var n := OmgPuppet.new() if i==0 and shot=="far" else OmgPuppetRingel.new()
		root.add_child(n)
		n.ground = func(_x,_z): return .0
		n.setup(g)
		n.position.x = ((all-1)*.5-i)*5.03
		if all>1: n.rotation.y = -.63
		if shot=="forms": n.build([.0,1.,-1.,.0][i],float(i==3))
		if shot=="walk": n.speed = 2.85
		if shot=="hold": n.acting.radius = .21
		n.joy = .44
		n._expression.seed = 7
		n.detail(camera.distance_to(n.position))
		n.plant_feet()
		for j in 59:
			n.position.z -= n.speed/60.
			n._process(1./60.)
		if shot=="walk":
			camera.z += n.position.z
			look.z += n.position.z
		if shot=="hold":
			var apple := MeshInstance3D.new()
			apple.mesh = SphereMesh.new()
			apple.mesh.radius = .21
			apple.mesh.height = .39
			apple.material_override = StandardMaterial3D.new()
			apple.material_override.albedo_color = Color("cb3214")
			root.add_child(apple)
			apple.position = n.carry
		n.set_process(false)
	return [[func(): pass,camera,look]]
