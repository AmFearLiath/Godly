shader_type canvas_item;
// Dunkler Verlauf hinter den Untertiteln, damit sie vor jedem Himmel lesbar bleiben.
void fragment() { COLOR = vec4(0.02, 0.02, 0.05, 0.72 * smoothstep(0.0, 0.85, UV.y)); }
