shader_type canvas_item;
// Vertex wind for procedurally drawn foliage. Vertices are displaced
// proportional to their height above the node origin, so trunks stay rooted.
// Phase is derived from world position: no per-instance scripting needed.

uniform float strength = 7.0;
uniform float speed = 1.2;
uniform float reference_height = 320.0;

void vertex() {
	float h = clamp(-VERTEX.y / reference_height, 0.0, 1.6);
	float phase = MODEL_MATRIX[3].x * 0.011 + MODEL_MATRIX[3].y * 0.007;
	float t = TIME * speed + phase;
	float gust = 0.65 + 0.35 * sin(TIME * 0.31 + phase * 0.5);
	float sway = (sin(t) * 0.7 + sin(t * 2.37 + 1.3) * 0.3) * gust;
	// Slight extra flutter on the crown edges.
	float flutter = sin(TIME * 4.1 + VERTEX.x * 0.08 + VERTEX.y * 0.05) * 0.9 * h;
	VERTEX.x += sway * strength * h * h + flutter;
	VERTEX.y += abs(sway) * strength * 0.12 * h;
}
