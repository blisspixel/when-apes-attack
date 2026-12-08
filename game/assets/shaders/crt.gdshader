shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform bool enabled = true;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.16;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float chroma_offset : hint_range(0.0, 0.006) = 0.0012;

void fragment() {
	if (!enabled) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = SCREEN_UV;
		// Subtle chromatic aberration near edges for arcade CRT vibe
		vec2 centered = uv - vec2(0.5);
		float dist = length(centered);
		vec2 off = centered * chroma_offset * (1.0 + dist * 2.0);
		float r = texture(screen_texture, uv + off).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, uv - off).b;
		vec3 col = vec3(r, g, b);

		// Crisp scanlines
		float scan = sin(uv.y * 540.0 * 3.14159265) * 0.5 + 0.5;
		col *= 1.0 - scanline_strength * (1.0 - scan);

		// Vignette
		float vig = smoothstep(0.45, 0.92, dist);
		col *= 1.0 - vig * vignette_strength;

		COLOR = vec4(col, 1.0);
	}
}
