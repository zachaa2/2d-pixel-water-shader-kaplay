import kaplay from "kaplay";
// import "kaplay/global"; // uncomment if you want to use without the k. prefix

const k = kaplay();

const textureOptions = {
    singular: true,
    filter: "nearest",
}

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

await k.loadShaderURL("water", null, "/shaders/water.glsl")

const water = k.add([
    k.pos(0, 0),
    k.uvquad(k.width(), k.height()),
    k.shader("water", () => ({
        u_time: k.time(),
        u_resolution: k.vec2(k.width(), k.height()),
        u_caustic: caustic.frames[0].tex,
        u_causticHighlight: causticHighlight.frames[0].tex,
        u_noise: noise.frames[0].tex,
    })),
])
