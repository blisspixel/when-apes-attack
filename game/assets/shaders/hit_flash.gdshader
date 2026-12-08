shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(0.2, 1.0, 0.1, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.1) {
		discard;
	}
	// Preserve dark MS-Paint outlines when tinting
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 base_col = (lum < 0.08) ? tex.rgb : (tex.rgb * tint_color.rgb);
	vec3 final_col = mix(base_col, flash_color.rgb, flash_amount);
	final_col += glow_color.rgb * outline_glow * 0.35;
	COLOR = vec4(final_col, tex.a * COLOR.a);
}
