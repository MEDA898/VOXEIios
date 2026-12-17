import UIKit
import QuartzCore
final class GameViewController:UIViewController {
 private let metal=MetalView()
 private let distance:UInt32
 private let close:()->Void
 private var engine:UnsafeMutableRawPointer?
 private var link:CADisplayLink?
 private var visible=false
 private var stopped=false
 private let label=UILabel()
 private var frames=0
 private var start:CFTimeInterval=0
 init(distance:UInt32,close:@escaping ()->Void){self.distance=distance;self.close=close;super.init(nibName:nil,bundle:nil)}
 required init?(coder:NSCoder){fatalError("No storyboard")}
 override func viewDidLoad(){super.viewDidLoad()
 view.backgroundColor = .black
 metal.frame=view.bounds;metal.autoresizingMask=[.flexibleWidth,.flexibleHeight];view.addSubview(metal)
 metal.addGestureRecognizer(UIPanGestureRecognizer(target:self,action:#selector(pan(_:))))
 let button=UIButton(type:.system);button.setTitle("Закрыть",for:.normal);button.addTarget(self,action:#selector(exitGame),for:.touchUpInside)
 label.text="Metal";label.textColor = .white
 let stack=UIStackView(arrangedSubviews:[label,button]);stack.spacing=20;stack.translatesAutoresizingMaskIntoConstraints=false;view.addSubview(stack)
 NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor,constant:12),stack.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor,constant:16)])
 NotificationCenter.default.addObserver(self,selector:#selector(pause),name:UIApplication.willResignActiveNotification,object:nil)
 NotificationCenter.default.addObserver(self,selector:#selector(resume),name:UIApplication.didBecomeActiveNotification,object:nil)
 }
 override func viewDidAppear(_ animated:Bool){super.viewDidAppear(animated);visible=true;resume()}
 override func viewWillDisappear(_ animated:Bool){super.viewWillDisappear(animated);visible=false;pause()}
 override func viewDidLayoutSubviews(){super.viewDidLayoutSubviews();if let e=engine{let(w,h)=metal.pixels;if voxel_engine_resize(e,w,h)<0{fail()}}}
 @objc private func resume(){guard visible,!stopped,UIApplication.shared.applicationState == .active else{return}
 let(w,h)=metal.pixels;guard w>0,h>0 else{return}
 if engine == nil{engine=voxel_engine_create(Unmanaged.passUnretained(metal).toOpaque(),w,h,distance)}
 guard let e=engine else{fail();return}
 guard voxel_engine_resize(e,w,h)==0,voxel_engine_set_active(e,1)==0 else{fail();return}
 guard link == nil else{return}
 frames=0;start=0
 let l=CADisplayLink(target:self,selector:#selector(draw(_:)));l.preferredFramesPerSecond=60;l.add(to:.main,forMode:.common);link=l
 }
 @objc private func pause(){link?.invalidate();link=nil;if let e=engine{if voxel_engine_set_active(e,0)<0{fail()}}}
 @objc private func draw(_ l:CADisplayLink){guard let e=engine else{return};let s=voxel_engine_render(e);if s<0{fail();return};if s==0{frames+=1};if start==0{start=l.timestamp};if l.timestamp-start>=1{label.text="Metal · \(Int(Double(frames)/(l.timestamp-start))) FPS";frames=0;start=l.timestamp}}
 @objc private func pan(_ g:UIPanGestureRecognizer){guard let e=engine else{return};let p=g.translation(in:metal);g.setTranslation(.zero,in:metal);if voxel_engine_rotate(e,Float(p.x),Float(p.y))<0{fail()}}
 private func fail(){shutdown();label.text="Metal error"}
 @objc private func exitGame(){shutdown();close()}
 func shutdown(){if stopped{return};stopped=true;link?.invalidate();link=nil;NotificationCenter.default.removeObserver(self);if let e=engine{engine=nil;voxel_engine_destroy(e)}}
 deinit{link?.invalidate();NotificationCenter.default.removeObserver(self);if let e=engine{voxel_engine_destroy(e)}}
}
