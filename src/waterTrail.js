// this will match the original history of 20 points 
// at 60 fps spanning 19 intervals, but is consistent regadless of framerate
const TRAIL_DURATION = 19 / 60;
const MAX_TRAIL_DISTANCE = 140;

const TRAIL_WIDTH = 28;

const SMALLEST_TIP_WIDTH = 0.5;
const LARGEST_TIP_WIDTH = 1.0;
const DISTANCE_AT_LARGEST_WIDTH = 96;

// width at each end of the ribbon
const TAIL_WIDTH_RATIO = 0.8;
const HEAD_WIDTH_RATIO = 0.95;

// control how quickly the tail fades
const FADE_EXPONENT = 0.75;

const CIRCLE_SIZE = TRAIL_WIDTH * 1.25;

// enable to inspect the unprocessed trail mask
const DEBUG_MASK = false;

// increase this to enlarge the entire trail effect
const TRAIL_SCALE = 1;

function smoothstep01(t) {
    return t * t * (3 - 2 * t);
}

export async function setupWaterTrail(k) {
    const gradient = await k.loadSprite(
        "waterTrailGradient",
        "/shaders/WaterTrailGradient.png",
        {
            singular: true,
            filter: "linear",
        }
    );

    await k.loadSprite(
        "waterTrailCircle",
        "/shaders/CircleBlur64x64.png",
        {
            singular: true,
            filter: "linear",
        }
    );

    await k.loadShaderURL(
        "waterTrail",
        null,
        "/shaders/water_trail.glsl"
    );

    // FRAMEBUFFER
    const width = Math.ceil(k.width());
    const height = Math.ceil(k.height());

    const maskCanvas = k.makeCanvas(width, height);

    const history = [];
    let points = [];

    const trail = k.add([
        k.pos(0, 0),
        k.z(10),
        "waterTrail",
    ]);

    // UPDATE POSITION HISTORY
    trail.onUpdate(() => {
        const mouse = k.mousePos();
        const now = k.time();

        history.push({ pos: mouse, time: now });

        const cutoff = now - TRAIL_DURATION;
        while (history.length > 1 && history[1].time <= cutoff) {
            history.shift();
        }

        points = history.map(sample => sample.pos);
        if (history.length > 1 && history[0].time < cutoff) {
            const first = history[0];
            const second = history[1];
            const ratio = (cutoff - first.time) / (second.time - first.time);
            points[0] = first.pos.add(second.pos.sub(first.pos).scale(ratio));
        }

        // limit the real length of the trail
        let distance = 0;

        const maxDistance =
            MAX_TRAIL_DISTANCE * TRAIL_SCALE;

        for (let i = points.length - 1; i > 0; i--) {
            const segmentLength =
                points[i].dist(points[i - 1]);

            if (distance + segmentLength > maxDistance) {
                // interpolate the oldest segment so the
                // trail ends precisely at the distance limit
                const remainingDistance =
                    maxDistance - distance;

                const ratio =
                    remainingDistance / segmentLength;

                const tailPoint = points[i].add(
                    points[i - 1]
                        .sub(points[i])
                        .scale(ratio)
                );

                points.splice(0, i);
                points.unshift(tailPoint);
                break;
            }

            distance += segmentLength;
        }
    });

    // GENERATE RIBBON GEOMETRY
    function drawTrail() {
        // ditch consecutive points that are too close
        const path = points.filter((p, i) => {
            return i === 0
                || p.dist(points[i - 1]) > 0.001;
        });

        if (path.length < 2) return;

        const vertices = [];
        const uv = [];
        const indices = [];
        const opacities = [];

        const distances = [0];

        let totalLength = 0;

        // calc cumulative path distances
        for (let i = 1; i < path.length; i++) {
            totalLength += path[i].dist(path[i - 1]);
            distances.push(totalLength);
        }

        if (totalLength < 0.001) return;

        // calc overall trail width based on length
        const lengthRatio = Math.min(
            totalLength /
            (DISTANCE_AT_LARGEST_WIDTH * TRAIL_SCALE),
            1
        );

        const lengthWidthMultiplier =
            SMALLEST_TIP_WIDTH +
            (LARGEST_TIP_WIDTH - SMALLEST_TIP_WIDTH)
            * lengthRatio;

        for (let i = 0; i < path.length; i++) {
            const point = path[i];
            const prev = path[Math.max(i - 1, 0)];
            const next = path[
                Math.min(i + 1, path.length - 1)
            ];

            // estimate path tangent
            let direction = next.sub(prev);

            if (direction.len() < 0.001) {
                direction = i > 0
                    ? point.sub(prev)
                    : next.sub(point);
            }

            direction = direction.unit();

            // perpendicular to the trail direction
            const normal = k.vec2(
                -direction.y,
                direction.x
            );

            // pos along the trail
            // zero is the oldest point at the tail
            // one is the newest point at the head
            const u = distances[i] / totalLength;
            const t = smoothstep01(u);

            // maintain separation between the two sides
            const widthMultiplier =
                (
                    TAIL_WIDTH_RATIO +
                    (HEAD_WIDTH_RATIO - TAIL_WIDTH_RATIO)
                    * t
                ) * lengthWidthMultiplier;

            const halfWidth =
                TRAIL_WIDTH *
                TRAIL_SCALE *
                widthMultiplier *
                0.5;

            // generate the two sides of the ribbon
            vertices.push(
                point.add(normal.scale(halfWidth)),
                point.sub(normal.scale(halfWidth))
            );

            // stretch the gradient across the trail
            uv.push(
                k.vec2(u, 0),
                k.vec2(u, 1)
            );

            // fade the tail instead of collapsing its width
            const fade = Math.pow(t, FADE_EXPONENT);
            opacities.push(fade, fade);

            // connect adjacent vertex pairs
            if (i > 0) {
                const a = (i - 1) * 2;
                const b = a + 1;
                const c = i * 2;
                const d = c + 1;

                indices.push(
                    a, b, c,
                    b, d, c
                );
            }
        }

        k.drawPolygon({
            pts: vertices,
            uv: uv,
            indices: indices,
            opacities: opacities,
            tex: gradient.frames[0].tex,
            color: k.WHITE,
        });
    }

    // RENDER TRAIL MASK
    function renderMask() {
        maskCanvas.draw(() => {
            maskCanvas.clear();
            drawTrail();

            if (points.length > 0) {
                k.drawSprite({
                    sprite: "waterTrailCircle",
                    pos: points[points.length - 1],
                    anchor: "center",
                    width: CIRCLE_SIZE * TRAIL_SCALE,
                    height: CIRCLE_SIZE * TRAIL_SCALE,
                });
            }
        });
    }

    // COMPOSITE TRAIL OVER THE WATER
    trail.onDraw(() => {
        renderMask();
        k.drawUVQuad({
            pos: k.vec2(0, 0),
            width: width,
            height: height,
            flipY: true,
            // support different v4000 versions
            tex: maskCanvas.fb?.tex ?? maskCanvas.tex,

            ...(DEBUG_MASK ? {} : {
                shader: "waterTrail",
                uniform: {
                    u_time: k.time(),
                    u_resolution: k.vec2(width, height),
                },
            }),
        });
    });

    trail.onDestroy(() => {
        maskCanvas.free();
    });
    return trail;
}
