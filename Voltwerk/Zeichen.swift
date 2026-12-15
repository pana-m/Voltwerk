import SwiftUI

struct Sign:View{
    let code:String
    var body:some View{Canvas{c,size in
        let scale=min(size.width/100,size.height/60)
        c.translateBy(x:size.width/2,y:size.height/2)
        c.scaleBy(x:scale,y:scale)
        func line(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ b:CGFloat){
            var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:a,y:b));c.stroke(p,with:.color(ink),style:StrokeStyle(lineWidth:2.1,lineCap:.round))
        }
        func dot(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat=2.5,_ fill:Bool=false){
            let path=Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
            if fill{c.fill(path,with:.color(ink))}else{c.stroke(path,with:.color(ink),lineWidth:2)}
        }
        func box(_ w:CGFloat,_ h:CGFloat){c.stroke(Path(CGRect(x:-w/2,y:-h/2,width:w,height:h)),with:.color(ink),lineWidth:2)}
        func ends(_ r:CGFloat){line(-45,0,-r,0);line(r,0,45,0)}
        func mark(_ t:String){c.draw(Text(t).font(.system(size:18,weight:.semibold)).foregroundColor(ink),at:.zero)}
        switch code{
        case "no","nc":
            ends(21);dot(-18,0);dot(18,0);line(-16,0,16,code=="no" ? -17:0)
            if code=="nc"{line(18,3,18,8)}
        case "swap","swapOn":
            line(-45,0,-21,0);dot(-18,0);line(-16,0,16,code=="swap" ? -14:14)
            for y:CGFloat in [-14,14]{dot(18,y);line(21,y,45,y)}
        case "crossOff","crossOn":
            box(46,45)
            for y:CGFloat in [-13,13]{line(-45,y,-23,y);line(23,y,45,y);line(-23,y,23,code=="crossOff" ? y:-y)}
        case "r","var","fuse":
            ends(19);box(38,16)
            if code=="fuse"{line(-19,0,19,0)}
            if code=="var"{line(-21,20,21,-20);line(21,-20,11,-18);line(21,-20,19,-10)}
        case "cap","cell":
            ends(5);line(-5,-19,-5,19)
            let a:CGFloat=code=="cell" ? 9:19
            line(5,-a,5,a)
        case "coil":
            ends(24)
            for i in 0..<4{
                var p=Path();p.addArc(center:CGPoint(x:-18+i*12,y:0),radius:6,startAngle:.degrees(180),endAngle:.degrees(360),clockwise:false)
                c.stroke(p,with:.color(ink),lineWidth:2)
            }
        case "amp","volt","motor","gen","bulb","ac":
            ends(18);dot(0,0,18)
            if code=="bulb"{line(-13,-13,13,13);line(-13,13,13,-13)}
            else{mark(["amp":"A","volt":"V","motor":"M","gen":"G","ac":"∿"][code] ?? "")}
        case "led","diode":
            ends(11);line(-11,-13,-11,13);line(-11,-13,11,0);line(-11,13,11,0);line(11,-13,11,13)
            if code=="led"{for x:CGFloat in [5,17]{line(x,-13,x+11,-24);line(x+11,-24,x+6,-24);line(x+11,-24,x+11,-19)}}
        case "relay":box(38,19);ends(19);mark("K")
        case "join":line(-40,0,40,0);line(0,-24,0,24);dot(0,0,4,true)
        case "over":
            line(0,-24,0,24);ends(7);var p=Path();p.addArc(center:.zero,radius:7,startAngle:.degrees(180),endAngle:.degrees(360),clockwise:false);c.stroke(p,with:.color(ink),lineWidth:2)
        case "earth":line(0,-24,0,3);line(-20,3,20,3);line(-13,10,13,10);line(-6,17,6,17)
        case "class2":box(43,43);box(24,24)
        case "and","or","xor":
            box(38,40);line(-45,-10,-19,-10);line(-45,10,-19,10);line(19,0,45,0);mark(code=="and" ? "&":code=="or" ? "≥1":"=1")
        default:break
        }
    }}
}

