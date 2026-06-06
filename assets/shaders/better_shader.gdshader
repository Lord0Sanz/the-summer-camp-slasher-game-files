shader_type spatial;
render_mode blend_mix, cull_disabled;

// Texture uniforms
uniform sampler2D albedo_texture;
uniform sampler2D alpha_texture;
uniform sampler2D normal_texture;

// Material properties
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;

// Alpha settings
uniform bool use_alpha_texture = false;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.5;
uniform bool use_alpha_blend = false;

void fragment() {
	// Get albedo from texture
	vec4 albedo_tex_color = texture(albedo_texture, UV);
	vec4 final_albedo = albedo_tex_color * albedo_color;
	
	// Handle alpha from texture or material
	float alpha_value = 1.0;
	
	if (use_alpha_texture) {
		// Use alpha from alpha texture (red channel)
		alpha_value = texture(alpha_texture, UV).r;
	} else {
		// Use alpha from albedo texture
		alpha_value = final_albedo.a;
	}
	
	// Apply alpha
	final_albedo.a = alpha_value;
	ALBEDO = final_albedo.rgb;
	ALPHA = alpha_value;
	
	// Handle alpha scissor and blend modes
	if (use_alpha_blend) {
		// For transparent blending
		ALPHA = alpha_value;
	} else {
		// For alpha scissor (cutout)
		if (alpha_value < alpha_scissor_threshold) {
			discard;
		}
	}
	
	// Set metallic and roughness
	METALLIC = metallic;
	ROUGHNESS = roughness;
	
	// Handle normal map - removed null check since it causes errors
	vec3 normal_map = texture(normal_texture, UV).rgb;
	normal_map = normal_map * 2.0 - 1.0;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = 1.0;
}