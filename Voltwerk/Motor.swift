import SwiftUI
import SceneKit

struct MotorView:View {
    @State private var selected = -1
    @State private var split=0.25
    @State private var rotating=false
    @State private var generation=0
    static let names=["Gehäuse","Stator","Wicklung","Käfigläufer","Welle","Lagerschilde","Lüfter"]
    static let notes=[
        "Das Gehäuse nimmt den Stator auf. Die Rippen vergrößern die Fläche für die Wärmeabgabe. Zugesetzte Rippen verschlechtern die Kühlung.",
        "Der feststehende Blechkörper führt den magnetischen Fluss. Dünne, gegeneinander isolierte Bleche reduzieren Wirbelstromverluste.",
        "Räumlich versetzte Wicklungen erzeugen gemeinsam das Drehfeld. Die Kupferfarbe markiert die hier vereinfacht dargestellten Wickelköpfe und Leiter.",
        "Die Stäbe des Rotors sind an beiden Enden über Ringe verbunden. Bei Schlupf induziert das Drehfeld Ströme. Ihre Wechselwirkung mit dem Feld erzeugt Drehmoment.",
        "Die Welle überträgt das Drehmoment auf die Last. Ihre Drehzahl ist beim Asynchronmotor im normalen Motorbetrieb kleiner als die Drehfelddrehzahl.",
        "Die Lagerschilde tragen die Lager und zentrieren die Welle. Damit bleibt der Luftspalt zwischen Stator und Rotor möglichst gleichmäßig.",
        "Der hier mitlaufende Lüfter bewegt Luft über die Rippen. Bei niedriger Drehzahl kann die Eigenkühlung zurückgehen, obwohl weiterhin Wärme entsteht."
    ]
    var body:some View {
        Paper(760){
            MotorScene(selected:$selected,split:split,rotating:rotating).id(generation)
                .frame(height:330).background(mist).clipShape(RoundedRectangle(cornerRadius:23))
            VStack(spacing:13){
                HStack{Text("Zusammen").font(.caption.bold());Slider(value:$split).accessibilityLabel("Zerlegen");Text("Zerlegt").font(.caption.bold())}
                HStack{
                    Button{rotating.toggle()}label:{Label(rotating ? "Anhalten":"Drehen",systemImage:rotating ? "pause.fill":"play.fill").primary()}
                    Button{generation+=1;selected = -1;split=0;rotating=false}label:{Text("Reset").primary(ink)}
                }
            }.panel()
            ScrollView(.horizontal,showsIndicators:false){
                HStack{ForEach(-1..<7,id:\.self){i in
                    Button{selected=i}label:{Text(i<0 ? "Alles":Self.names[i]).font(.subheadline.bold()).padding(.horizontal,15).frame(minHeight:44).background(selected==i ? blue:Color.white,in:Capsule()).foregroundStyle(selected==i ? Color.white:ink)}
                }}
            }
            if selected>=0{Note(Self.names[selected],Self.notes[selected])}else{
                Note("Asynchronmotor","Drehe das Modell mit dem Finger und zoome mit zwei Fingern. Ziehe die Teile auseinander und tippe sie an. Die Bewegung läuft in Zeitlupe. Wicklungen und Lager sind schematisch dargestellt.")
            }
            LabLink(key:"motor")
        }.navigationTitle("Motor in 3D").navigationBarTitleDisplayMode(.inline)
    }
}
struct MotorScene:UIViewRepresentable{
    @Binding var selected:Int
    let split:Double,rotating:Bool
    final class Coordinator:NSObject{
        var selection:Binding<Int>
        var groups=(0..<7).map{_ in SCNNode()}
        var moving=false
        init(_ value:Binding<Int>){selection=value}
        @objc func tap(_ gesture:UITapGestureRecognizer){
            guard let view=gesture.view as? SCNView else{return}
            let hit=view.hitTest(gesture.location(in:view),options:nil).first
            selection.wrappedValue=Int(hit?.node.name ?? "") ?? -1
        }
    }
    func makeCoordinator()->Coordinator{Coordinator($selected)}
    func makeUIView(context:Context)->SCNView{
        let scene=SCNScene(),view=SCNView(frame:.zero)
        view.scene=scene;view.backgroundColor=UIColor(mist);view.autoenablesDefaultLighting=true
        view.antialiasingMode = .multisampling4X;view.allowsCameraControl=true
        let cam=SCNNode()
        cam.camera=SCNCamera();cam.position=SCNVector3(4,3,9)
        cam.camera?.usesOrthographicProjection=true
        cam.camera?.orthographicScale=7.8
        cam.look(at:SCNVector3Zero)
        scene.rootNode.addChildNode(cam);view.pointOfView=cam
        let groups=context.coordinator.groups
        for g in groups {scene.rootNode.addChildNode(g)}
        let steel=UIColor(red:0.52,green:0.62,blue:0.76,alpha:1)
        let navy=UIColor(red:0.05,green:0.19,blue:0.55,alpha:1)
        let bronze=UIColor(red:0.98,green:0.43,blue:0.12,alpha:1)
        func add(_ i:Int,_ geo:SCNGeometry,_ x:Double,_ y:Double,_ z:Double,_ color:UIColor,_ axial:Bool=false,_ roll:Double=0){
            let piece=SCNNode(geometry:geo)
            piece.name=String(i)
            piece.position=SCNVector3(Float(x),Float(y),Float(z))
            if axial{piece.eulerAngles.z=Float.pi/2}else{piece.eulerAngles.x=Float(roll)}
            let mat=SCNMaterial()
            mat.diffuse.contents=color;mat.specular.contents=UIColor(white:0.56,alpha:1);mat.shininess=0.55
            geo.materials=[mat];groups[i].addChildNode(piece)
        }
        func box(_ w:CGFloat,_ h:CGFloat,_ d:CGFloat)->SCNBox{SCNBox(width:w,height:h,length:d,chamferRadius:0.025)}
        func ring(_ inner:CGFloat,_ r:CGFloat,_ h:CGFloat)->SCNTube{SCNTube(innerRadius:inner,outerRadius:r,height:h)}
        add(0,ring(1.05,1.19,2.38),0,0,0,navy,true)
        add(0,box(1.06,0.44,0.9),0,1.33,0,navy)
        add(0,box(1.14,0.12,0.95),0,1.59,0,UIColor(blue))
        add(1,ring(0.82,1.04,2.27),0,0,0,steel,true)
        for k in 0..<32{
            let a=Double(k)*Double.pi/16
            add(0,box(2.28,0.16,0.04),0,1.24*cos(a),1.24*sin(a),UIColor(blue),false,a)
        }
        for k in 0..<18{
            let a=Double(k)*Double.pi/9
            add(2,box(2.57,0.09,0.15),0,0.78*cos(a),0.78*sin(a),bronze,false,a)
            add(3,box(2.16,0.06,0.055),0,0.669*cos(a),0.669*sin(a),steel,false,a)
        }
        add(3,ring(0.18,0.66,2.13),0,0,0,UIColor.darkGray,true)
        add(4,SCNCylinder(radius:0.18,height:4.7),0.12,0,0,steel,true)
        for a in [-1.0,1.0]{
            add(2,SCNTorus(ringRadius:0.86,pipeRadius:0.115),a*1.25,0,0,bronze,true)
            add(3,ring(0.56,0.70,0.09),a*1.1,0,0,steel,true)
            add(0,box(2.42,0.16,0.44),0,-1.23,a*0.68,navy)
            add(5,ring(0.22,1.19,0.14),a*1.49,0,0,navy,true)
            add(5,ring(0.185,0.4,0.22),a*1.56,0,0,steel,true)
        }
        add(6,ring(0.18,0.33,0.25),-1.86,0,0,steel,true)
        for k in 0..<10{
            let a=Double(k)*Double.pi/5
            add(6,box(0.18,0.73,0.10),-1.86,0.66*cos(a),0.66*sin(a),UIColor.systemGray,false,a)
        }
        view.addGestureRecognizer(UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.tap(_:))))
        return view
    }
    func updateUIView(_ view:SCNView,context:Context){
        let coord=context.coordinator
        for (i,g) in coord.groups.enumerated(){
            let displacement:[Double]=[-2.38,-0.98,0.25,1.85,2.04,0,-1.92]
            g.position.x=Float(split*displacement[i])
            if i==5{for item in g.childNodes{item.position.x=(item.position.x>0 ? 1 : -1)*Float(1.50+split*2.7)}}
            g.opacity=(selected<0 || selected==i) ? 1:0.13
            if !coord.moving && rotating && [3,4,6].contains(i){
                g.runAction(.repeatForever(.rotateBy(x:CGFloat.pi*2,y:0,z:0,duration:4)))
            }
            if coord.moving && !rotating{g.removeAllActions()}
        }
        coord.moving=rotating
        view.pointOfView?.camera?.orthographicScale=5.8+split*4.8
    }
}
