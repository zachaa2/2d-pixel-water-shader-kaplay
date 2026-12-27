import kaplay from "kaplay";

import { setupWaterTrail } from "./waterTrail.js";

const k = kaplay();

const textureOptions = {
    singular: true,
    filter: "nearest",
}

const noiseOptions = {
    singular: true,
    filter: "linear",
};

const caustic = await k.loadSprite(
    "caustic",
    "/shaders/CausticTexture.png",
    textureOptions,
)

const causticHighlight = await k.loadSprite(
    "causticHighlight",
    "/shaders/CausticTextureHighlights.png",
    textureOptions,
)

const noise = await k.loadSprite(
    "noise",
    "/shaders/water_noise.png",
    textureOptions,
)

const movementNoise = await k.loadSprite(
    "movementNoise",
    "/shaders/movement_noise.png",
    noiseOptions
);

const fadeNoise = await k.loadSprite(
    "fadeNoise",
    "/shaders/fade_noise.png",
    noiseOptions
);

const specularNoise1 = await k.loadSprite(
    "specularNoise1",
    "/shaders/specular_noise_1.png",
    noiseOptions
);

const specularNoise2 = await k.loadSprite(
    "specularNoise2",
    "/shaders/specular_noise_2.png",
    noiseOptions
);

await k.loadShaderURL("water", null, "/shaders/water.glsl")

k.add([
    k.pos(0, 0),
    k.uvquad(k.width(), k.height()),

    k.shader("water", () => ({
        u_time: k.time(),
        u_resolution: k.vec2(k.width(), k.height()),

        u_caustic:
            caustic.frames[0].tex,

        u_causticHighlight:
            causticHighlight.frames[0].tex,

        u_movementNoise: movementNoise.frames[0].tex,
        u_fadeNoise: fadeNoise.frames[0].tex,
        u_specularNoise1: specularNoise1.frames[0].tex,
        u_specularNoise2: specularNoise2.frames[0].tex,
    })),

    k.z(-100),
    "water",
]);

await setupWaterTrail(k);
