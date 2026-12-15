import SwiftUI

struct InstrumentPage:View{
    let model:Instrument
    var body:some View {
        Paper(700){
            LabPanel(model:model)
            if model.id=="motor"{NavigationLink{MotorView()}label:{Row("Aufbau in 3D","Motor zerlegen","cube",copper)}}
            ForEach(book.lessons.filter{$0.model==model.id}){LessonLink(lesson:$0)}
        }.navigationTitle(model.name).navigationBarTitleDisplayMode(.inline)
    }
}
struct LabPanel:View{
    let model:Instrument,job:Job?
    var completed:(()->Void)?
    @State private var test:Experiment
    @State private var checked=false
    @State private var pause=false
    @Environment(\.accessibilityReduceMotion) var reduced
    init(model:Instrument,job:Job?=nil,completed:(()->Void)?=nil){
        self.model=model;self.job=job;self.completed=completed;_test=State(initialValue:Experiment(model))
    }
    func adjust(_ i:Int,_ value:Double){
        let d=model.dials[i]
        test.set(i,min(upper(i),max(d.low,value)))
        checked=false
    }
    func upper(_ i:Int)->Double{model.id=="solar" && i==2 ? min(test.x,test.y):model.dials[i].high}
    func control(_ i:Int)->some View{
        let d=model.dials[i]
        return VStack(spacing:4){
            HStack{
                Text(d.label).font(.subheadline.weight(.semibold))
                Spacer()
                Text(fmt(test.v[i])).font(.headline.monospacedDigit()).foregroundStyle(blue)
            }
            HStack(spacing:6){
                Button{adjust(i,test.v[i]-d.step)}label:{Image(systemName:"minus.circle.fill").frame(width:42,height:44)}.accessibilityLabel(d.label+" verringern")
                Slider(value:Binding(get:{test.v[i]},set:{adjust(i,$0)}),in:d.low...upper(i),step:d.step).accessibilityLabel(d.label)
                Button{adjust(i,test.v[i]+d.step)}label:{Image(systemName:"plus.circle.fill").frame(width:42,height:44)}.accessibilityLabel(d.label+" erhöhen")
            }.font(.title2).foregroundStyle(blue)
        }
    }
    var body:some View{
        VStack(alignment:.leading,spacing:14){
            VStack(spacing:13){
                HStack{
                    Text(model.name).font(.headline)
                    Spacer()
                    if model.id=="motor" && !reduced{
                        Button{pause.toggle()}label:{Image(systemName:pause ? "play.fill":"pause.fill").frame(width:44,height:44)}.accessibilityLabel(pause ? "Start":"Pause")
                    }
                    Button{test=Experiment(model);checked=false}label:{Image(systemName:"arrow.counterclockwise").frame(width:40,height:44)}.accessibilityLabel("Zurücksetzen")
                }
                TimelineView(.animation(minimumInterval:1.0/30,paused:model.id != "motor" || pause || reduced)){time in
                    Plot(e:test,time:reduced ? 1:time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:1200))
                }.frame(height:163).accessibilityHidden(true)
                LazyVGrid(columns:[GridItem(.adaptive(minimum:94),spacing:5)],spacing:8){
                    ForEach(test.values){val in
                        VStack(spacing:4){
                            Text(val.title).font(.caption).foregroundStyle(.secondary)
                            Text(val.display).font(.system(.headline,design:.rounded)).monospacedDigit().minimumScaleFactor(0.65).lineLimit(1)
                        }.frame(maxWidth:.infinity)
                    }
                }
            }.panel()
            VStack(spacing:8){ForEach(model.dials.indices,id:\.self){i in control(i)}}.panel()
            if let job,let completed{
                if checked && !test.matches(job){Note("Noch offen","Vergleiche die Vorgaben mit deinen Eingaben. Mit Plus und Minus stellst du die Werte genau ein.",copper)}
                Button{if test.matches(job){completed()}else{checked=true}}label:{Text("Messwerte prüfen").primary()}
            }
            Text(model.formula).font(.headline.monospaced()).foregroundStyle(blue).panel(mist)
            Text(model.note).lineSpacing(4).fixedSize(horizontal:false,vertical:true)
        }
    }
}
struct Plot:View{
    let e:Experiment,time:Double
    var body:some View{Canvas{context,size in draw(context,size)}}
    func draw(_ input:GraphicsContext,_ size:CGSize){
        let ctx=input
        let w=Double(size.width),h=Double(size.height)
        let x=e.x,y=e.y,z=e.z
        func line(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ color:Color=ink,_ width:Double=2,_ dashed:Bool=false){
            var p=Path();p.move(to:CGPoint(x:a,y:b));p.addLine(to:CGPoint(x:c,y:d))
            ctx.stroke(p,with:.color(color),style:StrokeStyle(lineWidth:width,lineCap:.round,dash:dashed ? [4,5]:[]))
        }
        func label(_ text:String,_ a:Double,_ b:Double,_ color:Color=ink){
            ctx.draw(Text(text).font(.system(size:12,weight:.semibold,design:.rounded)).foregroundColor(color),at:CGPoint(x:a,y:b))
        }
        func disk(_ a:Double,_ b:Double,_ r:Double,_ col:Color){
            ctx.fill(Path(ellipseIn:CGRect(x:a-r,y:b-r,width:r*2,height:r*2)),with:.color(col))
        }
        func bar(_ top:Double,_ fraction:Double,_ name:String,_ color:Color){
            label(name,w/2,top)
            let box=CGRect(x:9,y:top+12,width:w-18,height:13)
            ctx.fill(Path(roundedRect:box,cornerRadius:6),with:.color(page))
            let part=CGRect(x:9,y:top+12,width:(w-18)*max(0,min(1,fraction)),height:13)
            ctx.fill(Path(roundedRect:part,cornerRadius:6),with:.color(color))
        }
        func grid(){
            for i in 0...10{let u=8+(w-16)*Double(i)/10;line(u,10,u,h-20,ink.opacity(0.08),1)}
            for i in 0...6{let v=10+(h-30)*Double(i)/6;line(8,v,w-8,v,ink.opacity(0.08),1)}
        }
        switch e.id{
        case "motor":
            let cx=w/2,cy=h/2
            disk(cx,cy,76,mist);disk(cx,cy,63,.white);disk(cx,cy,47,ink)
            for i in 0..<12{
                let a=Double(i)*Double.pi/6
                disk(cx+69*cos(a),cy+69*sin(a),4.3,i%2==0 ? copper:blue)
            }
            let angle=2*Double.pi*time*(x/y)/90
            let t=angle*(1-z/100)
            for i in 0..<12{
                let a=t+Double(i)*Double.pi/6
                disk(cx+38*cos(a),cy+38*sin(a),3,Color.white.opacity(0.6))
            }
            line(cx,cy,cx+57*cos(angle),cy+57*sin(angle),blue,5)
            line(cx,cy,cx+42*cos(t),cy+42*sin(t),Color.orange,5)
            disk(cx,cy,7,.white)
            label("Feld",28,34,blue);label("Rotor",w-32,h-34,copper)
        case "three","wave":
            grid();let origin=h/2-5,amp=63*x/250
            line(8,origin,w-8,origin,ink.opacity(0.4),1)
            for n in 0..<(e.id=="wave" ? 1:3){
                var p=Path()
                for i in 0...240{
                    let f=Double(i)/240
                    let phase=2*Double.pi*(0.04*y*f-Double(n)/3)
                    let pt=CGPoint(x:8+f*(w-16),y:origin-amp*sin(phase))
                    if i==0{p.move(to:pt)}else{p.addLine(to:pt)}
                }
                ctx.stroke(p,with:.color(palette[n]),lineWidth:2.4)
            }
            if e.id=="wave"{for a in [-1.0,1.0]{let py=origin+a*amp/sqrt(2.0);line(8,py,w-8,py,sea,1.4,true)}}
            label("0",12,h-8);label("20 ms",w/2,h-8);label("40 ms",w-27,h-8)
        case "ohm","rc":
            grid();let base=h-23
            line(12,base,w-12,base);line(12,base,12,10)
            func point(_ f:Double)->CGPoint{
                let a=e.id=="rc" ? 1-exp(-10000*f/(x*y)):f*min(1.0,120/y)
                return CGPoint(x:12+f*(w-24),y:base-a*(base-12))
            }
            var path=Path();path.move(to:point(0))
            for n in 1...150{path.addLine(to:point(Double(n)/150))}
            ctx.stroke(path,with:.color(blue),lineWidth:3)
            let p=point(e.id=="rc" ? z/10:x/48)
            disk(p.x,p.y,5,copper)
            label(e.id=="rc" ? "10 s":"48 V",w-30,h-9);label(e.id=="rc" ? "12 V":fmt(max(400,48000/y))+" mA",51,11)
        case "power","imp":
            grid()
            let q=e.id=="power" ? y:y-z
            let scale=min((w-85)/x,98/max(abs(q),1)),u=26+x*scale
            let base=q>=0 ? 132.0:28.0,endpoint=base-q*scale
            let power=e.id=="power"
            line(26,base,u,base,blue,3);line(u,base,u,endpoint,copper,3);line(26,base,u,endpoint,sea,3)
            label(power ? "P":"R",(26+u)/2,base+(q>=0 ? 15:-15),blue)
            label(power ? "Q":"X",u+14,(base+endpoint)/2,copper)
            label(power ? "S":"Z",(26+u)/2,(base+endpoint)/2+(q>=0 ? -15:15),sea)
        case "star":
            for j in 0..<2{
                let cx=w*(j==0 ? 0.25:0.75)
                for i in 0..<3{
                    let a=Double(i)*2*Double.pi/3-Double.pi/2
                    let b=a+2*Double.pi/3
                    let ax=cx+49*cos(a),ay=72+49*sin(a)
                    line(ax,ay,j==0 ? cx:cx+49*cos(b),j==0 ? 72:72+49*sin(b),palette[i],4)
                    disk(ax,ay,5,ink)
                }
                label(j==0 ? "Stern Y":"Dreieck Δ",cx,140)
            }
        case "tank":
            let a=CGRect(x:w*0.22,y:7,width:w*0.47,height:145)
            ctx.stroke(Path(roundedRect:a,cornerRadius:8),with:.color(ink),lineWidth:2)
            let f=140*x/100
            ctx.fill(Path(CGRect(x:a.minX+3,y:149-f,width:a.width-6,height:f)),with:.color(blue.opacity(0.32)))
            for t in [25.0,75.0]{let b=149-140*t/100;line(a.minX,b,a.maxX,b,ink,1,true);label(fmt(t)+" %",a.maxX+28,b)}
            disk(w*0.1,80,13,e.pumping ? sea:ink.opacity(0.2))
            label(e.pumping ? "An":"Aus",w*0.1,106)
        case "timer":
            for (i,key) in ["IN","Q"].enumerated(){
                let b=Double(i)*65+64
                line(30,b,w-10,b,ink.opacity(0.2),1)
                let start=i==0 ? 0:z
                if start<y{
                    let l=30+(w-40)*start/15,r=30+(w-40)*y/15
                    line(l,b,l,b-42,blue);line(l,b-42,r,b-42,blue,3);line(r,b-42,r,b,blue)
                }
                label(key,13,b-20)
            }
            let a=30+(w-40)*x/15;line(a,12,a,136,copper,2);label("15 s",w-22,149)
        case "logic":
            for (i,r) in e.values.enumerated(){let a=w*(Double(i)+0.5)/3;disk(a,74,30,r.value>0 ? sea:page);label(r.title,a,74,r.value>0 ? .white:ink);label(r.value>0 ? "EIN":"AUS",a,125)}
        case "rcd":
            let cx=w*0.48
            disk(cx,77,66,mist);disk(cx,77,50,.white)
            line(14,55,w-14,55,blue,4);line(14,102,w-14,102,sea,4)
            label("Hin   "+fmt(x)+" A   →",cx,39,blue);label("←   "+fmt(x-y/1000,3)+" A   Rück",cx,118,sea)
            label("Δ  "+fmt(y)+" mA",cx,78,y>=z ? copper:ink)
        case "ip":
            for i in 0..<32{let pos=Double(i%16),row=Double(i/16);let a=CGRect(x:pos*w/16+1,y:25+row*49,width:w/16-3,height:42);ctx.fill(Path(roundedRect:a,cornerRadius:3),with:.color(Double(i)<x ? blue:sea))}
            label("\(Int(x)) Netzbits",w/4,140,blue);label("\(32-Int(x)) Hostbits",w*0.75,140,sea)
        case "solar":
            bar(21,z/x,"Eigenverbrauch · Anteil an Erzeugung",blue);bar(94,z/y,"Autarkie · Anteil am Bedarf",sea)
        case "charge":
            bar(22,y/x,"Gebäude · "+fmt(y)+" kW",y>x ? copper:blue);bar(91,1-y/x,"Zum Laden · "+fmt(max(0,x-y))+" kW",sea)
        case "sensor":bar(24,x/20,"Strom bezogen auf 20 mA",blue);bar(94,(x-4)/16,"Druck bezogen auf Endwert",sea)
        case "light":
            let n=Int(z),cols=min(n,6),rows=(n+cols-1)/cols
            for i in 0..<n{
                let a=w*(Double(i%cols)+0.5)/Double(cols),b=h*(Double(i/cols)+0.5)/Double(rows)
                disk(a,b,18+min(19,y/300),Color.orange.opacity(min(0.45,y/x/1500)))
                disk(a,b,8,copper)
            }
        case "line":
            bar(26,x/100,"Einfacher Weg · "+fmt(x)+" m",blue)
            bar(96,x/100,"Rückweg · "+fmt(x)+" m",sea)
        default:
            let r=e.values
            var a=r[0].value,b=r[1].value
            var la=r[0].title+" · "+r[0].display,lb=r[1].title+" · "+r[1].display
            switch e.id{
            case "battery":a=x;la="Vor Verlusten · "+fmt(x)+" kWh"
            case "heat":b=z;lb="Energie in einer Stunde · "+fmt(z)+" kWh"
            case "loop":b=x;lb="Vergleich bei 1 Ω · "+fmt(b)+" A"
            case "trafo":b=x;lb="Primär · "+fmt(x)+" V"
            case "level":b=x;lb="Eingang · "+fmt(x)+" dBµV"
            case "meter":a=x;b=y;la="Referenz · "+fmt(x)+" V";lb="Anzeige · "+fmt(y)+" V"
            case "eff":b=x;lb="Welle · "+fmt(x)+" kW"
            default:break
            }
            let limit=max(abs(a),abs(b),0.01)
            bar(24,abs(a)/limit,la,blue);bar(92,abs(b)/limit,lb,sea)
        }
    }
}
