uniform float u_time;
uniform vec2 u_resolution;

// original caustic textures
uniform sampler2D u_caustic;
uniform sampler2D u_causticHighlight;

// independent noise textures
uniform sampler2D u_movementNoise;
uniform sampler2D u_fadeNoise;
uniform sampler2D u_specularNoise1;
uniform sampler2D u_specularNoise2;


// GENERAL SETTINGS

const vec3 waterColor = vec3(0.20, 0.55, 0.65);
const float pixelSize = 3.0;


// CAUSTIC SETTINGS

const float causticTextureScale = 0.0055;

const vec4 causticColor =
    vec4(0.6, 0.878431, 0.878431, 0.321569);
const vec4 causticHighlightColor =
    vec4(1.0, 1.0, 1.0, 0.792157);


// MOVEMENT SETTINGS

const float movementSpeed = 0.25;
const float movementScale = 0.05;
const float movementStrength = 0.03;


// RANDOM FADE SETTINGS

const float randomFadeSpeed = 0.03;
const float randomFadeScale = 0.001;
const float randomFadeStrength = 0.6;


// SPECULAR SETTINGS

const float specularScale = 0.007;
const float specularSpeed = 0.03;
const float specularThreshold = 0.15;

const vec4 specularColor =
    vec4(1.0, 1.0, 1.0, 0.843137);


// HELPERS

vec4 sampleRepeat(sampler2D tex, vec2 coords) {
    return texture2D(tex, fract(coords));
}

float blendOverlay(float base, float blend) {
    if (base < 0.5) {
        return 2.0 * base * blend;
    }

    return 1.0 - 2.0
        * (1.0 - base)
        * (1.0 - blend);
}


// CAUSTIC MOVEMENT

vec2 getCausticUV(vec2 p) {

    vec2 noiseUV =
        p * movementScale
        + vec2(u_time * movementSpeed);

    vec2 movement = sampleRepeat(
        u_movementNoise,
        noiseUV
    ).rg;

    return p * causticTextureScale
        + movement * movementStrength;
}


// CAUSTICS

vec4 getCaustics(vec2 p, vec2 unpixelatedPos) {

    vec2 causticUV = getCausticUV(p);

    vec4 caustic = sampleRepeat(
        u_caustic,
        causticUV
    ) * causticColor;

    vec4 highlight = sampleRepeat(
        u_causticHighlight,
        causticUV
    ) * causticHighlightColor;

    // combine primary and secondary caustics
    vec4 result = mix(
        caustic,
        highlight,
        highlight.a
    );

    // independently animated fade noise
    vec2 fadeUV =
        unpixelatedPos * randomFadeScale
        + vec2(u_time * randomFadeSpeed);

    float fade = sampleRepeat(
        u_fadeNoise,
        fadeUV
    ).r;

    // multiplicative fading
    result.a *= fade * randomFadeStrength;

    return result;
}


// SPECULAR

vec4 getSpecular(vec2 p) {

    vec2 noiseUV = p * specularScale;

    vec2 movement = vec2(
        u_time * specularSpeed
    );

    float noise1 = sampleRepeat(
        u_specularNoise1,
        noiseUV - movement
    ).r;

    float noise2 = sampleRepeat(
        u_specularNoise2,
        noiseUV + movement
    ).r;

    float combinedNoise = blendOverlay(
        noise1,
        noise2
    );

    // preserve the original threshold direction
    float mask = step(
        combinedNoise,
        specularThreshold
    );

    return specularColor * mask;
}


// WATER COMPOSITION

vec3 renderWater(vec2 p, vec2 unpixelatedPos) {

    vec4 caustic = getCaustics(
        p,
        unpixelatedPos
    );

    vec4 specular = getSpecular(p);

    // restrict reflections to visible caustics
    specular.a *= ceil(caustic.a);

    // combine the lighting layers
    vec4 combined = mix(
        caustic,
        specular,
        specular.a
    );

    // composite over the opaque water
    return mix(
        waterColor,
        combined.rgb,
        combined.a
    );
}


// KAPLAY FRAG SHADER

vec4 frag(
    vec2 pos,
    vec2 uv,
    vec4 color,
    sampler2D tex
) {
    vec2 pixelPos = uv * u_resolution;

    // future ripple distortion effects here

    vec2 unpixelatedPos = pixelPos / pixelSize;

    vec2 p = floor(unpixelatedPos);

    return vec4(
        renderWater(p, unpixelatedPos),
        1.0
    );
}