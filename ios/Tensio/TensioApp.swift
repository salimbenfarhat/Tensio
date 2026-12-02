import SwiftUI
import SwiftData
import Charts
@Model final class Profile {
 var name: String; var age: Int; var sex: String; var height: String; var weight: String
 @Relationship(deleteRule: .cascade) var readings: [Reading] = []
 init(name:String,age:Int,sex:String,height:String,weight:String){self.name=name;self.age=age;self.sex=sex;self.height=height;self.weight=weight}
}
@Model final class Reading {
 var s:Int; var d:Int; var pulse:String; var note:String; var date:Date
 init(s:Int,d:Int,pulse:String,note:String){self.s=s;self.d=d;self.pulse=pulse;self.note=note;self.date=Date()}
}
@main struct TensioApp: App {
 var body: some Scene { WindowGroup { Home().tint(Color(red:0.22,green:0.55,blue:0.46)).preferredColorScheme(.light) }.modelContainer(for:[Profile.self,Reading.self]) }
}
struct Home: View {
 @Environment(\.modelContext) private var context
 @Query private var profiles:[Profile]
 @State private var selected:Profile?
 @State private var tab=0
 @State private var editing=false
 @State private var error=""
 var rows:[Reading]{(selected?.readings ?? []).sorted{$0.date > $1.date}}
 var body: some View {
 TabView(selection:$tab){
 NavigationStack { ScrollView { VStack(alignment:.leading,spacing:20){
 Text("Bonjour \(selected?.name ?? "")").font(.largeTitle.bold())
 if let r=rows.first {
 VStack(alignment:.leading,spacing:8){Text("DERNIÈRE MESURE").font(.caption).foregroundStyle(.secondary);Text("\(r.s)/\(r.d)").font(.system(size:54,weight:.semibold,design:.rounded));Text("mmHg · \(r.pulse.isEmpty ? "—" : r.pulse) bpm").foregroundStyle(.secondary)}.panel()
 Text("Mon évolution").font(.title2.bold())
 Chart { ForEach(Array(rows.prefix(7))) { item in
 LineMark(x:.value("Date",item.date),y:.value("Pression",item.s)).foregroundStyle(by:.value("Type","Systolique"));PointMark(x:.value("Date",item.date),y:.value("Pression",item.s)).foregroundStyle(by:.value("Type","Systolique"))
 LineMark(x:.value("Date",item.date),y:.value("Pression",item.d)).foregroundStyle(by:.value("Type","Diastolique"));PointMark(x:.value("Date",item.date),y:.value("Pression",item.d)).foregroundStyle(by:.value("Type","Diastolique"))
 }}.chartForegroundStyleScale(["Systolique":Color.teal,"Diastolique":Color.mint]).frame(height:190).panel()
 let recent=Array(rows.prefix(7));Text("Moyenne des \(recent.count) dernières mesures : \(recent.map(\.s).reduce(0,+)/recent.count)/\(recent.map(\.d).reduce(0,+)/recent.count) mmHg").font(.subheadline)
 VStack(alignment:.leading,spacing:8){Label("Conseils",systemImage:"leaf").font(.headline);Text(advice(r))}.panel()
 } else {Text("Ajoutez votre première mesure.").panel()}
 Button {tab=1} label:{Label("Nouvelle mesure",systemImage:"plus").frame(maxWidth:.infinity)}.buttonStyle(.borderedProminent)
 Text("Douleur thoracique, essoufflement important, signes d’AVC ou perte de connaissance : appelez le 15 ou le 112, quelle que soit la tension. Ne modifiez pas votre traitement seul. Repères adultes hors grossesse.").font(.footnote).foregroundStyle(.secondary)
 }.padding() }.background(Color(red:0.97,green:0.98,blue:0.97)).navigationTitle("tensio.") }.tabItem{Label("Accueil",systemImage:"house")}.tag(0)
 NavigationStack { if let profile=selected { MeasureForm(profile:profile,onSave:{tab=0}) } else {ContentUnavailableView("Créez un profil",systemImage:"person.crop.circle")} }.tabItem{Label("Mesure",systemImage:"plus.circle")}.tag(1)
 NavigationStack { List(rows){r in VStack(alignment:.leading,spacing:5){Text("\(r.s)/\(r.d) mmHg").font(.title2.bold());Text(r.date.formatted(date:.abbreviated,time:.shortened)).foregroundStyle(.secondary);if !r.pulse.isEmpty {Text("Pouls : \(r.pulse) bpm")};if !r.note.isEmpty{Text(r.note)}}}.navigationTitle("Historique") }.tabItem{Label("Historique",systemImage:"chart.xyaxis.line")}.tag(2)
 NavigationStack { List { ForEach(profiles){p in Button{selected=p}label:{HStack{Text(p.name);Spacer();if selected===p{Image(systemName:"checkmark")}}}};Button("Nouveau profil"){selected=nil;editing=true};if selected != nil {Button("Modifier le profil"){editing=true}} }.navigationTitle("Mes profils").sheet(isPresented:$editing){ProfileForm(profile:selected,onSave:{p in selected=p;editing=false;tab=0})} }.tabItem{Label("Profil",systemImage:"person.crop.circle")}.tag(3)
 }.onAppear{if selected==nil{selected=profiles.first;if selected==nil{tab=3}}}
 }
 func advice(_ r:Reading)->String {if r.s>=180 || r.d>=120{return "Valeur très élevée. Sans symptôme grave, répétez après 5 minutes de repos et demandez un avis médical urgent si elle persiste."};if r.s<90 || r.d<60{return "Valeur basse possible. Asseyez-vous si vous êtes étourdi. Consultez si cela persiste."};if r.s>=135 || r.d>=85{return "Valeur élevée. Répétez au calme. Si la moyenne à domicile reste élevée, consultez votre médecin."};return "Poursuivez votre suivi régulier. Une mesure isolée ne suffit pas à établir un diagnostic."}
}
extension View {func panel()->some View{self.frame(maxWidth:.infinity,alignment:.leading).padding(20).background(.white,in:RoundedRectangle(cornerRadius:22))}}
struct MeasureForm:View {
 @Environment(\.modelContext) private var context
 let profile:Profile;let onSave:()->Void
 @State private var s = ""
 @State private var d = ""
 @State private var pulse = ""
 @State private var note = ""
 @State private var error = ""
 var valid:Bool {guard let a=Int(s),let b=Int(d) else{return false};return (40...350).contains(a)&&(20...250).contains(b)&&a>b&&(pulse.isEmpty||(20...300).contains(Int(pulse) ?? 0))}
 var body:some View{Form{Section("Au repos depuis 5 minutes"){TextField("Systolique (mmHg)",text:$s).keyboardType(.numberPad);TextField("Diastolique (mmHg)",text:$d).keyboardType(.numberPad);TextField("Pouls (facultatif)",text:$pulse).keyboardType(.numberPad);TextField("Notes",text:$note,axis:.vertical)};Button("Enregistrer"){guard let a=Int(s),let b=Int(d),valid else{return};let r=Reading(s:a,d:b,pulse:pulse,note:note);profile.readings.append(r);do{try context.save();s="";d="";pulse="";note="";onSave()}catch{context.rollback();self.error="Impossible d’enregistrer."}}.disabled(!valid);if !error.isEmpty{Text(error)}}.navigationTitle("Nouvelle mesure")}
}
struct ProfileForm:View {
 @Environment(\.modelContext) private var context
 @Environment(\.dismiss) private var dismiss
 let profile:Profile?;let onSave:(Profile)->Void
 @State private var name = ""
 @State private var age = ""
 @State private var sex = "Non précisé"
 @State private var height = ""
 @State private var weight = ""
 @State private var error = ""
 var body:some View{NavigationStack{Form{TextField("Prénom",text:$name);TextField("Âge",text:$age).keyboardType(.numberPad);Picker("Sexe",selection:$sex){ForEach(["Non précisé","Femme","Homme","Autre"],id:\.self){Text($0)}};TextField("Taille (cm)",text:$height).keyboardType(.decimalPad);TextField("Poids (kg)",text:$weight).keyboardType(.decimalPad);Button("Enregistrer"){guard let a=Int(age),(18...120).contains(a) else{return};let p=profile ?? Profile(name:name,age:a,sex:sex,height:height,weight:weight);p.name=name;p.age=a;p.sex=sex;p.height=height;p.weight=weight;if profile==nil{context.insert(p)};do{try context.save();onSave(p)}catch{context.rollback();self.error="Impossible d’enregistrer."}}.disabled(name.trimmingCharacters(in:.whitespaces).isEmpty || !(18...120).contains(Int(age) ?? 0));if !error.isEmpty{Text(error)}}.navigationTitle("Profil").toolbar{ToolbarItem(placement:.cancellationAction){Button("Annuler"){dismiss()}}}.onAppear{if let p=profile{name=p.name;age=String(p.age);sex=p.sex;height=p.height;weight=p.weight}}}}
}
