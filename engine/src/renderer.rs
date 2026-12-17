use wgpu::*;
use wgpu::util::DeviceExt;
use raw_window_handle::*;
use crate::{camera::Camera,voxel};
pub struct Engine {surface:Surface<'static>,device:Device,queue:Queue,config:SurfaceConfiguration,pipeline:RenderPipeline,v:Buffer,i:Buffer,count:u32,uniform:Buffer,bind:BindGroup,depth:TextureView,pub camera:Camera,pub active:bool,drawable:bool}
impl Engine {
pub unsafe fn new(view:*mut std::ffi::c_void,w:u32,h:u32,d:u32)->Option<Self>{
let instance=Instance::new(InstanceDescriptor{backends:Backends::METAL,..Default::default()});
let surface=instance.create_surface_unsafe(SurfaceTargetUnsafe::RawHandle{raw_display_handle:RawDisplayHandle::UiKit(UiKitDisplayHandle::new()),raw_window_handle:RawWindowHandle::UiKit(UiKitWindowHandle::new(std::ptr::NonNull::new(view)?))}).ok()?;
let adapter=pollster::block_on(instance.request_adapter(&RequestAdapterOptions{compatible_surface:Some(&surface),..Default::default()}))?;
let(device,queue)=pollster::block_on(adapter.request_device(&DeviceDescriptor{label:None,required_features:Features::empty(),required_limits:Limits::downlevel_defaults().using_resolution(adapter.limits())},None)).ok()?;
let config=surface.get_default_config(&adapter,w.max(1),h.max(1))?;
surface.configure(&device,&config);
let camera=Camera{yaw:0.85,pitch:0.55,aspect:w.max(1) as f32/h.max(1) as f32,far:64.+16.*d.clamp(2,16) as f32};
let uniform=device.create_buffer_init(&util::BufferInitDescriptor{label:None,contents:bytemuck::bytes_of(&camera.matrix()),usage:BufferUsages::UNIFORM|BufferUsages::COPY_DST});
let shader=device.create_shader_module(ShaderModuleDescriptor{label:None,source:ShaderSource::Wgsl(include_str!("shader.wgsl").into())});
let pipeline=device.create_render_pipeline(&RenderPipelineDescriptor{label:None,layout:None,vertex:VertexState{module:&shader,entry_point:"vs_main",buffers:&[VertexBufferLayout{array_stride:24,step_mode:VertexStepMode::Vertex,attributes:&vertex_attr_array![0=>Float32x3,1=>Float32x3]}]},fragment:Some(FragmentState{module:&shader,entry_point:"fs_main",targets:&[Some(config.format.into())]}),primitive:PrimitiveState{cull_mode:Some(Face::Back),..Default::default()},depth_stencil:Some(DepthStencilState{format:TextureFormat::Depth32Float,depth_write_enabled:true,depth_compare:CompareFunction::Less,stencil:Default::default(),bias:Default::default()}),multisample:Default::default(),multiview:None});
let bind=device.create_bind_group(&BindGroupDescriptor{label:None,layout:&pipeline.get_bind_group_layout(0),entries:&[BindGroupEntry{binding:0,resource:uniform.as_entire_binding()}]});
let(v,i)=voxel::mesh();let count=i.len() as u32;
let v=device.create_buffer_init(&util::BufferInitDescriptor{label:None,contents:bytemuck::cast_slice(&v),usage:BufferUsages::VERTEX});
let i=device.create_buffer_init(&util::BufferInitDescriptor{label:None,contents:bytemuck::cast_slice(&i),usage:BufferUsages::INDEX});
let depth=Self::depth(&device,&config);
Some(Self{surface,device,queue,config,pipeline,v,i,count,uniform,bind,depth,camera,active:true,drawable:true})}
fn depth(d:&Device,c:&SurfaceConfiguration)->TextureView{d.create_texture(&TextureDescriptor{label:None,size:Extent3d{width:c.width,height:c.height,depth_or_array_layers:1},mip_level_count:1,sample_count:1,dimension:TextureDimension::D2,format:TextureFormat::Depth32Float,usage:TextureUsages::RENDER_ATTACHMENT,view_formats:&[]}).create_view(&Default::default())}
fn configure(&mut self){self.surface.configure(&self.device,&self.config);self.depth=Self::depth(&self.device,&self.config);}
pub fn resize(&mut self,w:u32,h:u32){self.drawable=w>0&&h>0;if !self.drawable{return}let max=self.device.limits().max_texture_dimension_2d;let(w,h)=(w.min(max),h.min(max));if (w,h)==(self.config.width,self.config.height){return}self.config.width=w;self.config.height=h;self.camera.aspect=w as f32/h as f32;if self.active{self.configure();}}
pub fn active(&mut self,a:bool){if a==self.active{return}self.active=a;if a&&self.drawable{self.configure()}else if !a{self.device.poll(Maintain::Wait);}}
pub fn render(&mut self)->i32{if !self.active||!self.drawable{return 1}let frame=match self.surface.get_current_texture(){Ok(f)=>f,Err(SurfaceError::Lost|SurfaceError::Outdated)=>{self.configure();return 1},Err(SurfaceError::Timeout)=>return 1,Err(SurfaceError::OutOfMemory)=>return -2};
let view=frame.texture.create_view(&Default::default());self.queue.write_buffer(&self.uniform,0,bytemuck::bytes_of(&self.camera.matrix()));let mut e=self.device.create_command_encoder(&Default::default());
{let mut p=e.begin_render_pass(&RenderPassDescriptor{label:None,color_attachments:&[Some(RenderPassColorAttachment{view:&view,resolve_target:None,ops:Operations{load:LoadOp::Clear(Color{r:0.3,g:0.56,b:0.85,a:1.}),store:StoreOp::Store}})],depth_stencil_attachment:Some(RenderPassDepthStencilAttachment{view:&self.depth,depth_ops:Some(Operations{load:LoadOp::Clear(1.),store:StoreOp::Discard}),stencil_ops:None}),timestamp_writes:None,occlusion_query_set:None});p.set_pipeline(&self.pipeline);p.set_bind_group(0,&self.bind,&[]);p.set_vertex_buffer(0,self.v.slice(..));p.set_index_buffer(self.i.slice(..),IndexFormat::Uint32);p.draw_indexed(0..self.count,0,0..1);}
self.queue.submit(Some(e.finish()));frame.present();0}
}
impl Drop for Engine{fn drop(&mut self){self.device.poll(Maintain::Wait);}}
