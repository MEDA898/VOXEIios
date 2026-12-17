import UIKit
import QuartzCore
import Metal
final class MetalView:UIView {
 override class var layerClass:AnyClass { CAMetalLayer.self }
 override func didMoveToWindow(){super.didMoveToWindow();contentScaleFactor=window?.screen.scale ?? UIScreen.main.scale;setNeedsLayout()}
 var pixels:(UInt32,UInt32){(UInt32(max(0,(bounds.width*contentScaleFactor).rounded())),UInt32(max(0,(bounds.height*contentScaleFactor).rounded())))}
}
