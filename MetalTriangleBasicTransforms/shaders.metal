#include <metal_stdlib>
using namespace metal;

vertex float4 vertexMain(
                         uint vertexID [[vertex_id]],
                         constant float2* positions [[buffer(0)]],
                         constant float4x4& transformMatrix [[buffer(1)]]) {
    float2 position = positions[vertexID];

    return transformMatrix * float4(position, 0.0, 1.0);
}

fragment float4 fragmentMain(constant float4* positions [[buffer(0)]]) {
    return *positions;
}
