import SwiftUI

struct LabLink:View{
    let key:String
    var body:some View{
        if let board=Circuit.get(key){
            NavigationLink{WiringPage(board:board)}label:{Row(board.name,"Selbst verdrahten","point.3.connected.trianglepath.dotted",sea)}
        }else if let model=Instrument.get(key){
            NavigationLink{InstrumentPage(model:model)}label:{Row(model.name,"Modell verändern","slider.horizontal.3",sea)}
        }
    }
}
struct Workshop:View{
    @State private var query=""
    var body:some View{
        Paper(1020){
            if query.isEmpty{
                NavigationLink{WiringHub()}label:{Row("Schaltungen bauen","8 Aufträge mit Funktionsprüfung","point.3.connected.trianglepath.dotted",sea)}
                NavigationLink{MotorView()}label:{Row("Motor zerlegen","3D-Modell mit Bauteilerklärung","cube.fill",copper)}
            }
            Text("Interaktive Modelle").font(.title2.bold())
            let models=Instrument.all.filter{query.isEmpty || ($0.name+$0.formula+$0.note).localizedStandardContains(query)}
            if models.isEmpty{Text("Kein passendes Modell gefunden.")}
            LazyVGrid(columns:[GridItem(.adaptive(minimum:290),spacing:12)],spacing:12){
                ForEach(models){m in
                    let field=book.lessons.first{$0.model==m.id}?.field ?? 1
                    NavigationLink{InstrumentPage(model:m)}label:{Row(m.name,m.formula,book.topic(field).icon,tintFor(field))}
                }
            }
        }.navigationTitle("Labor").searchable(text:$query,prompt:"Modell suchen")
    }
}
struct WiringHub:View{
    @EnvironmentObject var log:Logbook
    var body:some View{
        Paper{
            Text("Tippe zwei Klemmen an, um sie zu verbinden. Tippe dasselbe Paar erneut an, um die Leitung zu entfernen. Die Prüfung testet alle Schalterstellungen.").lineSpacing(3)
            ForEach(Circuit.boards){b in
                NavigationLink{WiringPage(board:b)}label:{Row(b.name,b.mission,"switch.2",sea,log.data.passed.contains(b.id))}
            }
            Note("Nur Simulation","Ideale Modellkontakte und eine virtuelle 12-V-Quelle. Keine Anschlussanleitung für eine reale Installation.",copper)
        }.navigationTitle("Verdrahten")
    }
}
struct WiringPage:View{
    let board:Circuit
    var body:some View{
        Paper(655){Text(board.mission).font(.headline);WireBoard(board:board)}.navigationTitle(board.name).navigationBarTitleDisplayMode(.inline)
    }
}
struct WireBoard:View{
    let board:Circuit
    var completed:(()->Void)?=nil
    @EnvironmentObject var log:Logbook
    @State private var wires=Set<Lead>()
    @State private var undo=[Set<Lead>]()
    @State private var pending:Int?
    @State private var mask=0
    @State private var message=""
    @State private var solved=false
    @State private var preview=false
    var displayed:Set<Lead>{preview ? board.example:wires}
    var result:Int{board.output(displayed,mask)}
    var height:CGFloat{CGFloat(board.count)*91+152}
    func loc(_ pin:Int,_ width:CGFloat)->CGPoint{
        let left:CGFloat=34,right=width-34
        if pin==0 || pin==1{return CGPoint(x:pin==0 ? left:right,y:38)}
        if pin==12 || pin==13{return CGPoint(x:pin==12 ? left:right,y:height-38)}
        for (row,i) in board.order.enumerated(){
            let ports=board.terminals[i]
            guard let idx=ports.firstIndex(of:pin) else{continue}
            let mid=CGFloat(row)*91+121
            if ports.count==2{return CGPoint(x:idx==0 ? left:right,y:mid)}
            let mirrored=ports.count==3 && i==1
            if ports.count==3 && idx==0{return CGPoint(x:mirrored ? right:left,y:mid)}
            let upper=ports.count==3 ? idx==1:idx%2==0
            let west=ports.count==3 ? mirrored:idx<2
            return CGPoint(x:west ? left:right,y:mid+(upper ? -22:22))
        }
        return .zero
    }
    var pins:[Int]{[0,1,12,13]+board.order.flatMap{board.terminals[$0]}}
    func pinTitle(_ pin:Int)->String{
        switch pin{
        case 0:return "+"
        case 1:return "−"
        case 12:return board.id==6 ? "A1":"1"
        case 13:return board.id==6 ? "A2":"2"
        default:
            for i in board.order{
                let t=board.terminals[i]
                if let k=t.firstIndex(of:pin){return t.count==3 ? ["C","A","B"][k]:String(k+1)}
            }
            return ""
        }
    }
    func save(){
        log.data.wires[board.id]=wires;pending=nil;message="";solved=false;mask=0
    }
    func pick(_ p:Int){
        guard !preview else{return}
        message=""
        if let start=pending{
            pending=nil
            guard p != start else{return}
            undo.append(wires)
            let lead=Lead(start,p)
            if wires.contains(lead){wires.remove(lead)}else{wires.insert(lead)}
            save()
        }else{pending=p}
    }
    func toggle(_ i:Int){
        message="";mask ^= (1<<i)
        if board.id==6{
            for _ in 0..<2{mask=board.output(displayed,mask)==1 ? mask|4:mask & 3}
        }
    }
    func component(_ r:Int,_ i:Int,_ width:CGFloat)->some View {
        let y=CGFloat(r)*91+121
        let type=board.terminals[i].count
        let on=mask & (1<<i) != 0
        let legend=type==4 ? "Kreuz":type==3 ? "Wechsler":(i==1 && [5,6].contains(board.id)) ? "Öffner":"Schließer"
        let sign=type==4 ? (on ? "crossOn":"crossOff"):type==3 ? (on ? "swapOn":"swap"):board.closed(i,mask) ? "nc":"no"
        return ZStack{
            RoundedRectangle(cornerRadius:14).fill(page).frame(width:width-18,height:82).position(x:width/2,y:y)
            Text(board.label(i)+" · "+legend).font(.caption.bold()).position(x:width/2,y:y-26)
            Sign(code:sign).scaleEffect(x:i==1 && type==3 ? -1:1,y:1).frame(width:94,height:48).position(x:width/2,y:y+8)
        }
    }
    func drawing(_ width:CGFloat)->some View{
        ZStack{
            RoundedRectangle(cornerRadius:20).fill(Color.white)
            ForEach(board.order.indices,id:\.self){r in component(r,board.order[r],width)}
            Text("12 V · DC").font(.headline.monospaced()).position(x:width/2,y:38)
            Label(board.id==6 ? (result==1 ? "K1 zieht an":"K1 aus"):(result==1 ? "E1 leuchtet":"E1 aus"),systemImage:board.id==6 ? "rectangle.compress.vertical":"lightbulb.fill")
                .font(.subheadline.bold()).foregroundStyle(result==1 ? copper:ink).padding(10).background(result==1 ? Color.orange.opacity(0.16):page,in:Capsule()).position(x:width/2,y:height-38)
            Canvas{context,_ in
                for lead in displayed.sorted(by:{$0.a*16+$0.b < $1.a*16+$1.b}){
                    let a=loc(lead.a,width),b=loc(lead.b,width)
                    var p=Path();p.move(to:a)
                    if abs(a.x-b.x)<1{
                        let dx:CGFloat=a.x<width/2 ? 10:width-10
                        p.addCurve(to:b,control1:CGPoint(x:dx,y:a.y),control2:CGPoint(x:dx,y:b.y))
                    }else{
                        let mid=(a.y+b.y)*0.5+(a.y==b.y ? 32:0)
                        p.addCurve(to:b,control1:CGPoint(x:a.x,y:mid),control2:CGPoint(x:b.x,y:mid))
                    }
                    context.stroke(p,with:.color(.white),lineWidth:6)
                    context.stroke(p,with:.color(lead.a==1 || lead.b==1 ? sea:blue),lineWidth:3.3)
                }
            }.allowsHitTesting(false)
            ForEach(pins,id:\.self){pin in
                Button{pick(pin)}label:{
                    Text(pinTitle(pin)).font(.caption.bold()).foregroundStyle(pending==pin ? Color.white:ink)
                        .frame(width:30,height:30).background(pending==pin ? blue:Color.white,in:Circle())
                        .overlay(Circle().stroke(pending==pin ? blue:ink,lineWidth:2))
                        .frame(width:44,height:44).contentShape(Rectangle())
                }.disabled(preview).accessibilityIdentifier("pin\(pin)").accessibilityLabel(terminalName(pin)).position(loc(pin,width))
            }
        }
    }
    func terminalName(_ p:Int)->String{
        let component=board.order.first{board.terminals[$0].contains(p)}.map{board.label($0)} ?? (p<2 ? "Quelle":(board.id==6 ? "K1":"E1"))
        return component+" "+pinTitle(p)
    }
    var body:some View{
        VStack(alignment:.leading,spacing:13){
            Text(preview ? "Musterlösung · Ansicht":pending==nil ? "Zwei Klemmen antippen · gleiches Paar löscht":"Jetzt den zweiten Anschluss wählen").font(.subheadline.bold()).foregroundStyle(blue)
            GeometryReader{geo in drawing(geo.size.width)}.frame(height:height)
            HStack(spacing:8){
                ForEach(board.order,id:\.self){i in
                    let active=mask & (1<<i) != 0
                    Button{toggle(i)}label:{
                        Text(board.label(i)+(active ? " · 1":" · 0")).font(.headline)
                            .frame(maxWidth:.infinity,minHeight:46).background(active ? blue:Color.white,in:RoundedRectangle(cornerRadius:12)).foregroundStyle(active ? Color.white:ink)
                    }.disabled(board.id==6 && i==2)
                }
            }
            if board.id==6{Text("Start und Stopp erneut antippen, um loszulassen. K1 folgt der Spule.").font(.footnote)}
            if !message.isEmpty{Note(solved ? "Gelöst":"Prüfbefund",message,solved ? sea:copper)}
            else if result<0{Text("Kurzschluss im Modell").foregroundStyle(copper).bold()}
            if !preview{
                Button{
                    pending=nil
                    if let bad=board.failure(wires){mask=bad.0;message=bad.1;solved=false}
                    else{message="Alle \(1<<board.count) Schaltzustände stimmen.";solved=true;log.data.passed.insert(board.id)}
                }label:{Label("Schaltung prüfen",systemImage:"checkmark.circle").primary()}
                if solved,let completed{Button(action:completed){Text("Befund auswerten").primary(sea)}}
                HStack{
                    Button{if let prior=undo.popLast(){wires=prior;save()}}label:{Label("Zurück",systemImage:"arrow.uturn.backward")}.disabled(undo.isEmpty)
                    Spacer()
                    Button{undo.append(wires);wires=[];save()}label:{Label("Neu",systemImage:"arrow.counterclockwise")}
                }.foregroundStyle(blue).frame(minHeight:44)
                if !wires.isEmpty{
                    DisclosureGroup("Leitungen (\(wires.count))"){
                        ForEach(wires.sorted{$0.a*16+$0.b<$1.a*16+$1.b},id:\.self){wire in
                            Button{undo.append(wires);wires.remove(wire);save()}label:{
                                HStack{Text(terminalName(wire.a)+"  ↔  "+terminalName(wire.b));Spacer();Image(systemName:"trash")}.frame(minHeight:44)
                            }
                        }
                    }.panel()
                }
                DisclosureGroup("Hinweis"){Text(board.hint).padding(.top)}.panel()
            }
            Button{preview.toggle();pending=nil;mask=0;message=""}label:{Text(preview ? "Zur eigenen Schaltung":"Musterlösung ansehen").frame(minHeight:44).foregroundStyle(blue)}
            Text("0 bedeutet unbetätigt, 1 betätigt. Kreuzende Leitungen sind nur an Klemmen verbunden. Reine Lernsimulation.").font(.footnote).foregroundStyle(.secondary)
        }.onAppear{wires=log.data.wires[board.id] ?? []}
    }
}
