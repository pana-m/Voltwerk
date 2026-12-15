import SwiftUI

struct YearFilter:View {
    @Binding var year:Int
    var body:some View {
        Picker("Lehrjahr",selection:$year){
            ForEach(0..<6,id:\.self){i in Text(["Alle","1. J.","2. J.","3. J.","4. J.","Mehr"][i]).tag(i)}
        }.pickerStyle(.segmented)
    }
}
extension Lesson {
    func matches(_ text:String)->Bool {text.isEmpty || [title,formula,core,why,trap,example,book.topic(field).title].joined(separator:" ").localizedStandardContains(text)}
}
struct Curriculum:View {
    @State private var year=0
    @State private var query=""
    @EnvironmentObject var log:Logbook
    var items:[Topic]{book.topics.filter{year==0 || $0.year==year}}
    var body:some View{
        Paper{
            YearFilter(year:$year)
            if let last=log.data.last,query.isEmpty,year==0{
                let lesson=book.lesson(last)
                NavigationLink{LessonView(lesson:lesson)}label:{Row("Zuletzt geöffnet",lesson.title,"clock.fill",sea)}
            }
            if query.isEmpty{
                Text(year==5 ? "Weitere Schulfächer":"Lernfelder · NRW").font(.title2.bold())
                ForEach(items){field in
                    let list=book.units(field.id)
                    let n=list.filter{log.data.correct.contains($0.id)}.count
                    NavigationLink{TopicView(field:field)}label:{
                        VStack(alignment:.leading,spacing:9){
                            HStack{
                                Text(field.tag+(field.hours>0 ? "  ·  \(field.hours) UStd.":"")).caps(tintFor(field.id))
                                Spacer()
                                Text("\(n) / \(list.count)").font(.caption.bold()).monospacedDigit()
                            }
                            Text(field.title).font(.title3.bold())
                            Text(field.subtitle).font(.subheadline).foregroundStyle(.secondary)
                            ProgressView(value:Double(n),total:Double(list.count)).tint(tintFor(field.id))
                        }.panel()
                    }
                }
            }else{
                let found=book.lessons.filter{l in items.contains(where:{$0.id==l.field}) && l.matches(query)}
                if found.isEmpty {Text("Kein Treffer. Suche in allen Jahren oder kürze den Begriff.")}
                ForEach(found){LessonLink(lesson:$0)}
            }
        }.navigationTitle("Lernen").searchable(text:$query,prompt:"Lektion oder Formel")
    }
}
struct LessonLink:View{
    let lesson:Lesson
    @EnvironmentObject var log:Logbook
    var body:some View{
        NavigationLink{LessonView(lesson:lesson)}label:{
            let topic=book.topic(lesson.field)
            Row(lesson.title,lesson.formula.isEmpty ? topic.tag:lesson.formula,topic.icon,tintFor(topic.id),log.data.correct.contains(lesson.id))
        }
    }
}
struct TopicView:View{
    let field:Topic
    var body:some View{
        let list=book.units(field.id)
        Paper{
            Text(field.title).font(.title.bold())
            if let job=book.jobs.first(where:{$0.id==field.id}){
                NavigationLink{JobView(job:job)}label:{Row("Praxisauftrag",job.title,"briefcase.fill",sea)}
            }
            Text("Kurzlektionen").font(.title3.bold())
            ForEach(list){LessonLink(lesson:$0)}
            NavigationLink{RoundView(lessons:list.shuffled())}label:{Text("Wissen testen").primary()}
            NavigationLink{Sources(field:field.id)}label:{Row("Quellen","Fachliche Grundlagen","link")}
        }.navigationTitle(field.tag).navigationBarTitleDisplayMode(.inline)
    }
}
struct Bookmark:View {
    let id:String
    @EnvironmentObject var log:Logbook
    var body:some View {Button{log.bookmark(id)}label:{Image(systemName:log.data.saved.contains(id) ? "bookmark.fill":"bookmark")}.accessibilityLabel("Lesezeichen umschalten")}
}
struct LessonView:View{
    let lesson:Lesson
    @EnvironmentObject var log:Logbook
    @Environment(\.dismiss) private var dismiss
    @State private var step=0
    var body:some View{
        let topic=book.topic(lesson.field)
        Paper{
            Text(lesson.title).font(.title.bold())
            HStack(spacing:6){
                ForEach(0..<4,id:\.self){i in
                    Button{step=i}label:{
                        Text(["Idee","Warum","Beispiel","Test"][i]).font(.subheadline.bold()).minimumScaleFactor(0.75)
                        .frame(maxWidth:.infinity,minHeight:44).background(step==i ? ink:Color.white,in:RoundedRectangle(cornerRadius:12))
                        .foregroundStyle(step==i ? Color.white:ink)
                    }
                }
            }
            if step<3{
                if !lesson.formula.isEmpty{Text(lesson.formula).font(.system(.title3,design:.rounded,weight:.bold)).foregroundStyle(blue).panel(mist)}
                Text([lesson.core,lesson.why,lesson.example][step]).font(.title3).lineSpacing(5).textSelection(.enabled).panel()
                if step==2{Note("Häufiger Fehler",lesson.trap,copper)}
                if !lesson.model.isEmpty{LabLink(key:lesson.model)}
                Button{step+=1}label:{Text(["Warum ist das so?","Beispiel ansehen","Selbst prüfen"][step]).primary()}
            }else{
                AnswerPanel(question:lesson.question,options:lesson.choices,correct:lesson.answer,explanation:lesson.why,nextLabel:"Fertig",scored:{log.answer(lesson.id,$0)},next:{dismiss()})
                DisclosureGroup("Rechenweg und Beispiel"){Text(lesson.example).padding(.top)}.panel()
            }
            NavigationLink{Sources(field:topic.id)}label:{Label("Quellen und Sicherheit",systemImage:"info.circle").foregroundStyle(blue).frame(minHeight:44)}
        }.id(step).navigationTitle(topic.tag).navigationBarTitleDisplayMode(.inline)
        .onAppear{log.data.last=lesson.id}.toolbar{ToolbarItem(placement:.topBarTrailing){Bookmark(id:lesson.id)}}
    }
}
struct DictionaryView:View{
    @State private var query=""
    @State private var category="Alle"
    @EnvironmentObject var log:Logbook
    var categories:[String]{["Alle","Schaltzeichen","Schaltungen","Formeln","Gemerkt","Lektionen"]+Set(book.terms.map(\.group)).subtracting(["Schaltzeichen","Schaltungen"]).sorted()}
    var terms:[Term]{
        book.terms.filter{ t in
            (category=="Alle" || category==t.group || (category=="Gemerkt" && log.data.saved.contains(t.id))) &&
            (query.isEmpty || [t.title,t.meaning,t.example].joined(separator:" ").localizedStandardContains(query))
        }.sorted{a,b in
            let l=a.title.localizedStandardContains(query),r=b.title.localizedStandardContains(query)
            return l != r ? l:a.title.localizedStandardCompare(b.title) == .orderedAscending
        }
    }
    var lessons:[Lesson]{
        book.lessons.filter{l in
            (category=="Alle" || category=="Lektionen" || (category=="Formeln" && !l.formula.isEmpty) || (category=="Gemerkt" && log.data.saved.contains(l.id))) && l.matches(query)
        }.sorted{$0.title.localizedStandardCompare($1.title) == .orderedAscending}
    }
    var body:some View{
        let matches=terms,related=lessons
        Paper{
            ScrollView(.horizontal,showsIndicators:false){
                HStack{ForEach(categories,id:\.self){key in
                    Button{category=key}label:{
                        Text(key).font(.subheadline.bold()).padding(.horizontal,15).frame(minHeight:44)
                        .foregroundStyle(key==category ? Color.white:ink).background(key==category ? ink:Color.white,in:Capsule())
                    }
                }}
            }
            if category=="Alle" && query.isEmpty{
                NavigationLink{SymbolPractice()}label:{Row("Schaltzeichen üben","Zeichen erkennen und einordnen","rectangle.stack.fill",sea)}
            }
            Text("\(matches.count+related.count) Treffer").caps()
            if matches.isEmpty && related.isEmpty{Text(category=="Gemerkt" ? "Markiere einen Eintrag über das Lesezeichen oben rechts.":"Suche mit weniger Buchstaben oder wähle „Alle“.")}
            LazyVStack(spacing:10){
                ForEach(matches){term in
                    NavigationLink{TermView(term:term)}label:{
                        HStack(spacing:13){
                            if !term.symbol.isEmpty{Sign(code:term.symbol).frame(width:68,height:43)}else{Icon("text.book.closed",sea)}
                            VStack(alignment:.leading,spacing:4){
                                Text(term.title).font(.headline)
                                Text(term.group).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if log.data.saved.contains(term.id){Image(systemName:"bookmark.fill").foregroundStyle(blue)}
                        }.panel(.white,14)
                    }
                }
                ForEach(related){LessonLink(lesson:$0)}
            }.id(category+query)
        }.navigationTitle("Lexikon").searchable(text:$query,prompt:"FI, Wechsler, Drehmoment …")
    }
}
struct TermView:View{
    let term:Term
    var body:some View{
        Paper{
            Text(term.title).font(.title.bold())
            if !term.symbol.isEmpty{
                Sign(code:term.symbol).frame(height:125).panel()
                Text("Vereinfachtes Lernzeichen · Grundstellung").font(.footnote).foregroundStyle(.secondary)
            }
            Text(term.meaning).lineSpacing(4).panel()
            Note("Praxis",term.example,sea)
            let lesson=book.lesson(term.lesson)
            LessonLink(lesson:lesson)
            let key=["Ausschaltung":"w:0","Kreuzschaltung":"w:4","Kreuzschalter":"w:4","Öffner · NC":"w:5","ODER-Gatter":"w:2"][term.title] ?? lesson.model
            if !key.isEmpty{LabLink(key:key)}
        }.navigationTitle(term.group).navigationBarTitleDisplayMode(.inline)
        .toolbar{ToolbarItem(placement:.topBarTrailing){Bookmark(id:term.id)}}
    }
}
struct SymbolPractice:View{
    @State private var symbols=book.terms.filter{!$0.symbol.isEmpty}.shuffled()
    @State private var index=0
    @State private var score=0
    var body:some View{
        Paper{
            if index<8{
                let correct=symbols[index]
                Sign(code:correct.symbol).frame(height:130).panel()
                Text("\(index+1) von 8").caps()
                AnswerPanel(question:"Welches Zeichen siehst du?",options:[correct.title,symbols[index+8].title,symbols[index+13].title],correct:correct.title,explanation:correct.meaning,scored:{if $0{score+=1}},next:{index+=1})
            }else{
                Text("\(score) von 8 richtig").font(.title.bold())
                Button{symbols.shuffle();score=0;index=0}label:{Text("Neue Runde").primary()}
            }
        }.id(index).navigationTitle("Schaltzeichen").navigationBarTitleDisplayMode(.inline)
    }
}
struct Practice:View{
    @EnvironmentObject var log:Logbook
    @State private var year=0
    var body:some View{
        Paper{
            VStack(alignment:.leading,spacing:12){
                Text("Wissensstand").caps(mist)
                Text("\(log.data.correct.count) von \(book.lessons.count)").font(.largeTitle.bold()).monospacedDigit()
                Text("Wissensfragen zuletzt richtig").font(.subheadline)
                ProgressView(value:Double(log.data.correct.count),total:Double(book.lessons.count)).tint(.mint)
                Text("\(log.data.passed.count) Schaltungen gelöst  ·  \(log.data.attempts) Antworten").font(.footnote)
            }.foregroundStyle(Color.white).panel(ink)
            NavigationLink{RoundView(lessons:log.review.shuffled())}label:{Row("Wiederholen","\(log.review.count) fällig, davon \(log.data.misses.count) zuletzt falsch","repeat",copper)}.disabled(log.review.isEmpty)
            NavigationLink{MathsView()}label:{Row("Rechenwerkstatt","Eigene Eingabe mit Lösungsweg","number",sea)}
            NavigationLink{SymbolPractice()}label:{Row("Zeichentraining","Acht Schaltzeichen pro Runde","rectangle.stack",copper)}
            YearFilter(year:$year)
            let pool=book.lessons.filter{year==0 || book.topic($0.field).year==year}
            NavigationLink{RoundView(lessons:Array(pool.shuffled().prefix(10)))}label:{Row("Wissensrunde","Bis zu 10 Fragen mit Rückmeldung","brain.head.profile")}
            NavigationLink{RoundView(lessons:Array(pool.shuffled().prefix(20)),exam:true)}label:{Row("Probeklausur","\(min(pool.count,20)) Fragen · Auswertung am Ende","doc.text.fill",.indigo)}
            Note("Wiederholungen","Falsche Antworten sind sofort wieder fällig. Richtige Antworten kommen nach 1, 3, 7 und dann jeweils 21 Tagen zurück. Der Lernstand bleibt auf diesem Gerät.")
            DisclosureGroup("Gesellenprüfung verstehen"){
                VStack(alignment:.leading,spacing:14){
                    Text("Teil 1 zählt 30 %. Geprüft werden die ersten 18 Monate. Von 10 Stunden sind 8 für die Arbeitsaufgabe inklusive Fachgespräch und 2 für schriftliche Aufgaben vorgesehen.")
                    Text("Teil 2 umfasst den Kundenauftrag mit 36 %, Systementwurf und Funktions- und Systemanalyse mit je 12 % sowie WiSo mit 10 %. Die vorgesehenen Zeiten sind 16, 2, 2 und 1 Stunde.")
                    Text("Mindestens ausreichend brauchst du insgesamt, in Teil 2, im Kundenauftrag und in zwei weiteren Bereichen von Teil 2. Kein Bereich in Teil 2 darf ungenügend sein. Die Probeklausur übt selbst erstellte Wissensfragen und berechnet keine offizielle Note.")
                    NavigationLink{Sources(field:nil)}label:{Text("Ausbildungsverordnung ansehen").foregroundStyle(blue)}
                }.padding(.top)
            }.panel()
        }.navigationTitle("Training")
    }
}
struct RoundView:View{
    @EnvironmentObject var log:Logbook
    @State private var list:[Lesson]
    let exam:Bool
    @State private var index=0
    @State private var answers=[String:String]()
    init(lessons:[Lesson],exam:Bool=false){_list=State(initialValue:lessons);self.exam=exam}
    var body:some View{
        Paper{
            if index<list.count{
                let item=list[index]
                ProgressView(value:Double(index+1),total:Double(list.count))
                Text("\(index+1) / \(list.count) · \(book.topic(item.field).tag)").caps()
                if exam{
                    Text(item.question).font(.title3.bold())
                    ForEach(item.choices,id:\.self){choice in
                        Button{answers[item.id]=choice}label:{
                            Label(choice,systemImage:answers[item.id]==choice ? "checkmark.circle.fill":"circle").panel(answers[item.id]==choice ? mist:.white)
                        }
                    }
                    Button{
                        guard answers[item.id] != nil else{return}
                        if index==list.count-1{for l in list{log.answer(l.id,answers[l.id]==l.answer)}}
                        index+=1
                    }label:{Text(index==list.count-1 ? "Auswerten":"Weiter").primary()}.disabled(answers[item.id]==nil).opacity(answers[item.id]==nil ? 0.45:1)
                    if index>0{Button("Vorherige Aufgabe"){index-=1}.foregroundStyle(blue).frame(minHeight:44)}
                }else{
                    AnswerPanel(question:item.question,options:item.choices,correct:item.answer,explanation:item.why,scored:{ok in
                        answers[item.id]=ok ? item.answer:"";log.answer(item.id,ok)
                    },next:{index+=1})
                    LessonLink(lesson:item)
                }
            }else{
                let score=list.filter{answers[$0.id]==$0.answer}.count
                Text("\(score) von \(list.count) richtig").font(.title.bold())
                ForEach(list){l in
                    DisclosureGroup{
                        VStack(alignment:.leading,spacing:10){
                            if exam{Text("Deine Wahl · "+(answers[l.id] ?? ""))}
                            Text(l.answer).bold().foregroundStyle(sea)
                            Text(l.why)
                            LessonLink(lesson:l)
                        }.padding(.top)
                    }label:{Label(l.question,systemImage:answers[l.id]==l.answer ? "checkmark.circle.fill":"xmark.circle.fill").foregroundStyle(answers[l.id]==l.answer ? sea:copper)}.panel()
                }
            }
        }.id(index).navigationTitle(exam ? "Probeklausur":"Lernrunde").navigationBarTitleDisplayMode(.inline)
    }
}
struct Sources:View{
    let field:Int?
    var body:some View{
        Paper{
            Note("Lernsimulation","Alle Schaltungen sind virtuelle Lehrmodelle. Sie ersetzen weder eine Fachplanung noch Normtexte, Gefährdungsbeurteilung oder Prüfungen. Arbeiten an realen Anlagen nur im zulässigen Rahmen unter Leitung und Aufsicht einer Elektrofachkraft.",copper)
            Text("Die 13 Lernfelder orientieren sich an der Fachrichtung Energie- und Gebäudetechnik in NRW. Die Zeitwerte sind Unterrichtsstunden des Lehrplans. Allgemeine Fächer werden in Auswahl behandelt. Die Aufgaben sind selbst erstellt.").font(.subheadline).lineSpacing(4)
            ForEach(book.sources.filter{field==nil || $0.fields.isEmpty || $0.fields.contains(field ?? 0)}){s in
                if let url=URL(string:s.url){Link(destination:url){Row(s.title,url.host ?? "Quelle","safari")}}
            }
        }.navigationTitle("Quellen").navigationBarTitleDisplayMode(.inline)
    }
}
