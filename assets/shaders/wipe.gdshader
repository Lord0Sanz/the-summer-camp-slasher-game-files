shader_type canvas_item;

// === CONTROLS ===
uniform float drip_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_scale : hint_range(0.0, 5.0) = 1.0;
uniform vec4 blood_color : source_color = vec4(0.55, 0.04, 0.04, 1.0);
uniform vec4 blood_dark : source_color = vec4(0.25, 0.02, 0.02, 1.0);
uniform float drip_count : hint_range(1.0, 20.0) = 12.0;
uniform float edge_thickness : hint_range(0.01, 0.25) = 0.08;

// === UTILS ===

float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// Smooth noise for organic shapes
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash2(i);
    float b = hash2(i + vec2(1.0, 0.0));
    float c = hash2(i + vec2(0.0, 1.0));
    float d = hash2(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Teardrop / bulb SDF — rounded top, pointy bottom
// center = tip position, bulb_y = y offset upward to center of bulb
float teardrop_sdf(vec2 uv, vec2 tip, float radius, float stretch) {
    vec2 p = uv - tip;
    // Flip so tip is at bottom
    p.y = -p.y;
    float r = length(p);
    // Angle blend: round at top, tapered at bottom
    float angle = atan(p.x, p.y); // 0 = pointing up
    float taper = 1.0 - smoothstep(0.0, 1.0, p.y / (radius * stretch)) * 0.6;
    float shaped_r = radius * taper;
    return r - shaped_r;
}

// === LAYERS ===

// Layer 1: Static blood coverage crawling down from top
// Uses a noise-warped threshold to create irregular lower edge
float coverage_layer(vec2 uv, float amount, float t) {
    // How far down the screen blood has reached
    float reach = mix(-0.1, 1.1, amount);

    // Wavy, organic bottom edge of coverage
    float wave = 0.0;
    wave += sin(uv.x * 8.0 + t * 0.3) * 0.03;
    wave += sin(uv.x * 17.5 - t * 0.5) * 0.015;
    wave += noise(vec2(uv.x * 6.0, t * 0.2)) * 0.04;

    float edge = reach + wave;
    float coverage = smoothstep(edge + 0.04, edge - 0.01, uv.y);

    // Subtle vertical streaks within covered area
    float streaks = noise(vec2(uv.x * 12.0, uv.y * 3.0 + t * 0.1)) * 0.3 + 0.7;
    return coverage * streaks;
}

// Layer 2: Drip trails — thin vertical lines descending from coverage edge
float trail_layer(vec2 uv, float amount, float t) {
    float result = 0.0;

    // Coverage edge — trails start here
    float reach = mix(-0.1, 1.1, amount);

    for (int i = 0; i < 20; i++) {
        float seed = float(i);
        float x = hash(seed * 1.3 + 0.1);
        float speed = 0.3 + hash(seed * 2.7) * 0.7;
        float delay = hash(seed * 3.1);
        float width = 0.004 + hash(seed * 4.9) * 0.008;
        float length_frac = 0.05 + hash(seed * 5.2) * 0.12;

        // Only show trails that are "active" given current drip_amount
        float activation = smoothstep(delay * 0.9, delay * 0.9 + 0.1, amount);
        if (activation < 0.01) continue;

        // Trail tip animates downward, loops with fract
        float phase = fract(t * speed * 0.4 + delay);
        float tip_y = reach + phase * (1.0 - reach + length_frac);

        // Horizontal proximity (slightly wiggly)
        float wiggle = sin(tip_y * 20.0 + seed) * 0.003;
        float dx = abs(uv.x - (x + wiggle));
        if (dx > width * 3.0) continue;

        float x_falloff = 1.0 - smoothstep(0.0, width * 2.5, dx);

        // Trail body — from coverage edge down to tip
        float trail_top = reach;
        float trail_bot = tip_y - 0.01;
        if (uv.y > trail_top && uv.y < trail_bot) {
            float along = (uv.y - trail_top) / max(0.001, trail_bot - trail_top);
            float trail_alpha = x_falloff * (0.6 + along * 0.4) * activation;
            result = max(result, trail_alpha);
        }

        // Drip bulb at the tip — teardrop shape
        float bulb_r = width * 3.5;
        vec2 bulb_center = vec2(x + wiggle, tip_y);
        float sdf = teardrop_sdf(uv, bulb_center, bulb_r, 2.2);
        float bulb_alpha = smoothstep(0.002, -0.002, sdf) * activation;
        result = max(result, bulb_alpha);
    }

    return result;
}

// Layer 3: Edge drip bumps — the iconic "lump" silhouette at top edge
// Only visible when drip_amount is low; these become the starts of trails
float edge_bumps(vec2 uv, float amount, float t) {
    // Only near the top edge
    if (uv.y > edge_thickness * 2.5) return 0.0;

    float result = 0.0;
    for (int i = 0; i < 16; i++) {
        float seed = float(i) * 1.7;
        float x = hash(seed);
        float bsize = 0.018 + hash(seed + 0.3) * 0.025;
        float activation = smoothstep(hash(seed + 0.7) * 0.7, hash(seed + 0.7) * 0.7 + 0.15, amount);

        float dx = abs(uv.x - x);
        float dy = uv.y;

        // Pendant drip bump — circle SDF slightly below top edge
        float drop_cy = bsize * 1.1;
        float dist = length(vec2(dx, dy - drop_cy));
        float bump = smoothstep(bsize, bsize * 0.6, dist) * activation;
        result = max(result, bump);
    }
    return result;
}

// Layer 4: Blood pool accumulation at bottom
float pool_layer(vec2 uv, float amount, float t) {
    float pool_amount = smoothstep(0.5, 1.0, amount);
    float pool_height = pool_amount * 0.18;

    // Organic wavy top surface of pool
    float wave = 0.0;
    wave += sin(uv.x * 6.0 + t * 0.2) * 0.012;
    wave += sin(uv.x * 13.0 - t * 0.35) * 0.006;
    wave += noise(vec2(uv.x * 8.0, t * 0.15)) * 0.01;

    float pool_surface = 1.0 - pool_height + wave;
    float pool = smoothstep(pool_surface + 0.015, pool_surface - 0.005, uv.y);

    // Highlight shimmer on pool surface
    float shimmer = smoothstep(pool_surface + 0.02, pool_surface - 0.02, uv.y);
    shimmer -= smoothstep(pool_surface + 0.035, pool_surface - 0.001, uv.y);
    shimmer *= 0.4;

    return pool + shimmer;
}

// === LIGHTING / DEPTH ===
// Fake specular highlight on blood to give it a wet, viscous look
float wet_highlight(vec2 uv, float blood_mask, float t) {
    float highlight = 0.0;

    // Moving light spot
    vec2 light = vec2(0.3 + sin(t * 0.4) * 0.1, 0.2);
    float dist = length(uv - light);
    highlight += smoothstep(0.3, 0.0, dist) * 0.15;

    // Edge brightening (fresnel-like)
    float edge_glow = noise(vec2(uv.x * 10.0, uv.y * 10.0 + t)) * 0.12;
    highlight += edge_glow;

    return highlight * blood_mask;
}

// === MAIN ===
void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float t = TIME * time_scale;
    float amt = drip_amount;

    // Build blood layers
    float coverage  = coverage_layer(UV, amt, t);
    float trails    = trail_layer(UV, amt, t);
    float bumps     = edge_bumps(UV, amt, t);
    float pool      = pool_layer(UV, amt, t);

    // Combine into a single blood mask
    float blood_mask = max(max(coverage, trails), max(bumps, pool));
    blood_mask = clamp(blood_mask, 0.0, 1.0);

    // Wet specular highlight
    float highlight = wet_highlight(UV, blood_mask, t);

    // Darken blood at edges/depth, brighten at specular spots
    vec3 shaded_blood = mix(blood_dark.rgb, blood_color.rgb, 0.4 + highlight);

    // Extra darkening deep in coverage to suggest pooling/depth
    shaded_blood = mix(blood_dark.rgb, shaded_blood, 0.5 + 0.5 * (1.0 - coverage * 0.5));

    // Composite
    vec3 final_color = mix(original.rgb, shaded_blood, blood_mask);

    // Subtle vignette scales with blood amount
    float vignette = 1.0 - length(UV - 0.5) * 0.35 * amt;
    final_color *= vignette;

    // Output — preserve original alpha, blood is always opaque
    float final_alpha = max(original.a, blood_mask);
    COLOR = vec4(final_color, final_alpha);
}
