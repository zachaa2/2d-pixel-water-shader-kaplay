uniform float u_time;
uniform vec2 u_resolution;

uniform sampler2D u_caustic;
uniform sampler2D u_causticHighlight;
uniform sampler2D u_noise;

// WATER SETTINGS

const vec3 waterColor = vec3(0.20, 0.55, 0.65);
const float pixelSize = 2.0;
const float waterScale = 512.0;

// CAUSTIC SETTINGS

const vec3 causticColor = vec3(0.455, 0.773, 0.765);
const vec3 causticHighlightColor = vec3(0.741, 0.894, 0.898);

const float causticScale = 4.0;
const float causticSpeed = 0.05;
const float causticMovementAmout = 0.15;
const float causticFaderMultiplier = 0.8;

// SPECULAR SETTINGS

const vec3 specularColor = vec3(1.0);

const float specularThreshold = 0.35;
const float specularSpeed = 0.025;
const float specularScale = 8.0;
const float specularIntensity = 0.8;

// HELPERS

float sampleNoise(vec2 coords) {
    return texture2D(u_noise, fract(coords)).r;
}

vec2 pixelize(vec2 coords) {
    return floor(coords / pixelSize) * pixelSize;
}

float blendOverlay(float base, float blend) {
    float a = 1.0 - 2.0 * (1.0 - base) * (1.0 - blend);
    float b = 2.0 * base * blend;
    return mix(a, b, step(0.5, base));
}

// CAUSTICS

vec4 caustics(vec2 coords) {
    // animate the noise coords
    vec2 movementCoords = coords + vec2(u_time * causticSpeed);

    // sample the noise texture twice to obtain indep. x and y movement
    vec2 movement = vec2(
        sampleNoise(movementCoords),
        sampleNoise(movementCoords + vec2(0.37, 0.71))
    );

    // distort the caustic texture coords
    vec2 distortedCoords = coords * causticScale - movement * causticMovementAmout;

    // sample alpha channels of the masks
    float causticAlpha = texture2D(u_caustic, fract(distortedCoords)).a;
    float highlightAlpha = texture2D(u_causticHighlight, fract(distortedCoords)).a;

    // color the caustics
    vec4 caustic = vec4(causticColor, causticAlpha);
    vec4 highlight = vec4(causticHighlightColor, highlightAlpha);

    // combine the two caustic layers
    vec4 result = mix(
        caustic, highlight, highlightAlpha
    );

    // fade different areas of the caustic
    float fade = sampleNoise(distortedCoords + vec2(0.23, 0.57));

    result.a = clamp(
        result.a - fade * causticFaderMultiplier,
        0.0,
        1.0
    );

    return result;
}

// SPECULAR HIGHLIGHTS

float specular(vec2 coords) {
    vec2 p = coords * specularScale;
    float movement = u_time * specularSpeed;
    
    float base = sampleNoise(p);

    float left = sampleNoise(
        p + vec2(movement, 0.0)
    );

    float right = sampleNoise(
        p + vec2(-movement, 0.43)
    );

    float combined = blendOverlay(left, right) - base;
    
    return step(specularThreshold, combined) * specularIntensity;
}

// WATER COMPOSITION

vec3 renderWater(vec2 coords) {
    vec4 c = caustics(coords);
    float s = specular(coords);

    // blend caustics with the base water color
    vec3 water = mix(waterColor, c.rgb, c.a);

    // only show specular highlights where caustics are visible
    water = mix(
        water,
        specularColor,
        ceil(c.a) * s
    );

    return water;
}

// KAPLAY FRAG SHADER

vec4 frag(vec2 pos, vec2 uv, vec4 color, sampler2D tex) {
    vec2 pixelPos = uv * u_resolution;

    // TODO: sprite ripple distortion

    pixelPos = pixelize(pixelPos);
    vec2 coords = pixelPos / waterScale;
    vec3 water = renderWater(coords);
    return vec4(water, 1.0);
}