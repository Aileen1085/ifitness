#include <flutter/runtime_effect.glsl>

uniform vec4 uDestination;
uniform vec4 uSource;
uniform vec4 uPose;
uniform vec4 uStartA;
uniform vec4 uStartB;
uniform vec4 uFinishA;
uniform vec4 uFinishB;
uniform vec2 uSkinMask;
uniform sampler2D uArtwork;
uniform sampler2D uSkinAtlas;

out vec4 fragColor;

float markerShape(vec2 uv, vec4 marker) {
    if (marker.z <= 0.0) return 0.0;
    float distance = length((uv - marker.xy) / marker.zw);
    return 1.0 - smoothstep(0.36, 1.0, distance);
}

void main() {
    vec2 uv = uSource.xy + ((FlutterFragCoord().xy - uDestination.xy) / uDestination.zw) * uSource.zw;
    vec4 artwork = texture(uArtwork, uv);
    vec3 source = artwork.rgb;

    // Recover the gray/ivory base under the old coral muscle overlay.
    vec3 coral = vec3(0.92, 0.37, 0.30);
    float expectedWarmth = clamp((source.g - source.b) * 1.25 + 0.018, 0.018, 0.10);
    float excessRed = max(0.0, source.r - source.g - expectedWarmth);
    float overlay = min(0.66, excessRed / (coral.r - coral.g - expectedWarmth))
        * smoothstep(0.018, 0.085, excessRed);
    vec3 base = clamp((source - coral * overlay) / (1.0 - overlay), 0.0, 1.0);
    float tone = dot(base, vec3(0.2126, 0.7152, 0.0722));

    vec4 shapeA = uStartA;
    vec4 shapeB = uStartB;
    float skinFrame = uSkinMask.y;
    if (uPose.w != 0.0) {
        float poseTone = dot(texture(uArtwork, uPose.xy).rgb, vec3(0.2126, 0.7152, 0.0722));
        if ((poseTone - uPose.z) * uPose.w < 0.0) {
            shapeA = uFinishA;
            shapeB = uFinishB;
            skinFrame = 1.0;
        }
    }

    // Apply the same peach skin ramp to natural-color and grayscale sources.
    // Guides isolate skin from near-monochrome clothing, shoes and equipment.
    float skin = smoothstep(0.014, 0.055, base.r - base.b)
        * smoothstep(0.002, 0.014, min(base.r - base.g, base.g - base.b));
    if (uSkinMask.x > 0.0) {
        skin = texture(uSkinAtlas, vec2(uv.x, (uv.y + skinFrame) * 0.5)).a;
    }
    skin *= smoothstep(0.43, 0.65, tone) * (1.0 - smoothstep(0.93, 0.995, tone));
    float graphite = smoothstep(0.12, 0.21, tone) * (1.0 - smoothstep(0.46, 0.65, tone));
    vec3 palette = tone + vec3(0.126, -0.012, -0.116) * skin
        + vec3(0.005, 0.0, 0.007) * graphite;

    float marker = shapeA.z > 0.0
        ? max(markerShape(uv, shapeA), markerShape(uv, shapeB))
        : smoothstep(0.047, 0.138, excessRed);
    marker *= smoothstep(0.15, 0.38, tone) * (1.0 - smoothstep(0.89, 0.99, tone));
    vec3 muscle = tone + vec3(0.235, -0.013, -0.045);
    fragColor = vec4(clamp(mix(palette, muscle, marker * 0.86), 0.0, 1.0), artwork.a);
}
