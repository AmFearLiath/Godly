shader_type spatial;
// Schattenwurf eines Fellkörpers: das nackte Netz, leicht nach innen gezogen. Läge es im Fell, würde es die Haare selbst verschatten.
render_mode cull_back, unshaded;
void vertex() { VERTEX -= NORMAL * 0.035; }
void fragment() { ALBEDO = vec3(0.0); }
