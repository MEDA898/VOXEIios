use crate::renderer::Engine;
use std::{ffi::c_void,panic::{catch_unwind,AssertUnwindSafe}};
#[no_mangle] pub extern "C" fn voxel_engine_create(v:*mut c_void,w:u32,h:u32,d:u32)->*mut c_void{catch_unwind(AssertUnwindSafe(||unsafe{Engine::new(v,w,h,d)})).ok().flatten().map(|e|Box::into_raw(Box::new(e)).cast()).unwrap_or(std::ptr::null_mut())}
fn run(p:*mut c_void,f:impl FnOnce(&mut Engine)->i32)->i32{if p.is_null(){return -1}catch_unwind(AssertUnwindSafe(||f(unsafe{&mut *p.cast::<Engine>()}))).unwrap_or(-1)}
#[no_mangle] pub extern "C" fn voxel_engine_resize(p:*mut c_void,w:u32,h:u32)->i32{run(p,|e|{e.resize(w,h);0})}
#[no_mangle] pub extern "C" fn voxel_engine_rotate(p:*mut c_void,x:f32,y:f32)->i32{run(p,|e|{if x.is_finite()&&y.is_finite(){e.camera.yaw=(e.camera.yaw-x*0.008).rem_euclid(std::f32::consts::TAU);e.camera.pitch=(e.camera.pitch+y*0.008).clamp(-1.35,1.35);}0})}
#[no_mangle] pub extern "C" fn voxel_engine_set_active(p:*mut c_void,a:u8)->i32{run(p,|e|{e.active(a!=0);0})}
#[no_mangle] pub extern "C" fn voxel_engine_render(p:*mut c_void)->i32{run(p,|e|e.render())}
#[no_mangle] pub extern "C" fn voxel_engine_destroy(p:*mut c_void){if !p.is_null(){let _=catch_unwind(AssertUnwindSafe(||unsafe{drop(Box::from_raw(p.cast::<Engine>()))}));}}
