extends RefCounted
## Shared procedural mesh primitives. All geometry and materials are generated at runtime.

static func material(color: Color, roughness: float = 0.75, metal: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metal
    return mat

static func instance(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = mat
    node.position = pos
    parent.add_child(node)
    return node

static func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return instance(parent, mesh, pos, mat)

static func rounded(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 12
    mesh.rings = 6
    var item := instance(parent, mesh, pos, mat)
    item.scale = size
    return item

static func cylinder(parent: Node3D, pos: Vector3, radius: float, length: float, mat: Material, axis: Vector3 = Vector3.UP, radius2: float = -1.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius if radius2 < 0 else radius2
    mesh.height = length
    mesh.radial_segments = 16
    mesh.rings = 1
    var item := instance(parent, mesh, pos, mat)
    item.quaternion = Quaternion(Vector3.UP, axis.normalized())
    return item

static func bevel(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, edge: float = 0.015) -> MeshInstance3D:
    # Chamfered octagonal cross section extruded along Z, with UVs and flat normals.
    var h := size * 0.5
    var b := minf(edge, minf(h.x, h.y) * 0.8)
    var p := PackedVector2Array([
        Vector2(-h.x+b,-h.y), Vector2(h.x-b,-h.y), Vector2(h.x,-h.y+b),
        Vector2(h.x,h.y-b), Vector2(h.x-b,h.y), Vector2(-h.x+b,h.y),
        Vector2(-h.x,h.y-b), Vector2(-h.x,-h.y+b)
    ])
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_smooth_group(-1)
    for i in range(8):
        var j := (i+1)%8
        var a := Vector3(p[i].x,p[i].y,-h.z)
        var c := Vector3(p[j].x,p[j].y,-h.z)
        var d := Vector3(p[j].x,p[j].y,h.z)
        var e := Vector3(p[i].x,p[i].y,h.z)
        _tri(st,a,d,c)
        _tri(st,a,e,d)
        _tri(st,Vector3(0,0,-h.z),a,c)
        _tri(st,Vector3(0,0,h.z),d,e)
    st.generate_normals()
    var mesh := st.commit()
    return instance(parent,mesh,pos,mat)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    st.set_uv(Vector2(0,0))
    st.add_vertex(a)
    st.set_uv(Vector2(1,1))
    st.add_vertex(b)
    st.set_uv(Vector2(1,0))
    st.add_vertex(c)
