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

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void fragment() {
    vec2 uv = SCREEN_UV;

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

    // Vignette - darken edges
    vec2 vignette_uv = uv * (1.0 - uv);
    float vignette = vignette_uv.x * vignette_uv.y * 15.0;
    vignette = pow(vignette, vignette_intensity);
    color *= vignette;

    // Flicker boost for mechanical feedback
    color += flicker_boost;

    COLOR = vec4(color, 1.0);
}
