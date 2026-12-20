import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const AshtiApp());

const green = Color(0xFF087F6B);
const ink = Color(0xFF183B35);
const mealsBank = <String, List<Map<String, Object>>>{
  'فطور': [
    {'name':'فول مع خبز عربي وسلطة','items':['فول','خبز','طماطم','خيار'],'kcal':390},
    {'name':'زبادي مع شوفان وموز','items':['زبادي','شوفان','موز'],'kcal':340},
    {'name':'جبن مع خبز وخضار','items':['جبن','خبز','خيار','طماطم'],'kcal':360},
    {'name':'فلافل بالفرن مع سلطة','items':['فلافل','خبز','خيار','طماطم'],'kcal':410},
    {'name':'تونة وخبز وخضار','items':['تونة','خبز','خيار','طماطم'],'kcal':350},
  ],
  'غداء': [
    {'name':'دجاج مع أرز وسلطة','items':['دجاج','أرز','طماطم','خيار'],'kcal':560},
    {'name':'سمك مع بطاطس وسلطة','items':['سمك','بطاطس','خيار','طماطم'],'kcal':520},
    {'name':'عدس مع خبز وسلطة','items':['عدس','خبز','طماطم','خيار'],'kcal':490},
    {'name':'لحم مع أرز وخضار','items':['لحم','أرز','خضار'],'kcal':610},
    {'name':'فاصوليا مع خبز وسلطة','items':['فاصوليا','خبز','طماطم','خيار'],'kcal':500},
  ],
  'عشاء': [
    {'name':'ساندويتش تونة وخضار','items':['تونة','خبز','خيار','خس'],'kcal':330},
    {'name':'زبادي وخيار وخبز','items':['زبادي','خيار','خبز'],'kcal':290},
    {'name':'جبن وخضار وخبز','items':['جبن','خيار','طماطم','خبز'],'kcal':320},
    {'name':'شوربة عدس','items':['عدس','جزر','بصل'],'kcal':300},
    {'name':'فول خفيف وسلطة','items':['فول','طماطم','خيار'],'kcal':310},
  ],
  'وجبة خفيفة': [
    {'name':'تفاحة','items':['تفاح'],'kcal':95},
    {'name':'موزة','items':['موز'],'kcal':105},
    {'name':'زبادي','items':['زبادي'],'kcal':120},
    {'name':'حفنة مكسرات','items':['مكسرات'],'kcal':170},
    {'name':'برتقالة','items':['برتقال'],'kcal':80},
  ],
};

class AshtiApp extends StatelessWidget {
  const AshtiApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title:'اشتي أنحف', debugShowCheckedModeBanner:false,
    theme:ThemeData(useMaterial3:true, colorScheme:ColorScheme.fromSeed(seedColor:green),
      scaffoldBackgroundColor:const Color(0xFFF5F8F6), fontFamily:'Roboto'),
    home:const Directionality(textDirection:TextDirection.rtl,child:HomeScreen()),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState()=>_HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  final inventoryCtrl=TextEditingController();
  final health=Health();
  List<String> pantry=['بيض','فول','خبز','أرز','دجاج','زبادي','طماطم','خيار','موز','تفاح','عدس'];
  Map<String,Map<String,Object>> today={};
  Set<String> done={};
  double? weight;
  double? goal;
  int steps=0;
  double? activeKcal;
  bool syncing=false;
  String healthMessage='اربط Health Connect لمزامنة نشاطك ووزنك';
  int dayKey=0;

