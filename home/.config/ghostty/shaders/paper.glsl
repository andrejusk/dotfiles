void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;

    vec4 src = texture(iChannel0, uv);
    float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));

    vec3 finalColor = src.rgb;

    if (lum > 0.50) {
        // Keep dots off dark text and the prompt.
        float paperMask = smoothstep(0.78, 0.88, lum);

        if (paperMask > 0.01) {
            float isRetina = step(1600.0, iResolution.y);
            float dpi = mix(1.0, 2.0, isRetina);

            // Match Ghostty's padding and place a dot every two columns.
            float stepX = 17.0 * dpi;
            float stepY = 22.0 * dpi;
            float padX  = 8.0 * dpi;
            float padY  = 6.0 * dpi;
            float dotRadius = mix(0.85, 1.50, isRetina);

            float relX = fragCoord.x - padX;
            float relY = (iResolution.y - padY) - fragCoord.y;

            // Distance to nearest cell boundary intersection
            vec2 gridCell = vec2(
                mod(relX + stepX * 0.5, stepX) - (stepX * 0.5),
                mod(relY + stepY * 0.5, stepY) - (stepY * 0.5)
            );
            float dotDist = length(gridCell);
            float dotShape = smoothstep(dotRadius + 0.35, dotRadius - 0.25, dotDist);

            vec3 dotColor = src.rgb * 0.82;
            vec3 paperWithDots = mix(src.rgb, dotColor, dotShape * 0.45);

            finalColor = mix(src.rgb, paperWithDots, paperMask);
        }
    }

    fragColor = vec4(clamp(finalColor, 0.0, 1.0), src.a);
}
