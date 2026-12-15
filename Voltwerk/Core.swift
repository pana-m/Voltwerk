import Foundation

struct Course:Decodable {
    let topics:[Topic], lessons:[Lesson], jobs:[Job], terms:[Term], sources:[Source]
    static func decode(_ url:URL) throws -> Course { try JSONDecoder().decode(Course.self,from:Data(contentsOf:url)) }
    func topic(_ id:Int)->Topic {topics[id-1]}
    func lesson(_ id:String)->Lesson {lessons.first{$0.id==id}!}
    func units(_ field:Int)->[Lesson]{lessons.filter{$0.field==field}}
}
struct Topic:Decodable,Identifiable {
    let id:Int,title:String,subtitle:String,year:Int,hours:Int,icon:String
    var tag:String { id<14 ? "LF \(id)" : (id==14 ? "WiSo":"Berufsschule") }
}
struct Lesson:Decodable,Identifiable {
    let id:String,field:Int,title:String,core:String,why:String,example:String,trap:String,question:String,choices:[String],answer:String,model:String,formula:String
}
struct Job:Decodable,Identifiable {
    let id:Int,title:String,story:String,question:String,choices:[String],answer:String,hint:String,model:String,task:String,result:String,lessonID:String,target:[Double]
}
struct Term:Decodable,Identifiable {
    let title:String,group:String,meaning:String,example:String,lesson:String,symbol:String
    var id:String {group+title}
}
struct Source:Decodable,Identifiable {
    let title:String,url:String,fields:[Int]
    var id:String {url}
}
func fmt(_ number:Double,_ digits:Int=2)->String {
    number.formatted(.number.locale(Locale(identifier:"de_DE")).precision(.fractionLength(0...digits)))
}
struct Lead:Hashable,Codable {
    let a:Int,b:Int
    init(_ x:Int,_ y:Int){a=min(x,y);b=max(x,y)}
}
struct Circuit:Identifiable {
    let id:Int,name:String,mission:String,hint:String,solution:[[Int]]
    static let boards:[Circuit] = [
        .init(id:0,name:"Ausschaltung",mission:"S1 schaltet E1. Lege auch den Rückweg.",hint:"Quelle, Kontakt und Lampe bilden eine geschlossene Masche.",solution:[[0,2],[3,12],[13,1]]),
        .init(id:1,name:"UND-Schaltung",mission:"E1 braucht beide geschlossenen Schalter.",hint:"Hintereinander kann jeder Kontakt den Weg unterbrechen.",solution:[[0,2],[3,5],[6,12],[13,1]]),
        .init(id:2,name:"ODER-Schaltung",mission:"S1 oder S2 genügt. Auch beide gemeinsam schalten ein.",hint:"Verbinde die beiden Anfänge und Enden der Schalter jeweils zu einem Knoten.",solution:[[0,2],[2,5],[3,6],[6,12],[13,1]]),
        .init(id:3,name:"Wechselschaltung",mission:"Jeder Schalter ändert den Lichtzustand, egal wie der andere steht.",hint:"Verbinde die beiden Wege A und B der Wechsler. C steht für den gemeinsamen Kontakt.",solution:[[0,2],[3,6],[4,7],[5,12],[13,1]]),
        .init(id:4,name:"Kreuzschaltung",mission:"Schalte E1 von drei Stellen. Jeder Wechsel muss das Licht umschalten.",hint:"Zwischen den Wechslern liegen die vier Klemmen des Kreuzschalters. Er vertauscht beide Wege.",solution:[[0,2],[3,8],[4,9],[10,6],[11,7],[5,12],[13,1]]),
        .init(id:5,name:"Sperrkontakt",mission:"E1 leuchtet nur bei eingeschaltetem S1 und unbetätigtem S2.",hint:"Ein Öffner lässt Strom in Grundstellung passieren. Beide Kontakte müssen den Weg freigeben.",solution:[[0,2],[3,5],[6,12],[13,1]]),
        .init(id:6,name:"Selbsthaltung",mission:"Start zieht K1 an. Nach Loslassen bleibt K1 an. Stopp unterbricht auch bei gedrücktem Start.",hint:"Stopp liegt im gemeinsamen Weg. Der Hilfskontakt von K1 bildet einen zweiten Weg parallel zu Start.",solution:[[0,5],[6,2],[2,8],[3,9],[9,12],[13,1]]),
        .init(id:7,name:"Sammelruf mit Freigabe",mission:"S3 gibt frei. Dann muss S1 oder S2 zum Einschalten genügen.",hint:"S3 liegt in Reihe mit einem parallelen Kontaktpaar.",solution:[[0,8],[9,2],[2,5],[3,6],[6,12],[13,1]])
    ]
    static func get(_ key:String)->Circuit? { boards.first{"w:\($0.id)"==key} }
    var count:Int { id==0 ? 1:([4,6,7].contains(id) ? 3:2) }
    var order:[Int] {id==4 ? [0,2,1]:Array(0..<count)}
    var terminals:[[Int]]{
        if id==4{return [[2,3,4],[5,6,7],[8,9,10,11]]}
        if id==3{return [[2,3,4],[5,6,7]]}
        return [[2,3],[5,6],[8,9]]
    }
    func label(_ i:Int)->String{
        if id==6{return ["Start","Stopp","K1"][i]}
        if id==4{return ["S1","S3","S2"][i]}
        return "S\(i+1)"
    }
    func closed(_ i:Int,_ mask:Int)->Bool{
        let active = mask & (1<<i) != 0
        return i==1 && (id==5 || id==6) ? !active:active
    }
    func internalLinks(_ mask:Int)->[Lead]{
        var links=[Lead]()
        for i in order {
            let t=terminals[i],on=closed(i,mask)
            if t.count==2 {if on {links.append(Lead(t[0],t[1]))}}
            else if t.count==3 {links.append(Lead(t[0],t[on ? 2:1]))}
            else {links += [Lead(8,on ? 11:10),Lead(9,on ? 10:11)]}
        }
        return links
    }
    // Merge conducting ends into nodes before testing the single load.
    func output(_ leads:Set<Lead>,_ mask:Int)->Int{
        var node=Array(0..<14)
        for link in Array(leads)+internalLinks(mask){
            let a=node[link.a],b=node[link.b]
            if a != b {for i in node.indices where node[i]==b {node[i]=a}}
        }
        if node[0]==node[1]{return -1}
        return Set([node[12],node[13]])==Set([node[0],node[1]]) ? 1:0
    }
    func expects(_ mask:Int)->Bool{
        let a=mask & 1 != 0,b=mask & 2 != 0,c=mask & 4 != 0
        switch id {
        case 0:return a
        case 1:return a && b
        case 2:return a || b
        case 3:return a==b
        case 4:return (a==b) != c
        case 5:return a && !b
        case 6:return (a || c) && !b
        default:return (a || b) && c
        }
    }
    var example:Set<Lead>{Set(solution.map{Lead($0[0],$0[1])})}
    func failure(_ wires:Set<Lead>)->(Int,String)?{
        let inverted=(id==3 || id==4) && output(wires,0)==0
        for state in 0..<(1<<count){
            let observed=output(wires,state), required=expects(state) != inverted
            let conditions=order.map{i in label(i)+(state & (1<<i)==0 ? " 0":" 1")}.joined(separator:" · ")
            if observed<0{return (state,conditions+"\nKurzschluss. Ein direkter Weg verbindet Plus und Minus ohne Verbraucher.")}
            if (observed==1) != required {return (state,conditions+(required ? "\nDer Weg durch den Verbraucher fehlt.":"\nDer Verbraucher muss aus bleiben. Ist ein Kontakt überbrückt?"))}
        }
        return nil
    }
}
struct Dial {
    let label:String,initial:Double,low:Double,high:Double,step:Double
    init(_ label:String,_ initial:Double,_ low:Double,_ high:Double,_ step:Double=1){self.label=label;self.initial=initial;self.low=low;self.high=high;self.step=step}
}
struct Measure:Identifiable {
    let title:String,value:Double,unit:String
    var id:String{title}
    init(_ t:String,_ v:Double,_ u:String=""){title=t;value=v;unit=u}
    var display:String{fmt(value,["A","s","Ω"].contains(unit) ? 4:2)+" "+unit}
}
struct Instrument:Identifiable {
    let id:String,name:String,formula:String,dials:[Dial],note:String
    let compute:(Double,Double,Double)->[Measure]
    init(_ id:String,_ name:String,_ formula:String,_ dials:[Dial],_ note:String,_ f:@escaping(Double,Double,Double)->[Measure]){
        self.id=id;self.name=name;self.formula=formula;self.dials=dials;self.note=note;compute=f
    }
    func readings(_ v:[Double])->[Measure]{let a=v+[0,0];return compute(a[0],a[1],a[2])}
    static func get(_ key:String)->Instrument?{all.first{$0.id==key}}
    static let all:[Instrument]=[
        Instrument("motor","Drehfeld & Schlupf","nₛ = 60 · f / p     n = nₛ · (1 − s)",[Dial("Frequenz · Hz",50,10,80),Dial("Polpaare",2,1,6),Dial("Schlupf · %",8,0,20)],"Blau zeigt das Drehfeld, Orange den Rotor in Zeitlupe. Bei s = 0 entsteht im Käfig stationär kein Antriebsmoment."){x,y,z in
            let n=60*x/y
            return [Measure("Drehfeld",n,"min⁻¹"),Measure("Rotor",n*(1-z/100),"min⁻¹"),Measure("Abstand",n*z/100,"min⁻¹")]},
        Instrument("wave","Sinus & Effektivwert","Û = √2 · Ueff     T = 1 / f",[Dial("Effektivwert · V",230,10,250,5),Dial("Frequenz · Hz",50,10,100,5)],"Das Zeitfenster ist 40 ms breit. Erhöhe f und zähle die Perioden. Die gestrichelten Linien zeigen ±Ueff."){x,y,_ in [Measure("Spitze",sqrt(2.0)*x,"V"),Measure("Periode",1000/y,"ms")]},
        Instrument("three","Drei Phasen","ULL = √3 · UStrang",[Dial("Strangspannung · V",230,10,250,5),Dial("Frequenz · Hz",50,10,100,5)],"Die drei Kurven sind um 120° versetzt. Bei symmetrischer sinusförmiger Last kompensieren sich die Ströme im Sternpunkt."){x,y,_ in [Measure("Verkettet",sqrt(3.0)*x,"V"),Measure("Versatz",1000/(3*y),"ms")]},
        Instrument("ohm","Ohmsches Gesetz","I = U / R     P = U · I",[Dial("Spannung · V",6,1,48),Dial("Widerstand · Ω",100,10,1000,10)],"Der Punkt auf der Kennlinie wandert mit der Spannung. Die Steigung hängt vom Leitwert 1/R ab."){x,y,_ in [Measure("Strom",1000*x/y,"mA"),Measure("Leistung",x*x/y,"W")]},
        Instrument("series","Reihenschaltung","I = U / (R₁ + R₂)",[Dial("Quelle · V",12,1,48),Dial("R₁ · Ω",100,10,500,10),Dial("R₂ · Ω",200,10,500,10)],"Beide Widerstände führen denselben Strom. Die Spannung teilt sich proportional zu den Widerständen."){x,y,z in [Measure("U₁",x*y/(y+z),"V"),Measure("U₂",x*z/(y+z),"V"),Measure("Strom",1000*x/(y+z),"mA")]},
        Instrument("parallel","Parallelschaltung","Iges = U/R₁ + U/R₂",[Dial("Quelle · V",12,1,48),Dial("R₁ · Ω",120,10,500,10),Dial("R₂ · Ω",60,10,500,10)],"Beide Widerstände haben dieselbe Spannung. Der kleinere führt den größeren Teilstrom."){x,y,z in [Measure("I₁",1000*x/y,"mA"),Measure("I₂",1000*x/z,"mA"),Measure("Ersatz",y*z/(y+z),"Ω")]},
        Instrument("rc","Kondensator laden","UC = U · (1 − e^(−t/τ))",[Dial("R · kΩ",10,1,20),Dial("C · µF",100,10,200,10),Dial("Zeit · s",1,0,10,0.1)],"Die Quelle hat 12 V. Nach einer Zeitkonstante sind rund 63 % erreicht."){x,y,z in [Measure("τ",x*y/1000,"s"),Measure("Spannung",12*(1-exp(-1000*z/(x*y))),"V")]},
        Instrument("imp","Widerstandsdreieck","Z = √(R² + (XL − XC)²)",[Dial("R · Ω",30,1,100),Dial("XL · Ω",60,0,100),Dial("XC · Ω",20,0,100)],"Ein nach unten weisender Blindanteil kennzeichnet kapazitives Verhalten."){x,y,z in [Measure("Z",hypot(x,y-z),"Ω"),Measure("φ",atan2(y-z,x)*180/Double.pi,"°"),Measure("X",y-z,"Ω")]},
        Instrument("power","Leistungsdreieck","S = √(P² + Q²)",[Dial("P · W",800,50,2000,50),Dial("Q · var",600,-1500,1500,50)],"Sinusmodell. Das senkrechte Stück ist die Blindleistung. Verringere Q und beobachte den Leistungsfaktor."){x,y,_ in [Measure("S",hypot(x,y),"VA"),Measure("cos φ",x/hypot(x,y)),Measure("φ",atan2(y,x)*180/Double.pi,"°")]},
        Instrument("star","Stern oder Dreieck","UY = ULL / √3     UΔ = ULL",[Dial("Außenleiterspannung · V",400,100,700,10)],"Vergleiche die Spannungen pro Wicklung mit dem Typenschild."){x,_,_ in [Measure("Stern",x/sqrt(3.0),"V"),Measure("Dreieck",x,"V")]},
        Instrument("rcd","Differenzstrom","IΔ = |Ihin − Irück|",[Dial("Hinstrom · A",5,1,16),Dial("Fehlender Anteil · mA",10,0,100),Dial("Vergleich · mA",30,10,100,10)],"Einphasiges Modell bei gleichartigem Stromverlauf. Der Vergleichswert simuliert keine Schutzkennlinie."){x,y,z in [Measure("Rückstrom",x-y/1000,"A"),Measure("Differenz",y,"mA"),Measure("Anteil",100*y/z,"%")]},
        Instrument("loop","Fehlerschleife","Ik ≈ U₀ / Zs",[Dial("U₀ · V",230,24,240),Dial("Zs · Ω",2,0.1,5,0.1)],"Vereinfachte TN-Rechnung ohne Zuschläge. Ein größerer Widerstand begrenzt den Fehlerstrom. Kein Auslegungsnachweis."){x,y,_ in [Measure("Fehlerstrom",x/y,"A"),Measure("Impedanz",y,"Ω")]},
        Instrument("line","Spannungsfall","ΔU = 2 · ρ · l · I / A",[Dial("Länge · m",20,1,100),Dial("Strom · A",10,1,30),Dial("Querschnitt · mm²",2.5,0.5,10,0.5)],"Gleichstrom mit Kupfer bei 20 °C, ρ = 0,0178 Ω·mm²/m. Einfache Länge eintragen."){x,y,z in let r=0.0356*x/z;return [Measure("ΔU",r*y,"V"),Measure("Verlust",r*y*y,"W"),Measure("Schleife",r,"Ω")]},
        Instrument("ip","IPv4-Subnetz","Adressen = 2^(32 − Präfix)",[Dial("Präfixlänge",24,16,30)],"Die Farben trennen Netzbits und Hostbits. Für die verwendeten Präfixe entfallen Netzadresse und Broadcast."){x,_,_ in let n=pow(2.0,32-x);return [Measure("Nutzbar",n-2,"Hosts"),Measure("Gesamt",n,"Adressen")]},
        Instrument("sensor","Analoge Messkette","x = (I − 4) / 16 · Endwert",[Dial("Signal · mA",12,4,20,0.5),Dial("Endwert · bar",100,20,400,20)],"Linearer Drucksensor mit Messbereich ab null. Der elektrische Nullpunkt liegt bei 4 mA."){x,y,_ in [Measure("Druck",(x-4)*y/16,"bar"),Measure("Messspanne",(x-4)*100/16,"%")]},
        Instrument("tank","Füllstand & Hysterese","Ein ≤ 25 %     Aus ≥ 75 %",[Dial("Pegel · %",50,0,100)],"Ziehe den Pegel nach unten, dann nach oben. Im Zwischenbereich bleibt der Zustand erhalten. Der Pegel wird von dir vorgegeben."){x,_,_ in [Measure("Füllstand",x,"%")]},
        Instrument("logic","Logikgatter","UND · ODER · XOR",[Dial("Eingang A",0,0,1),Dial("Eingang B",1,0,1)],"XOR wird nur bei unterschiedlichen Werten wahr."){x,y,_ in [Measure("UND",x*y),Measure("ODER",max(x,y)),Measure("XOR",abs(x-y))]},
        Instrument("timer","Einschaltverzögerung","Q = IN und t ≥ PT",[Dial("Zeitpunkt · s",3,0,15,0.5),Dial("Impulslänge · s",8,1,15),Dial("Verzögerung · s",5,1,10)],"Ein einzelner Impuls beginnt bei 0 s. Nach dem Impuls setzt TON sofort zurück. Die Zykluszeit wird vernachlässigt."){x,y,z in [Measure("IN",x<y ? 1:0),Measure("Q",x<y && x>=z ? 1:0),Measure("ET",x<y ? min(x,z):0,"s")]},
        Instrument("eff","Motorleistung","P₁ = P₂ / η     M = 9.550 · P₂ / n",[Dial("Wellenleistung · kW",4,0.5,20,0.5),Dial("Wirkungsgrad · %",80,40,100),Dial("Drehzahl · min⁻¹",1440,100,3600,10)],"Die Differenz zwischen Aufnahme und Abgabe wird überwiegend zu Wärme. Für M wird P₂ in kW eingesetzt."){x,y,z in [Measure("P₁",x*100/y,"kW"),Measure("Moment",9550*x/z,"Nm"),Measure("Verlust",x*100/y-x,"kW")]},
        Instrument("level","Antennenpegel","Lout = Lin + G − D",[Dial("Eingang · dBµV",60,40,90),Dial("Dämpfung · dB",5,0,30),Dial("Gewinn · dB",0,0,30)],"Pegel in dBµV, Gewinn und Verlust in dB. Das Modell bewertet keine Signalqualität."){x,y,z in [Measure("Ausgang",x-y+z,"dBµV"),Measure("Änderung",z-y,"dB")]},
        Instrument("light","Lichtplanung","Em = n · Φ · 0,6 · 0,8 / A",[Dial("Fläche · m²",24,10,100),Dial("Je Leuchte · lm",3000,500,6000,100),Dial("Leuchten",4,1,24)],"Nutzungsgrad 0,6 und Wartungsfaktor 0,8 sind vorgegeben. Ergebnis ist der rechnerische Mittelwert."){x,y,z in [Measure("Mittelwert",y*z*0.48/x,"lx"),Measure("Nutzlichtstrom",y*z*0.48,"lm")]},
        Instrument("heat","Warmwasser","Q ≈ m · 1,163 · ΔT",[Dial("Masse · kg",50,10,200,5),Dial("Erwärmung · K",40,5,70,5),Dial("Leistung · kW",2,1,24)],"Wasser mit etwa 1 kg/l. Ohne Wärmeverluste, bei konstanter wirksamer Heizleistung."){x,y,z in let q=x*y*1.163/1000;return [Measure("Wärme",q,"kWh"),Measure("Dauer",60*q/z,"min")]},
        Instrument("trafo","Transformator","U₂ = U₁ · N₂ / N₁",[Dial("Primär · V",230,10,250,5),Dial("N₁",1000,100,2000,50),Dial("N₂",100,50,2000,50)],"Einphasiger idealer Trafo ohne Verluste. Verdopple die sekundäre Windungszahl bei gleicher Primärspannung."){x,y,z in [Measure("Sekundär",x*z/y,"V"),Measure("Übersetzung",y/z,": 1")]},
        Instrument("solar","Solarbilanz","Bezug = Bedarf − direkt genutzt",[Dial("Erzeugung · kWh",5000,500,10000,100),Dial("Bedarf · kWh",3500,500,10000,100),Dial("Direkt genutzt · kWh",1000,0,10000,100)],"Ohne Speicher. Direkte Nutzung ist höchstens so groß wie Erzeugung und Bedarf."){x,y,z in [Measure("Eigenanteil",100*z/x,"%"),Measure("Autarkie",100*z/y,"%"),Measure("Bezug",y-z,"kWh")]},
        Instrument("battery","Speicherlaufzeit","t = E · η / P",[Dial("Energie · kWh",8,1,20),Dial("Wirkungsgrad · %",90,50,100),Dial("Last · kW",1.8,0.1,10,0.1)],"Verfügbare Energie vor Entladeverlusten. Konstante Last ohne Leistungsgrenze."){x,y,z in [Measure("Laufzeit",x*y/100/z,"h"),Measure("Nutzbar",x*y/100,"kWh")]},
        Instrument("charge","Ladebudget","P je Auto = Restleistung / Anzahl",[Dial("Gesamt · kW",30,10,100),Dial("Gebäude · kW",10,0,80),Dial("Autos",1,1,10)],"Gleichmäßige Verteilung. Negative Reserven bedeuten eine bereits zu hohe Gebäudelast."){x,y,z in [Measure("Pro Auto",max(0,x-y)/z,"kW"),Measure("Reserve",x-y,"kW")]},
        Instrument("cost","Angebot","Brutto = (Material + Stunden · Satz) · 1,19",[Dial("Material · €",200,0,1000,10),Dial("Arbeitszeit · h",3,0.5,12,0.5),Dial("Satz · €/h",60,10,150,5)],"Rechenfall mit 19 % Umsatzsteuer und Nettopreisen. Gemeinkosten und Gewinn seien im Satz enthalten."){x,y,z in let n=x+y*z;return [Measure("Brutto",n*1.19,"€"),Measure("Netto",n,"€"),Measure("Steuer",n*0.19,"€")]},
        Instrument("meter","Messabweichung","δ = (Anzeige − Referenz) / Referenz",[Dial("Referenz · V",10,1,50,0.1),Dial("Anzeige · V",10.2,0,50,0.1)],"Eine negative Abweichung bedeutet, dass die Anzeige zu niedrig ist. Die relative Abweichung bezieht sich auf den Referenzwert."){x,y,_ in [Measure("Abweichung",y-x,"V"),Measure("Relativ",(y-x)*100/x,"%")]}
    ]
}
struct Experiment {
    let model:Instrument
    var v:[Double]
    var pumping=false
    init(_ m:Instrument){model=m;v=m.dials.map(\.initial)}
    var id:String{model.id}
    var x:Double{v[0]}
    var y:Double{v.count>1 ? v[1]:0}
    var z:Double{v.count>2 ? v[2]:0}
    var values:[Measure]{model.readings(v)+(id=="tank" ? [Measure("Pumpe",pumping ? 1:0,pumping ? "· an":"· aus")]:[])}
    mutating func set(_ i:Int,_ value:Double){
        v[i]=(value*10000).rounded()/10000
        if id=="tank"{if x<=25{pumping=true};if x>=75{pumping=false}}
        if id=="solar"{v[2]=min(x,y,z)}
    }
    func matches(_ job:Job)->Bool{v==job.target && (id != "tank" || pumping)}
}
