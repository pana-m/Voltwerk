import SwiftUI

let book = try! Course.decode(Bundle.main.url(forResource:"Wissen",withExtension:"json")!)
let blue=Color(red:0.105,green:0.32,blue:0.89)
let ink=Color(red:0.065,green:0.115,blue:0.21)
let page=Color(red:0.953,green:0.964,blue:0.983)
let sea=Color(red:0.012,green:0.45,blue:0.41)
let copper=Color(red:0.81,green:0.32,blue:0.08)
let mist=Color(red:225/255.0,green:237/255.0,blue:254/255.0)
let palette=[blue,sea,copper,Color.indigo]
func tintFor(_ i:Int)->Color{palette[(i-1)%4]}

struct Record:Codable {
    var finished=Set<Int>(), stages=[Int:Int](),wires=[Int:Set<Lead>](),passed=Set<Int>()
    var saved=Set<String>(),correct=Set<String>(),misses=Set<String>()
    var due=[String:Date](),streak=[String:Int](),attempts=0
    var last:String?
}
final class Logbook:ObservableObject {
    @Published var data:Record {
        didSet{if let v=try? JSONEncoder().encode(data){UserDefaults.standard.set(v,forKey:"voltwerk.record.1")}}
    }
    init(){data=UserDefaults.standard.data(forKey:"voltwerk.record.1").flatMap{try? JSONDecoder().decode(Record.self,from:$0)} ?? Record()}
    func answer(_ id:String,_ ok:Bool){
        data.attempts+=1
        if ok {
            data.correct.insert(id);data.misses.remove(id)
            let n=min(4,data.streak[id,default:0]+1)
            data.streak[id]=n
            data.due[id]=Calendar.current.date(byAdding:.day,value:[0,1,3,7,21][n],to:Date())
        }else{
            data.misses.insert(id);data.correct.remove(id);data.streak[id]=0;data.due[id]=Date()
        }
    }
    var review:[Lesson]{book.lessons.filter{(data.due[$0.id] ?? Date.distantFuture)<=Date()}}
    func bookmark(_ id:String){if data.saved.contains(id){data.saved.remove(id)}else{data.saved.insert(id)}}
}
@main struct VoltwerkApp:App {
    @StateObject private var log=Logbook()
    var body:some Scene {
        WindowGroup {
            TabView {
                NavigationStack{Dashboard()}.tabItem{Label("Aufträge",systemImage:"briefcase.fill")}
                NavigationStack{Workshop()}.tabItem{Label("Labor",systemImage:"slider.horizontal.3")}
                NavigationStack{Curriculum()}.tabItem{Label("Lernen",systemImage:"books.vertical.fill")}
                NavigationStack{DictionaryView()}.tabItem{Label("Lexikon",systemImage:"text.book.closed.fill")}
                NavigationStack{Practice()}.tabItem{Label("Training",systemImage:"checkmark.seal.fill")}
            }.tint(blue).environmentObject(log).preferredColorScheme(.light)
        }
    }
}
struct Paper<Content:View>:View {
    let width:CGFloat,content:Content
    init(_ width:CGFloat=820,@ViewBuilder content:()->Content){self.width=width;self.content=content()}
    var body:some View {
        ScrollView{
            VStack(alignment:.leading,spacing:16){content}.frame(maxWidth:width,alignment:.leading)
                .padding(.horizontal,18).padding(.vertical,14).frame(maxWidth:.infinity).padding(.bottom,28)
        }.background(page.ignoresSafeArea()).scrollDismissesKeyboard(.immediately).foregroundStyle(ink).buttonStyle(.plain)
    }
}
extension View {
    func panel(_ surface:Color = .white,_ pad:CGFloat=17)->some View {
        self.frame(maxWidth:.infinity,alignment:.leading).padding(pad)
            .background(surface,in:RoundedRectangle(cornerRadius:21,style:.continuous))
            .overlay(RoundedRectangle(cornerRadius:21,style:.continuous).stroke(ink.opacity(0.045)))
    }
    func caps(_ color:Color=blue)->some View{self.font(.caption.bold()).tracking(1).textCase(.uppercase).foregroundStyle(color)}
    func primary(_ color:Color=blue)->some View{
        self.font(.headline).frame(maxWidth:.infinity,minHeight:50).padding(.horizontal,10)
            .background(color,in:RoundedRectangle(cornerRadius:15)).foregroundStyle(Color.white)
    }
}
struct Icon:View {
    let name:String,tint:Color
    init(_ n:String,_ t:Color=blue){name=n;tint=t}
    var body:some View{Image(systemName:name).font(.system(size:20,weight:.semibold)).foregroundStyle(tint).frame(width:44,height:44).background(tint.opacity(0.1),in:RoundedRectangle(cornerRadius:13))}
}
struct Row:View {
    let title:String,sub:String,icon:String,color:Color,ready:Bool
    init(_ title:String,_ sub:String,_ icon:String,_ color:Color=blue,_ ready:Bool=false){self.title=title;self.sub=sub;self.icon=icon;self.color=color;self.ready=ready}
    var body:some View{
        HStack(spacing:13) {
            Icon(icon,color)
            VStack(alignment:.leading,spacing:4){
                Text(title).font(.headline).fixedSize(horizontal:false,vertical:true)
                if !sub.isEmpty{Text(sub).font(.subheadline).foregroundStyle(.secondary)}
            }
            Spacer(minLength:0)
            Image(systemName:ready ? "checkmark.circle.fill":"chevron.right").foregroundStyle(ready ? sea:ink.opacity(0.32)).font(.subheadline.bold())
        }.panel(.white,14).contentShape(Rectangle())
    }
}
struct Note:View {
    let title:String,text:String,tone:Color
    init(_ t:String,_ body:String,_ color:Color=blue){title=t;text=body;tone=color}
    var body:some View {
        VStack(alignment:.leading,spacing:9){
            Text(title).caps(tone)
            Text(text).lineSpacing(4).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
        }.panel(tone.opacity(0.075))
    }
}
struct Dashboard:View {
    @EnvironmentObject var log:Logbook
    @State private var year=0
    @Environment(\.horizontalSizeClass) private var size
    var filtered:[Job]{book.jobs.filter{year==0 || book.topic($0.id).year==year}}
    var focus:Job{filtered.first{!log.data.finished.contains($0.id)} ?? filtered.first ?? book.jobs[0]}
    var body:some View{
        Paper(1060){
            HStack{
                Label("Energie & Gebäudetechnik",systemImage:"bolt.fill").font(.subheadline.weight(.semibold)).foregroundStyle(blue)
                Spacer()
                Text("\(log.data.finished.count) / \(book.jobs.count)").font(.subheadline.bold()).monospacedDigit()
                ZStack{
                    Circle().stroke(ink.opacity(0.08),lineWidth:4)
                    Circle().trim(from:0,to:CGFloat(log.data.finished.count)/CGFloat(book.jobs.count)).stroke(sea,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90))
                }.frame(width:24,height:24).accessibilityHidden(true)
            }
            let featured=focus
            NavigationLink{JobView(job:featured)} label:{hero(featured)}.accessibilityIdentifier("focus")
            HStack(spacing:12){
                NavigationLink{WiringHub()}label:{tile("Verdrahten","point.3.connected.trianglepath.dotted",sea)}
                NavigationLink{MotorView()}label:{tile("Motor in 3D","cube.transparent.fill",blue)}
            }
            HStack{
                Text("Auftragsbuch").font(.title2.bold())
                Spacer()
                Menu{
                    Button("Alle Aufträge"){year=0}
                    ForEach(1...4,id:\.self){y in Button("\(y). Lehrjahr"){year=y}}
                    Button("WiSo"){year=5}
                } label:{Label(year==0 ? "Alle":year==5 ? "WiSo":"\(year). Jahr",systemImage:"line.3.horizontal.decrease.circle").font(.subheadline.bold()).foregroundStyle(blue).frame(minHeight:44)}
            }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:300),spacing:12)],spacing:12){
                ForEach(filtered){job in
                    let field=book.topic(job.id)
                    NavigationLink{JobView(job:job)}label:{Row(job.title,field.tag+" · "+field.title,field.icon,tintFor(job.id),log.data.finished.contains(job.id))}
                }
            }
            NavigationLink{Sources(field:nil)}label:{Row("Fachquellen & Sicherheit","Lehrplan, Prüfung und Grenzen der Modelle","info.circle",sea)}
        }.navigationTitle("Voltwerk")
        .toolbar{ToolbarItem(placement:.topBarTrailing){NavigationLink{Practice()}label:{Image(systemName:"chart.bar.fill")}.accessibilityLabel("Lernstand")}}
    }
    func tile(_ title:String,_ icon:String,_ color:Color)->some View{
        VStack(alignment:.leading,spacing:13){Image(systemName:icon).font(.title2).foregroundStyle(color);Text(title).font(.headline)}.panel()
    }
    func hero(_ job:Job)->some View{
        let field=book.topic(job.id)
        return VStack(alignment:.leading,spacing:15){
            HStack{
                Text(log.data.finished.contains(job.id) ? "Wiederholen":"Dein Auftrag").caps()
                Spacer()
                Text(field.tag).font(.caption.bold()).padding(.horizontal,10).padding(.vertical,6).background(.white.opacity(0.8),in:Capsule())
            }
            HStack(spacing:6){
                VStack(alignment:.leading,spacing:8){
                    Text(job.title).font(.system(size:size == .regular ? 34:25,weight:.bold,design:.rounded)).fixedSize(horizontal:false,vertical:true)
                    Text(field.title).font(.subheadline).foregroundStyle(.secondary)
                }.layoutPriority(1)
                Spacer(minLength:0)
                if job.id==8{
                    Image("Antrieb.jpg").resizable().aspectRatio(contentMode:.fit).frame(minWidth:96,maxWidth:size == .regular ? 350:145).accessibilityHidden(true)
                }else{Image(systemName:field.icon).font(.system(size:62,weight:.medium)).foregroundStyle(blue).frame(minWidth:80)}
            }
            Text(log.data.stages[job.id,default:0]>0 && !log.data.finished.contains(job.id) ? "Auftrag fortsetzen":"Auftrag öffnen").primary()
        }.panel(mist,20)
    }
}
struct AnswerPanel:View{
    let question:String,options:[String],correct:String,explanation:String
    var nextLabel="Weiter"
    let scored:(Bool)->Void,next:()->Void
    @State private var pick:String?
    @State private var order:[String]=[]
    var body:some View{
        VStack(alignment:.leading,spacing:12){
            Text(question).font(.title3.bold()).fixedSize(horizontal:false,vertical:true)
            ForEach(order,id:\.self){value in
                let selected=value==pick
                let solution=pick != nil && value==correct
                Button{guard pick==nil else{return};pick=value;scored(value==correct)}label:{
                    HStack{
                        Image(systemName:solution ? "checkmark.circle.fill":selected ? "xmark.circle.fill":"circle").foregroundStyle(solution ? sea:selected ? copper:blue)
                        Text(value).multilineTextAlignment(.leading).fixedSize(horizontal:false,vertical:true)
                    }.panel(solution ? sea.opacity(0.12):selected ? copper.opacity(0.11):.white,15)
                }.allowsHitTesting(pick==nil)
            }
            if let pick{
                Note(pick==correct ? "Richtig":"Richtig ist „\(correct)“",explanation,pick==correct ? sea:copper)
                Button(action:next){Text(nextLabel).primary()}
            }
        }.onAppear{if order.isEmpty{order=options.shuffled()}}
    }
}
struct JobView:View {
    let job:Job
    @EnvironmentObject var log:Logbook
    @Environment(\.dismiss) var dismiss
    var step:Int{log.data.stages[job.id,default:0]}
    func advance(_ n:Int){log.data.stages[job.id]=n;if n==3{log.data.finished.insert(job.id)}}
    var body:some View{
        Paper(695){
            ProgressView(value:Double(step),total:3).tint(sea)
            Text(["Vermutung","Untersuchen","Übertragen","Auftrag gelöst"][step]).caps()
            Text(job.title).font(.title.bold())
            if step==0{
                Note("Kundenmeldung",job.story)
                AnswerPanel(question:job.question,options:job.choices,correct:job.answer,explanation:job.hint,nextLabel:"Ins Labor",scored:{_ in},next:{advance(1)})
            }else if step==1{
                Note("Deine Aufgabe",job.task)
                if let board=Circuit.get(job.model){WireBoard(board:board,completed:{advance(2)})}
                else if let model=Instrument.get(job.model){LabPanel(model:model,job:job,completed:{advance(2)})}
                DisclosureGroup("Kundenmeldung nachlesen"){Text(job.story).padding(.top)}.panel()
            }else if step==2{
                let lesson=book.lesson(job.lessonID)
                Note("Befund",job.result,sea)
                AnswerPanel(question:lesson.question,options:lesson.choices,correct:lesson.answer,explanation:lesson.why,nextLabel:"Auftrag abschließen",scored:{log.answer(lesson.id,$0)},next:{advance(3)})
            }else{
                Label("Im Auftragsbuch gespeichert",systemImage:"checkmark.seal.fill").foregroundStyle(sea).font(.headline)
                Note("Übergabe",job.result,sea)
                Button{dismiss()}label:{Text("Zum Auftragsbuch").primary()}
                Button{advance(0)}label:{Label("Noch einmal bearbeiten",systemImage:"arrow.counterclockwise").frame(minHeight:44).foregroundStyle(blue)}
            }
            NavigationLink{LessonView(lesson:book.lesson(job.lessonID))}label:{Row("Hintergrundwissen",book.lesson(job.lessonID).title,"book.fill")}
            if job.id==8 {NavigationLink{MotorView()}label:{Row("Motor zerlegen","Drehbares 3D-Modell","cube.fill",sea)}}
        }.id(step).navigationTitle(book.topic(job.id).tag).navigationBarTitleDisplayMode(.inline)
    }
}
