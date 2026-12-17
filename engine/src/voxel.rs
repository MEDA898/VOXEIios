use bytemuck::{Pod,Zeroable};
#[repr(C)] #[derive(Clone,Copy,Pod,Zeroable)]
pub struct Vertex {pub pos:[f32;3],pub color:[f32;3]}
pub fn mesh()->(Vec<Vertex>,Vec<u32>){
let mut blocks=[false;4096];
let idx=|x:i32,y:i32,z:i32| (x+16*y+256*z) as usize;
for x in 0..16 {for z in 0..16 {let h=(7.+2.*(x as f32*0.38).sin()+2.*(z as f32*0.31).cos()) as i32;for y in 0..=h {blocks[idx(x,y,z)]=true;}}}
let solid=|x:i32,y:i32,z:i32| (0..16).contains(&x)&&(0..16).contains(&y)&&(0..16).contains(&z)&&blocks[idx(x,y,z)];
let faces=[([1,0,0],[[1,0,0],[1,1,0],[1,1,1],[1,0,1]]),([-1,0,0],[[0,0,1],[0,1,1],[0,1,0],[0,0,0]]),([0,1,0],[[0,1,1],[1,1,1],[1,1,0],[0,1,0]]),([0,-1,0],[[0,0,0],[1,0,0],[1,0,1],[0,0,1]]),([0,0,1],[[1,0,1],[1,1,1],[0,1,1],[0,0,1]]),([0,0,-1],[[0,0,0],[0,1,0],[1,1,0],[1,0,0]])];
let(mut v,mut i)=(Vec::new(),Vec::new());
for x in 0..16 {for y in 0..16 {for z in 0..16 {if !solid(x,y,z){continue} for (n,c) in faces {if solid(x+n[0],y+n[1],z+n[2]){continue} let b=v.len() as u32;let color=if n[1]==1 {[0.20,0.65,0.12]} else if y>4 {[0.40,0.23,0.10]} else {[0.35,0.37,0.40]};for p in c {v.push(Vertex{pos:[(x+p[0]) as f32,(y+p[1]) as f32,(z+p[2]) as f32],color});} i.extend([b,b+1,b+2,b,b+2,b+3]);}}}}
(v,i)}
