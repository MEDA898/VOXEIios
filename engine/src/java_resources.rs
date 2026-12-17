//! Java Edition resource identifiers and resource-pack layout.
#[derive(Debug,Clone,PartialEq,Eq)]
pub struct ResourceId { pub namespace:String,pub path:String }
impl ResourceId {
 pub fn parse(s:&str)->Option<Self>{
  let (n,p)=s.split_once(':').unwrap_or(("minecraft",s));
  let valid=|c:char| c.is_ascii_lowercase()||c.is_ascii_digit()||matches!(c,'_'|'-'|'.');
  if n.is_empty()||p.is_empty()||!n.chars().all(valid)||!p.chars().all(|c|valid(c)||c=='/')||p.split('/').any(|s|s.is_empty()||s=="."||s==".."){return None}
  Some(Self{namespace:n.into(),path:p.into()})
 }
 pub fn texture_path(&self)->String{format!("assets/{}/textures/{}.png",self.namespace,self.path)}
 pub fn model_path(&self)->String{format!("assets/{}/models/{}.json",self.namespace,self.path)}
 pub fn blockstate_path(&self)->String{format!("assets/{}/blockstates/{}.json",self.namespace,self.path)}
}
#[cfg(test)] mod tests {
 use super::*;
 #[test] fn paths(){let id=ResourceId::parse("block/stone").unwrap();assert_eq!(id.texture_path(),"assets/minecraft/textures/block/stone.png");assert_eq!(id.model_path(),"assets/minecraft/models/block/stone.json");}
 #[test] fn invalid(){for s in ["../stone","minecraft:/stone","a:b:c","A:stone","a:foo//bar"]{assert!(ResourceId::parse(s).is_none());}}
}
