use glam::{Mat4,Vec3};
pub struct Camera { pub yaw:f32,pub pitch:f32,pub aspect:f32,pub far:f32 }
impl Camera {
pub fn matrix(&self)->[[f32;4];4] {
let t=Vec3::new(8.,5.,8.);
let eye=t+34.*Vec3::new(self.yaw.sin()*self.pitch.cos(),self.pitch.sin(),self.yaw.cos()*self.pitch.cos());
(Mat4::perspective_rh(55f32.to_radians(),self.aspect,0.1,self.far)*Mat4::look_at_rh(eye,t,Vec3::Y)).to_cols_array_2d()
}}
