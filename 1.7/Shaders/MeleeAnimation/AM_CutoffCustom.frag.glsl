#version 450

// Melee Animation split-draw shader (port of the old Unity "Unlit/CutoffCustom" shader).
// Draws a weapon sprite, optionally tinted through a mask, and discards everything on one side of a line
// through the sprite. The line is at CutoffAngle (radians), offset sideways by Distance (UV units),
// and Polarity (+1 or -1) picks which side is kept. Used to draw weapons partly behind a pawn.

layout(location = 0) in vec4 vColor;
layout(location = 1) in vec2 vUv;

layout(location = 0) out vec4 outColor;

layout(set = 2, binding = 0) uniform MaterialUniforms
{
    vec4 _Color;       // @color @default = vec4(1.0, 1.0, 1.0, 1.0)
    vec4 _MainTex_ST;  // @default = vec4(0.0, 0.0, 1.0, 1.0)
    vec4 _ColorTwo;    // @color @default = vec4(1.0, 1.0, 1.0, 1.0)
    float CutoffAngle; // @default = 1.0
    float Distance;    // @default = 0.0
    float Polarity;    // @default = 1.0
} uMaterial;

layout(set = 2, binding = 1) uniform sampler2D _MainTex;
layout(set = 2, binding = 2) uniform sampler2D _MaskTex; // @default = black

const float HALF_PI = 1.5707963267948966;

void main()
{
    // The engine flips V through _MainTex_ST (flipTextureST), so the texture is sampled with the transformed UV
    // but the cut line is worked out on the raw mesh UV, which matches the Unity UV space the C# side expects.
    // The mesh uses V in [-1, 0] for vertical flips, so _MainTex must be sampled with Repeat wrapping.
    vec2 uv = vUv * uMaterial._MainTex_ST.zw + uMaterial._MainTex_ST.xy;

    vec4 col = texture(_MainTex, uv) * uMaterial._Color;
    float maskStrength = texture(_MaskTex, uv).r;
    col = mix(col, col * uMaterial._ColorTwo, maskStrength);

    vec2 dir = vec2(cos(uMaterial.CutoffAngle + HALF_PI), sin(uMaterial.CutoffAngle + HALF_PI));
    vec2 perp = vec2(-dir.y, dir.x);
    vec2 a = dir *  10.0 + 0.5 + perp * uMaterial.Distance;
    vec2 b = dir * -10.0 + 0.5 + perp * uMaterial.Distance;

    vec2 p = abs(vUv);
    float side = (p.x - a.x) * (b.y - a.y) - (p.y - a.y) * (b.x - a.x);
    if (uMaterial.Polarity * side < 0.0)
        discard;

    outColor = col;
}
