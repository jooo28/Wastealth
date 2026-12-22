import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Optional local text-only listing draft. Not encrypted; never stores photos,
/// location, identity proofs, account contact fields, order IDs or credentials.
class SellDraftStore {
  SellDraftStore(this.uid);
  final String uid;
  static const lifetime = Duration(days:7);
  static Future<void> _queue = Future<void>.value();
  String get _key => 'wastealth.sell-draft.v1.$uid';
  static const textLimits = {'title':160,'description':300,'quantity':32,'price':32,'category':40,'unit':20,'condition':40};
  static const flags = ['pickup','delivery','negotiable'];
  static Map<String,dynamic> sanitize(Map<String,dynamic> input) {
    final data=<String,dynamic>{};
    for(final e in textLimits.entries){final value=input[e.key];if(value is String)data[e.key]=value.length>e.value?value.substring(0,e.value):value;}
    for(final key in flags){final value=input[key];if(value is bool)data[key]=value;}
    return data;
  }
  Future<Map<String,dynamic>?> load() async {
    await _queue;
    try {
      final prefs=await SharedPreferences.getInstance();
      final raw=prefs.getString(_key);
      if(raw==null)return null;
      final value=jsonDecode(raw);
      if(value is! Map<String,dynamic> || value['savedAt'] is! int || value['data'] is! Map<String,dynamic>)return null;
      final age=DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(value['savedAt'] as int));
      if(age.isNegative||age>lifetime){await clear();return null;}
      return sanitize(value['data'] as Map<String,dynamic>);
    }catch(_){return null;}
  }
  Future<bool> save(Map<String,dynamic> data) {
    final raw=jsonEncode({'savedAt':DateTime.now().millisecondsSinceEpoch,'data':sanitize(data)});
    return _enqueue((prefs)=>prefs.setString(_key,raw));
  }
  Future<bool> clear()=>_enqueue((prefs)=>prefs.remove(_key));
  static Future<bool> _enqueue(Future<bool> Function(SharedPreferences) operation){
    final task=_queue.then((_)async{try{return await operation(await SharedPreferences.getInstance());}catch(_){return false;}});
    _queue=task.then((_){});
    return task;
  }
}
