shader_type canvas_item;
// Stylised sky: vertical gradient and a sun with banded cartoon halo.
// Clouds are separate vector shapes (CloudLayer) so they match the art style.

uniform vec4 top_color : source_color = vec4(0.33, 0.64, 0.86, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.99, 0.9, 0.7, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.93, 0.7, 1.0);
uniform vec2 sun_uv = vec2(0.76, 0.2);
uniform float aspect = 1.78;

void fragment() {
	vec2 uv = UV;
	float t = smoothstep(0.3, 0.72, uv.y);
	vec3 col = mix(top_color.rgb, horizon_color.rgb, pow(t, 1.6));

	// Sun with layered halo rings (cartoon banding).
	vec2 d = (uv - sun_uv) * vec2(aspect, 1.0);
	float dist = length(d);
	float halo = 0.3 * exp(-dist * 5.0) + 0.16 * step(dist, 0.085) + 0.14 * step(dist, 0.062);
	col = mix(col, sun_color.rgb, clamp(halo, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.98, 0.9), smoothstep(0.044, 0.041, dist));


	COLOR = vec4(col, 1.0);
}
