shader_type canvas_item;

uniform float drive : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D flow_noise : repeat_enable;
uniform float flow_speed : hint_range(0.0, 3.0) = 0.55;
uniform float wobble : hint_range(0.0, 0.2) = 0.03;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(TIME * 2.2 + UV.y * 8.0) * wobble * UV.y;
	vec4 shape = texture(TEXTURE, uv);

	float rush = flow_speed * (0.5 + UV.y);
	vec2 nuv1 = vec2(UV.x * 2.0, UV.y * 3.0 - TIME * rush);
	vec2 nuv2 = vec2(UV.x * 4.0 + 0.37, UV.y * 6.0 - TIME * rush * 1.7);
	float n1 = texture(flow_noise, nuv1).r;
	float n2 = texture(flow_noise, nuv2).r;
	float flow = n1 * 0.65 + n2 * 0.35;

	float churn = smoothstep(0.32, 0.78, flow);
	vec3 col = shape.rgb * (0.7 + 0.55 * churn);
	float alpha = shape.a * (0.5 + 0.5 * churn);

	float tail = 1.0 - smoothstep(0.7, 1.0, UV.y);
	COLOR = vec4(col, alpha * drive * tail * 0.9);
}