  @override void initState(){super.initState();_load();}
  @override void dispose(){inventoryCtrl.dispose();super.dispose();}
  int _todayKey(){final n=DateTime.now();return n.year*10000+n.month*100+n.day;}
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance();
    pantry=p.getStringList('pantry')??pantry;
    weight=p.getDouble('weight'); goal=p.getDouble('goal');
    dayKey=p.getInt('dayKey')??0;
    final raw=p.getString('today');
    if(raw!=null && dayKey==_todayKey()){
      final decoded=jsonDecode(raw) as Map<String,dynamic>;
      today=decoded.map((k,v)=>MapEntry(k,Map<String,Object>.from(v as Map)));
      done=(p.getStringList('done')??[]).toSet();
    }else{_makePlan();await _save();}
    if(mounted)setState((){});
  }
  Future<void> _save() async {
    final p=await SharedPreferences.getInstance();
    await p.setStringList('pantry',pantry); if(weight!=null)await p.setDouble('weight',weight!);
    if(goal!=null)await p.setDouble('goal',goal!);
    await p.setInt('dayKey',dayKey); await p.setString('today',jsonEncode(today));
    await p.setStringList('done',done.toList());
  }
  void _makePlan(){
    dayKey=_todayKey(); final rng=Random(dayKey);
    today={};
    for(final type in mealsBank.keys){
      final options=mealsBank[type]!;
      final available=options.where((m)=>(m['items'] as List<String>).any((x)=>pantry.any((p)=>p.toLowerCase().contains(x.toLowerCase())||x.toLowerCase().contains(p.toLowerCase())))).toList();
      final pool=available.isNotEmpty?available:options;
      today[type]=Map<String,Object>.from(pool[rng.nextInt(pool.length)]);
    }
    done={};
  }
  Future<void> _newPlan() async {setState((){_makePlan();});await _save();}
  Future<void> _swap(String type) async {
    final current=today[type]?['name'];
    final options=mealsBank[type]!.where((m)=>m['name']!=current).toList();
    final available=options.where((m)=>(m['items'] as List<String>).any((x)=>pantry.any((p)=>p.toLowerCase().contains(x.toLowerCase())||x.toLowerCase().contains(p.toLowerCase())))).toList();
    final pool=available.isNotEmpty?available:options;
    setState(()=>today[type]=Map<String,Object>.from(pool[Random().nextInt(pool.length)]));
    await _save();
  }
  Future<void> _addPantry() async {
    final value=inventoryCtrl.text.trim(); if(value.isEmpty)return;
    if(!pantry.contains(value)){setState(()=>pantry.add(value));await _save();}
    inventoryCtrl.clear();
  }
  Future<void> _profileDialog() async {
    final w=TextEditingController(text:weight?.toString()??'');
    final g=TextEditingController(text:goal?.toString()??'');
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('بيانات الوزن'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:w,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'وزنك الحالي (كجم)')),
        TextField(controller:g,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'الوزن المستهدف (كجم)')),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        FilledButton(onPressed:(){setState((){weight=double.tryParse(w.text.replaceAll(',','.'));goal=double.tryParse(g.text.replaceAll(',','.'));});_save();Navigator.pop(ctx);},child:const Text('حفظ'))]));
  }
  Future<void> _syncHealth() async {
    setState((){syncing=true;healthMessage='جارٍ الاتصال بـ Health Connect…';});
    try{
      await health.configure();
      final activity=await Permission.activityRecognition.request();
      if(!activity.isGranted && !activity.isLimited) throw Exception('اسمح بإذن التعرّف على النشاط من إعدادات الهاتف.');
      final types=[HealthDataType.STEPS,HealthDataType.WEIGHT,HealthDataType.ACTIVE_ENERGY_BURNED];
      final permissions=types.map((_)=>HealthDataAccess.READ).toList();
      final ok=await health.requestAuthorization(types,permissions:permissions);
      if(!ok) throw Exception('لم يتم منح صلاحيات قراءة البيانات. تحقق من إعدادات Health Connect.');
      final now=DateTime.now(); final start=DateTime(now.year,now.month,now.day);
      final s=await health.getTotalStepsInInterval(start,now);
      final data=await health.getHealthDataFromTypes(start,now,types);
      double? latestWeight; double calories=0;
      for(final point in data){
        if(point.type==HealthDataType.WEIGHT && point.value is NumericHealthValue) latestWeight=(point.value as NumericHealthValue).numericValue.toDouble();
        if(point.type==HealthDataType.ACTIVE_ENERGY_BURNED && point.value is NumericHealthValue) calories+=(point.value as NumericHealthValue).numericValue.toDouble();
      }
      setState((){steps=s??0;activeKcal=calories; if(latestWeight!=null)weight=latestWeight;healthMessage='تم تحديث البيانات من Health Connect';});
      await _save();
    }catch(e){setState(()=>healthMessage='تعذرت المزامنة: $e');}
    finally{if(mounted)setState(()=>syncing=false);}
  }
  int get plannedKcal=>today.values.fold(0,(a,m)=>a+(m['kcal'] as int));
  int get eatenKcal=>today.entries.where((e)=>done.contains(e.key)).fold(0,(a,e)=>a+(e.value['kcal'] as int));
  @override Widget build(BuildContext context){
    if(dayKey!=0 && dayKey!=_todayKey()){_makePlan();_save();}
    return Scaffold(
      appBar:AppBar(title:const Text('اشتي أنحف',style:TextStyle(fontWeight:FontWeight.w800,color:ink)),
        actions:[IconButton(onPressed:_profileDialog,icon:const Icon(Icons.person_outline),tooltip:'الملف الشخصي')]),
      body:ListView(padding:const EdgeInsets.fromLTRB(16,8,16,28),children:[
        Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF087F6B),Color(0xFF36AA88)]),borderRadius:BorderRadius.circular(22)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Text('خطوة صغيرة كل يوم 🌱',style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.bold)),
            const SizedBox(height:5),const Text('خطة مرنة تساعدك تبني عادات صحية',style:TextStyle(color:Colors.white70)),
            const SizedBox(height:16),Row(children:[
              _metric('الوزن',weight==null?'—':'${weight!.toStringAsFixed(1)} كجم'),
              const SizedBox(width:22),_metric('الهدف',goal==null?'—':'${goal!.toStringAsFixed(1)} كجم'),
              const SizedBox(width:22),_metric('سعرات الوجبات','$plannedKcal'),
            ])
          ])),
        const SizedBox(height:14),
        Row(children:[Expanded(child:Text('خطة اليوم',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold,color:ink))),
          TextButton.icon(onPressed:_newPlan,icon:const Icon(Icons.refresh),label:const Text('خطة جديدة'))]),
        Text('السعرات المحددة هنا تقديرية وليست وصفة طبية.',style:TextStyle(color:Colors.grey.shade700,fontSize:12)),
        const SizedBox(height:8),
        ...today.entries.map((entry)=>_mealCard(entry.key,entry.value)),
        Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18)),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('الموجود في البيت 🧺',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18,color:ink)),
          const SizedBox(height:5),const Text('أضف المكونات المتوفرة، وستحاول الخطة اختيار وجبات تناسبها.',style:TextStyle(fontSize:12,color:Colors.black54)),
          const SizedBox(height:10),Wrap(spacing:7,runSpacing:7,children:pantry.map((x)=>InputChip(label:Text(x),onDeleted:(){setState(()=>pantry.remove(x));_save();})).toList()),
          const SizedBox(height:8),Row(children:[Expanded(child:TextField(controller:inventoryCtrl,onSubmitted:(_)=>_addPantry(),decoration:const InputDecoration(hintText:'مثلاً: بطاطس، تونة…',border:OutlineInputBorder(),isDense:true))),
            const SizedBox(width:8),IconButton.filled(onPressed:_addPantry,icon:const Icon(Icons.add))]),
          const SizedBox(height:8),OutlinedButton.icon(onPressed:_newPlan,icon:const Icon(Icons.restaurant_menu),label:const Text('حدّث الوجبات حسب الموجود'))]))),
        const SizedBox(height:12),
        Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18)),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('النشاط والصحة',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18,color:ink)),
          const SizedBox(height:8),Text('الخطوات اليوم: $steps'),
          Text('السعرات النشطة: ${activeKcal==null?'—':activeKcal!.round()} kcal'),
          if(healthMessage.isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(healthMessage,style:const TextStyle(fontSize:12,color:Colors.black54))),
          const SizedBox(height:10),FilledButton.icon(onPressed:syncing?null:_syncHealth,icon:syncing?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.sync),label:Text(syncing?'جارٍ التحديث':'ربط / تحديث Health Connect')),
          const SizedBox(height:4),const Text('تتم قراءة الخطوات والوزن والسعرات النشطة فقط بعد منح الإذن. لا نغيّر سعرات الطعام بناءً على بيانات النشاط.',style:TextStyle(fontSize:11,color:Colors.black54)),
        ]))),
        const SizedBox(height:10),Center(child:Text('اشتي أنحف • التوازن والاستمرارية أهم من الحرمان',style:TextStyle(color:Colors.grey.shade600,fontSize:12))),
      ]),
    );
  }
  Widget _metric(String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white70,fontSize:11)),Text(value,style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.bold))]);
  Widget _mealCard(String type,Map<String,Object> meal){
    final selected=done.contains(type); final items=(meal['items'] as List).join(' • ');
    final icons={'فطور':Icons.wb_sunny_outlined,'غداء':Icons.lunch_dining,'عشاء':Icons.nightlight_outlined,'وجبة خفيفة':Icons.apple_outlined};
    return Card(elevation:0,margin:const EdgeInsets.only(bottom:9),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:Padding(padding:const EdgeInsets.all(12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      CircleAvatar(backgroundColor:const Color(0xFFE4F3EE),child:Icon(icons[type]??Icons.restaurant,color:green)),
      const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(type,style:const TextStyle(fontSize:12,color:green,fontWeight:FontWeight.bold)),
        Text(meal['name'].toString(),style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:ink)),
        Text(items,style:const TextStyle(fontSize:12,color:Colors.black54)),
        Text('${meal['kcal']} سعرة تقريباً',style:const TextStyle(fontSize:12,color:Colors.black54)),
        Row(children:[TextButton.icon(onPressed:()=>_swap(type),icon:const Icon(Icons.swap_horiz,size:18),label:const Text('بدّل الوجبة')),
          const Spacer(),Checkbox(value:selected,onChanged:(v){setState((){if(v==true)done.add(type);else done.remove(type);});_save();})])
      ]))
    ])));
  }
}
