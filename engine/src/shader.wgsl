@group(0) @binding(0) var<uniform> vp: mat4x4<f32>;
struct Out { @builtin(position) pos: vec4<f32>, @location(0) color: vec3<f32>, };
@vertex fn vs_main(@location(0) pos:vec3<f32>,@location(1) color:vec3<f32>)->Out {var o:Out;o.pos=vp*vec4<f32>(pos,1.);o.color=color;return o;}
@fragment fn fs_main(o:Out)->@location(0) vec4<f32>{return vec4<f32>(o.color,1.);}