struct Calculation{
    let task:String,answer:Double,unit:String,why:String
    static let kinds=["Ohm","Spannungsfall","Impedanz","Effektivwert","Schlupf","Drehmoment","Drehstrom","Wirkungsgrad","Energie","Blindwiderstand","Parallelschaltung","Leistungsdreieck"]
    static func make(_ n:Int)->Self{
        let a=Double(Int.random(in:2...12)),b=Double(Int.random(in:3...9))
        let l=fmt(a),r=fmt(b),u=fmt(a*12),m=fmt(b*20)
        switch n{
        case 0:return Self(task:"An \(m) Ω liegen \(u) V. Bestimme den Strom in mA.",answer:a*12/(b*20)*1000,unit:"mA",why:"I = U / R. Teile \(u) durch \(m) und multipliziere für mA mit 1.000.")
        case 1:return Self(task:"Kupfer bei 20 °C, ρ = 0,0178 Ω·mm²/m, \(u) m einfacher Weg, 2,5 mm² und \(r) A Gleichstrom. Wie viel Spannung fällt ab?",answer:2*0.0178*a*12*b/2.5,unit:"V",why:"Hin- und Rückleiter zählen. ΔU = 2 · 0,0178 · \(u) · \(r) / 2,5.")
        case 2:return Self(task:"Eine RL-Reihe hat R = \(fmt(a*3)) Ω und Z = \(fmt(a*5)) Ω. Bestimme XL.",answer:4*a,unit:"Ω",why:"Z² = R² + XL². Subtrahiere R² und ziehe die Wurzel aus \(fmt(a*5))² − \(fmt(a*3))².")
        case 3:return Self(task:"Ein Sinussignal hat \(u) V Spitze. Wie groß ist der Effektivwert?",answer:a*12/sqrt(2.0),unit:"V",why:"Teile den Spitzenwert \(u) durch √2. Die Wärmeleistung ist proportional zum Quadrat der Spannung.")
        case 4:return Self(task:"Vierpoliger Motor, 50 Hz und \(fmt(1500-a*15)) min⁻¹ am Rotor. Berechne den Schlupf in Prozent.",answer:a,unit:"%",why:"Vier Pole ergeben p = 2. nₛ = 60 · 50 / 2 = 1.500. Die Differenz von \(fmt(a*15)) durch 1.500 teilen und mit 100 multiplizieren.")
        case 5:return Self(task:"Die Welle liefert \(l) kW bei 1.450 min⁻¹. Nutze den Faktor 9.550 für das Drehmoment.",answer:9550*a/1450,unit:"Nm",why:"M = 9.550 · \(l) / 1.450. Der Faktor berücksichtigt kW und die Umrechnung von Umdrehungen pro Minute.")
        case 6:return Self(task:"Symmetrische Drehstromlast, 400 V verkettet, \(l) A, cos φ = 0,8. Bestimme die Wirkleistung in kW.",answer:sqrt(3.0)*400*a*0.8/1000,unit:"kW",why:"P = √3 · 400 · \(l) · 0,8. Teile das Ergebnis in Watt durch 1.000.")
        case 7:return Self(task:"Ein Motor gibt \(l) kW bei 85 % Wirkungsgrad ab. Was nimmt er auf?",answer:a/0.85,unit:"kW",why:"η = P₂ / P₁. Die Aufnahme muss größer sein als die Abgabe. P₁ = \(l) / 0,85.")
        case 8:return Self(task:"Eine Last von \(r) kW läuft \(fmt(a*5)) Minuten. Bestimme die Energie.",answer:b*a/12,unit:"kWh",why:"Minuten durch 60 teilen. W = \(r) · \(fmt(a*5)) / 60.")
        case 9:return Self(task:"Eine ideale Spule hat \(m) mH. Wie groß ist XL bei 50 Hz?",answer:2*Double.pi*50*b*0.02,unit:"Ω",why:"XL = 2πfL. Setze \(m) / 1.000 H und 50 Hz ein.")
        case 10:return Self(task:"\(u) Ω und \(m) Ω liegen parallel. Berechne den Ersatzwiderstand.",answer:a*12*b*20/(12*a+20*b),unit:"Ω",why:"Produkt durch Summe. \(u) · \(m) / (\(u) + \(m)). Prüfe, ob das Ergebnis unter dem kleineren Einzelwert liegt.")
        default:return Self(task:"P = \(fmt(a*100)) W, Q = \(fmt(b*100)) var bei Sinusform. Wie groß ist S?",answer:hypot(a*100,b*100),unit:"VA",why:"P und Q stehen senkrecht. Ziehe die Wurzel aus \(fmt(a*100))² + \(fmt(b*100))².")
        }
    }
}
struct MathsView:View {
    @State private var n=0
    @State private var task=Calculation.make(0)
    @State private var text=""
    @State private var checked=false
    @State private var show=false
    @FocusState private var focused:Bool
    var input:Double?{Double(text.trimmingCharacters(in:.whitespacesAndNewlines).replacingOccurrences(of:",",with:"."))}
    func newTask(){task=Calculation.make(n);text="";checked=false;show=false;focused=false}
    var body:some View{
        Paper{
            Picker("Thema",selection:$n){ForEach(Calculation.kinds.indices,id:\.self){i in Text(Calculation.kinds[i]).tag(i)}}.pickerStyle(.menu).panel().onChange(of:n){newTask()}
            Text(task.task).font(.title3.bold()).panel()
            HStack{
                TextField("Ergebnis",text:$text).keyboardType(.decimalPad).focused($focused).onChange(of:text){checked=false}
                Text(task.unit).bold()
            }.panel()
            Text("Auf zwei Nachkommastellen runden. Keine Tausenderpunkte eingeben.").font(.footnote)
            Button{focused=false;checked=true}label:{Text("Prüfen").primary()}.disabled(input?.isFinite != true)
            if checked || show{
                let ok=abs((input ?? -1)-task.answer)<=0.005001
                Note(checked ? (ok ? "Richtig":"Prüfe den Rechenweg"):"Lösung",task.why+"\n\nErgebnis  "+fmt(task.answer)+" "+task.unit,ok ? sea:copper)
            }else{Button("Lösung anzeigen"){show=true;focused=false}.foregroundStyle(blue).frame(minHeight:44)}
            Button(action:newTask){Label("Neue Zahlen",systemImage:"shuffle").primary(ink)}
        }.navigationTitle("Rechenwerkstatt").navigationBarTitleDisplayMode(.inline)
    }
}
