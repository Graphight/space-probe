shader_type canvas_item;

// Configurable parameters - all tuned for subtle effect
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.12;
uniform float scanline_frequency : hint_range(200.0, 800.0) = 400.0;
uniform float glow_intensity : hint_range(0.0, 1.0) = 0.15;
uniform float glow_radius : hint_range(0.0, 4.0) = 1.5;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.2;
uniform float chromatic_aberration : hint_range(0.0, 2.0) = 0.3;
uniform float noise_intensity : hint_range(0.0, 0.1) = 0.015;
uniform float flicker_boost : hint_range(0.0, 0.5) = 0.0;

// Rolling hum bar (speed 0 = disabled)
uniform float hum_bar_intensity : hint_range(0.0, 0.3) = 0.0;
uniform float hum_bar_speed : hint_range(0.0, 10.0) = 4.5;
uniform float hum_bar_width : hint_range(0.02, 0.15) = 0.06;

// Static burst (controlled externally)
uniform float static_burst_intensity : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void fragment() {
    vec2 uv = SCREEN_UV;

    // Rolling hum bar - horizontal wobble in bar region (skip if disabled)
    float hum_mask = 0.0;
    if (hum_bar_speed > 0.0) {
        float hum_y = fract(TIME * hum_bar_speed * 0.1);
        float hum_dist = abs(uv.y - hum_y);
        hum_mask = smoothstep(hum_bar_width, 0.0, hum_dist);
        uv.x += hum_mask * 0.002 * sin(TIME * 25.0);
    }

    // Chromatic aberration - subtle RGB split
    vec2 offset = vec2(chromatic_aberration / 1000.0, 0.0);
    float r = texture(screen_texture, uv + offset).r;
    float g = texture(screen_texture, uv).g;
    float b = texture(screen_texture, uv - offset).b;
    vec3 color = vec3(r, g, b);

    // Soft glow (simple bloom approximation)
    vec3 glow = vec3(0.0);
    float glow_step = glow_radius / 1000.0;
    glow += texture(screen_texture, uv + vec2(glow_step, 0.0)).rgb;
    glow += texture(screen_texture, uv + vec2(-glow_step, 0.0)).rgb;
    glow += texture(screen_texture, uv + vec2(0.0, glow_step)).rgb;
    glow += texture(screen_texture, uv + vec2(0.0, -glow_step)).rgb;
    glow /= 4.0;
    color = mix(color, max(color, glow), glow_intensity);

    // Scanlines
    float scanline = sin(uv.y * scanline_frequency * 3.14159) * 0.5 + 0.5;
    scanline = pow(scanline, 1.5);
    color *= 1.0 - (scanline * scanline_intensity);

    // Subtle noise for that analog feel
    float noise = fract(sin(dot(uv + TIME * 0.01, vec2(12.9898, 78.233))) * 43758.5453);
    color += (noise - 0.5) * noise_intensity;

    // Rolling hum bar darkening
    color *= 1.0 - (hum_mask * hum_bar_intensity);

    // Static burst overlay
    float burst_noise = fract(sin(dot(uv * 100.0 + TIME * 50.0, vec2(12.9898, 78.233))) * 43758.5453);
    color += (burst_noise - 0.5) * static_burst_intensity * 0.4;

    // Vignette - darken edges
    vec2 vignette_uv = uv * (1.0 - uv);
    float vignette = vignette_uv.x * vignette_uv.y * 15.0;
    vignette = pow(vignette, vignette_intensity);
    color *= vignette;

    // Flicker boost for mechanical feedback
    color += flicker_boost;

    COLOR = vec4(color, 1.0);
}
