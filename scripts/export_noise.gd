extends SceneTree

func _initialize():
    var material = load(
        "res://Assets/Water/WaterMaterial.tres"
    ) as ShaderMaterial

    if material == null:
        push_error("Unable to load WaterMaterial.tres")
        quit(1)
        return

    var textures = {
        "movement_noise.png": "MovementNoise",
        "fade_noise.png": "RandomFadeNoise",
        "specular_noise_1.png": "SpecularNoiseTextureMoving1",
        "specular_noise_2.png": "SpecularNoiseTextureMoving2"
    }

    var failed = false

    for filename in textures:
        var parameter = textures[filename]

        var texture = material.get_shader_parameter(
            parameter
        ) as NoiseTexture2D

        if texture == null or texture.noise == null:
            push_error("Missing noise texture: " + parameter)
            failed = true
            continue

        var image: Image

        if texture.seamless:
            image = texture.noise.get_seamless_image(
                texture.width,
                texture.height,
                texture.invert,
                texture.in_3d_space,
                texture.seamless_blend_skirt,
                texture.normalize
            )
        else:
            image = texture.noise.get_image(
                texture.width,
                texture.height,
                texture.invert,
                texture.in_3d_space,
                texture.normalize
            )

        if image == null or image.is_empty():
            push_error("Unable to generate: " + filename)
            failed = true
            continue

        var result = image.save_png("res://" + filename)

        if result == OK:
            print(
                "Exported: ", filename,
                " (", image.get_width(),
                "x", image.get_height(), ")"
            )
        else:
            push_error("Failed to save: " + filename)
            failed = true

    quit(1 if failed else 0)