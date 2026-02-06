shader_type canvas_item;

uniform float phase : hint_range(0.0, 100.0) = 0.0;
uniform float dash_scale : hint_range(1.0, 20.0) = 8.0;

void fragment() {
	float offset_uv = UV.x * dash_scale + phase;
	float dash = step(0.5, fract(offset_uv));
	COLOR = vec4(COLOR.rgb, COLOR.a * dash);
}
