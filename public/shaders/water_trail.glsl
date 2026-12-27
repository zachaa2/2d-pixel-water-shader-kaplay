uniform float u_time;
uniform vec2 u_resolution;

const float initialAlpha = 0.6;
const float speed = 0.09;
const float quantizeAmount = 3.0;
const float brightnessOffset = 0.0;
const float upperCutoff = 0.5;

const float waveFrequency = 15.0;
const float waveAmplitude = 0.1;

const float pixelSize = 1.0;


vec2 pixelizeUV(vec2 uv) {
    vec2 pixels = uv * u_resolution;
    pixels = floor(pixels / pixelSize) * pixelSize;

    return (pixels + 0.5) / u_resolution;
}


vec4 frag(
    vec2 pos,
    vec2 uv,
    vec4 color,
    sampler2D tex
) {
    vec2 pixelUV = pixelizeUV(uv);
    vec4 mask = texture2D(tex, pixelUV);

    float intensity = mask.r;
    float alpha = intensity * initialAlpha;
    float wave = sin(intensity * waveFrequency + u_time / speed) * waveAmplitude;

    alpha -= wave;
    alpha = floor(alpha * quantizeAmount) / quantizeAmount;
    alpha *= pow(mask.a, 2.0);
    alpha = clamp(alpha + brightnessOffset, 0.0, upperCutoff);

    return vec4(vec3(alpha), alpha);
}
