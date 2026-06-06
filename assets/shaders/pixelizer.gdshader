shader_type canvas_item;

uniform int pixel_size : hint_range(1, 512) = 150;

void fragment() {
	// Get the texture from the TextureRect
	vec2 uv = UV;
	
	// Pixelate the UV coordinates
	vec2 pixelated_uv = floor(uv * float(pixel_size)) / float(pixel_size);
	
	// Sample the texture at pixelated coordinates
	COLOR = texture(TEXTURE, pixelated_uv);
}