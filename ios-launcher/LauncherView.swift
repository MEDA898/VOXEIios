import SwiftUI
struct LauncherView: View {
 @AppStorage("distance") private var distance = 8.0
 @State private var playing = false
 var body: some View {
 VStack(spacing:24) {
 Image(systemName:"cube.fill").font(.system(size:80)).foregroundColor(.green)
 Text("VOXEL").font(.largeTitle.bold())
 Text("Дальность прорисовки: \(Int(distance)) чанков")
 Slider(value:$distance,in:2...16,step:1).tint(.green)
 Text("Тестовый мир: один чанк").font(.caption)
 Button("Играть"){playing=true}.buttonStyle(.borderedProminent).tint(.green)
 }.padding(32).fullScreenCover(isPresented:$playing){GameScreen(distance:UInt32(distance),close:{playing=false}).ignoresSafeArea()}
 }
}
struct GameScreen:UIViewControllerRepresentable {
 let distance:UInt32
 let close:()->Void
 func makeUIViewController(context:Context)->GameViewController{GameViewController(distance:distance,close:close)}
 func updateUIViewController(_ controller:GameViewController,context:Context){}
 static func dismantleUIViewController(_ controller:GameViewController,coordinator:()){controller.shutdown()}
}
