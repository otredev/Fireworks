shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D src : filter_linear, repeat_disable;
void fragment() {
	vec2 p = 1.0 / vec2(textureSize(src, 0));
	vec3 c = texture(src, UV).rgb * 4.0;
	c += texture(src, UV + p * vec2(-1.0, -1.0)).rgb * 2.0;
	c += texture(src, UV + p * vec2(1.0, -1.0)).rgb * 2.0;
	c += texture(src, UV + p * vec2(-1.0, 1.0)).rgb * 2.0;
	c += texture(src, UV + p * vec2(1.0, 1.0)).rgb * 2.0;
	c += texture(src, UV + p * vec2(2.0, 0.0)).rgb + texture(src, UV + p * vec2(-2.0, 0.0)).rgb;
	c += texture(src, UV + p * vec2(0.0, 2.0)).rgb + texture(src, UV + p * vec2(0.0, -2.0)).rgb;
	COLOR = vec4(c / 16.0, 1.0);
}
