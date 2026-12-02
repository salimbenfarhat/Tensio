package fr.tensio.app
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.unit.dp
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
private val green = Color(0xFF398B76)
private fun advice(s:Int,d:Int):String = when { s>=180 || d>=120 -> "Valeur très élevée. Sans symptôme grave, répétez après 5 minutes de repos et demandez un avis médical urgent si elle persiste."; s<90 || d<60 -> "Valeur basse possible. Asseyez-vous si vous êtes étourdi. Consultez si cela persiste."; s>=135 || d>=85 -> "Valeur élevée. Répétez au calme. Si la moyenne à domicile reste élevée, consultez votre médecin."; else -> "Poursuivez votre suivi régulier. Une mesure isolée ne suffit pas à établir un diagnostic." }
class MainActivity: ComponentActivity() {
 override fun onCreate(savedInstanceState:Bundle?) { super.onCreate(savedInstanceState); val prefs=getSharedPreferences("tensio",MODE_PRIVATE); setContent { MaterialTheme(colorScheme=lightColorScheme(primary=green,background=Color(0xFFF7F9F8),surface=Color.White)) {
 var profiles by remember { mutableStateOf(JSONArray(prefs.getString("profiles","[]")!!)) }; var measures by remember { mutableStateOf(JSONArray(prefs.getString("measures","[]")!!)) }; var selected by remember { mutableStateOf(prefs.getString("selected","")!!) }; var tab by remember { mutableStateOf(if(selected.isEmpty()) "Profil" else "Accueil") }
 fun save(){prefs.edit().putString("profiles",profiles.toString()).putString("measures",measures.toString()).putString("selected",selected).apply()}
 val profile=(0 until profiles.length()).map{profiles.getJSONObject(it)}.find{it.optString("id")==selected}; val rows=(0 until measures.length()).map{measures.getJSONObject(it)}.filter{it.optString("profile")==selected}.sortedByDescending{it.optLong("time")}
 Scaffold(containerColor=Color(0xFFF7F9F8),bottomBar={NavigationBar { listOf("Accueil","Mesure","Historique","Profil").forEach { t -> NavigationBarItem(selected=tab==t,onClick={tab=t},icon={Text(when(t){"Accueil"->"⌂";"Mesure"->"＋";"Historique"->"≋";else->"◎"})},label={Text(t)}) } }}) { padding -> Column(Modifier.padding(padding).padding(20.dp).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(14.dp)) {
 Text("tensio.",style=MaterialTheme.typography.headlineLarge,color=green); when(tab){
 "Profil" -> { Text("Mes profils",style=MaterialTheme.typography.headlineMedium); (0 until profiles.length()).forEach { i -> val p=profiles.getJSONObject(i); OutlinedButton(onClick={selected=p.getString("id");save()}){Text(p.getString("name")+if(selected==p.getString("id")) " ✓" else "")} }; key(selected){ var name by remember{mutableStateOf(profile?.optString("name")?:"")}; var age by remember{mutableStateOf(profile?.optString("age")?:"")}; var sex by remember{mutableStateOf(profile?.optString("sex")?:"")}; var height by remember{mutableStateOf(profile?.optString("height")?:"")}; var weight by remember{mutableStateOf(profile?.optString("weight")?:"")}; Field("Prénom",name){name=it};Field("Âge",age){age=it};Field("Sexe (facultatif)",sex){sex=it};Field("Taille (cm)",height){height=it};Field("Poids (kg)",weight){weight=it}; Button(enabled=name.isNotBlank()&&(age.toIntOrNull()?:0) in 18..120,onClick={val id=selected.ifEmpty{UUID.randomUUID().toString()}; val p=JSONObject().put("id",id).put("name",name).put("age",age).put("sex",sex).put("height",height).put("weight",weight); profiles=JSONArray((0 until profiles.length()).map{profiles.getJSONObject(it)}.filter{it.optString("id")!=id}+p);selected=id;save();tab="Accueil"}){Text("Enregistrer")}; OutlinedButton(onClick={selected="";save()}){Text("Nouveau profil")} } }
 "Mesure" -> { var s by remember{mutableStateOf("")};var d by remember{mutableStateOf("")};var p by remember{mutableStateOf("")};var note by remember{mutableStateOf("")};Text("Nouvelle mesure",style=MaterialTheme.typography.headlineMedium);Text("Au repos depuis 5 minutes, assis, bras à hauteur du cœur.");Field("Systolique (mmHg)",s){s=it};Field("Diastolique (mmHg)",d){d=it};Field("Pouls (bpm, facultatif)",p){p=it};Field("Notes",note){note=it};val a=s.toIntOrNull()?:0;val b=d.toIntOrNull()?:0;Button(enabled=profile!=null&&a in 40..350&&b in 20..250&&a>b&&(p.isBlank()||(p.toIntOrNull()?:0) in 20..300),onClick={measures=JSONArray(measures.toString()).put(JSONObject().put("profile",selected).put("s",a).put("d",b).put("p",p).put("note",note).put("time",System.currentTimeMillis()));save();tab="Accueil"}){Text("Enregistrer la mesure")};if(profile==null)Text("Créez un profil d’abord.") }
 "Historique" -> {Text("Historique",style=MaterialTheme.typography.headlineMedium);if(rows.isEmpty())Text("Aucune mesure");rows.forEach{r->Card{Column(Modifier.padding(16.dp).fillMaxWidth()){Text("${r.getInt("s")}/${r.getInt("d")} mmHg",style=MaterialTheme.typography.titleLarge);Text(SimpleDateFormat("dd/MM/yyyy HH:mm",Locale.FRANCE).format(Date(r.getLong("time"))));Text(r.optString("note"))}}} }
 else -> {Text("Bonjour ${profile?.optString("name")?:""}",style=MaterialTheme.typography.headlineMedium);rows.firstOrNull()?.let{r->Card{Column(Modifier.padding(20.dp).fillMaxWidth()){Text("DERNIÈRE MESURE");Text("${r.getInt("s")}/${r.getInt("d")}",style=MaterialTheme.typography.displayMedium);Text("mmHg · ${r.optString("p")} bpm")}};Text("Évolution · 7 dernières mesures");val recent=rows.take(7).reversed();Canvas(Modifier.fillMaxWidth().height(150.dp)){for(k in listOf("s","d")){val c=if(k=="s")green else Color(0xFF91C9B8);val pts=recent.mapIndexed{i,v->Offset(size.width*(i+0.5f)/recent.size,size.height*(1-v.getInt(k)/350f))};pts.zipWithNext().forEach{(a,b)->drawLine(c,a,b,4f)};pts.forEach{drawCircle(c,5f,it)}}};Text("Moyenne : ${recent.map{it.getInt("s")}.average().toInt()}/${recent.map{it.getInt("d")}.average().toInt()} mmHg");Card{Column(Modifier.padding(16.dp)){Text("Conseils",style=MaterialTheme.typography.titleMedium);Text(advice(r.getInt("s"),r.getInt("d")))}}}?:Text("Ajoutez votre première mesure.");Button(onClick={tab="Mesure"}){Text("＋ Nouvelle mesure")};Text("Douleur thoracique, essoufflement important, signes d’AVC ou perte de connaissance : appelez le 15 ou le 112, quelle que soit la tension. Ne modifiez pas votre traitement seul. Repères adultes hors grossesse.",style=MaterialTheme.typography.bodySmall) }
 } } } } } }
}
@Composable private fun Field(label:String,value:String,change:(String)->Unit){OutlinedTextField(value=value,onValueChange=change,label={Text(label)},modifier=Modifier.fillMaxWidth(),singleLine=true)}
