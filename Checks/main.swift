import Foundation

let course=try Course.decode(URL(fileURLWithPath:"Voltwerk/Wissen.json"))
precondition(course.topics.map(\.id)==Array(1...15))
precondition(course.topics.reduce(0){$0+$1.hours}==1020)
precondition(Set(course.lessons.map(\.id)).count==course.lessons.count)
for l in course.lessons{
    precondition(l.choices.contains(l.answer) && Set(l.choices).count==3)
    precondition(l.model.isEmpty || Instrument.get(l.model) != nil || Circuit.get(l.model) != nil,l.title)
}
for t in course.terms{precondition(course.lesson(t.lesson).id==t.lesson)}
precondition(Set(course.terms.map(\.id)).count==course.terms.count)
precondition(course.terms.filter{!$0.symbol.isEmpty}.count>=21)
for job in course.jobs{
    precondition(course.lesson(job.lessonID).field==job.id)
    if let m=Instrument.get(job.model){
        var e=Experiment(m)
        precondition(job.target.count==m.dials.count)
        if job.model=="tank"{e.set(0,20)}
        for (i,t) in job.target.enumerated(){
            let d=m.dials[i],n=(t-d.low)/d.step
            precondition(t>=d.low && t<=d.high && abs(n-n.rounded())<0.0001)
            e.set(i,t)
        }
        precondition(e.matches(job))
    }else{precondition(Circuit.get(job.model) != nil)}
}
for board in Circuit.boards{
    precondition(board.failure(board.example)==nil,board.name)
    precondition(board.failure([]) != nil)
    precondition(board.failure(board.example.union([Lead(0,1)])) != nil)
    for lead in board.example{precondition(board.failure(board.example.subtracting([lead])) != nil)}
}
let swapped:Set<Lead>=[Lead(0,2),Lead(3,7),Lead(4,6),Lead(5,12),Lead(13,1)]
precondition(Circuit.boards[3].failure(swapped)==nil)
for m in Instrument.all{
    var t=Experiment(m)
    for (i,d) in m.dials.enumerated(){
        for value in [d.low,d.high,d.initial]{
            t.set(i,value)
            precondition(t.values.count>=2 && t.values.allSatisfy{$0.value.isFinite})
        }
    }
}
func value(_ key:String,_ v:[Double],_ pos:Int=0)->Double{Instrument.get(key)!.readings(v)[pos].value}
precondition(value("motor",[50,2,4],1)==1440)
precondition(value("imp",[30,60,20])==50)
precondition(value("parallel",[12,60,120],2)==40)
precondition(abs(value("cost",[240,4,60])-571.2)<0.001)
precondition(value("ip",[26])==62)
precondition(value("light",[24,3000,8])==480)
var tank=Experiment(Instrument.get("tank")!)
tank.set(0,25);tank.set(0,50);precondition(tank.pumping)
tank.set(0,75);tank.set(0,50);precondition(!tank.pumping)
print("OK",course.lessons.count,"lessons",course.jobs.count,"assignments",Instrument.all.count,"models",course.terms.count,"terms",Circuit.boards.count,"boards")
