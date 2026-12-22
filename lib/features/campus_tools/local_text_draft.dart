import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opt-in, unencrypted, device-local draft of public listing text only.
/// Separate namespace from Sell; no codes, contacts, locations or photos.
class LocalTextDraftStore {
  LocalTextDraftStore(this.uid, this.kind);
  final String uid, kind;
  static const kinds = {'lend', 'borrowNeed', 'swap', 'giveaway', 'kit', 'sos'};
  static const lifetime = Duration(days: 7);
  Duration get maxAge => kind == 'sos' ? const Duration(hours: 1) : lifetime;
  static Future<void> _queue = Future<void>.value();
  bool get valid => uid.isNotEmpty && kinds.contains(kind);
  String get key => 'wastealth.public-text-draft.v1.$uid.$kind';
  static Map<String, String> sanitize(Map<String, dynamic> input, {String? kind}) {
    final result = <String, String>{};
    for (final entry in (kind == 'sos' ? const {'title':100,'description':500} : const {'title':120,'description':1000}).entries) {
      final value = input[entry.key];
      if (value is String) {
        result[entry.key] = value.length > entry.value ? value.substring(0,entry.value) : value;
      }
    }
    return result;
  }
  Future<Map<String,String>?> load() {
    if (!valid) return Future.value(null);
    final task = _queue.then<Map<String,String>?>((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(key);
        if (raw == null) return null;
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String,dynamic> || decoded['savedAt'] is! int || decoded['data'] is! Map<String,dynamic>) {
          await prefs.remove(key);
          return null;
        }
        final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(decoded['savedAt'] as int));
        if (age.isNegative || age > maxAge) {
          await prefs.remove(key);
          return null;
        }
        return sanitize(decoded['data'] as Map<String,dynamic>,kind:kind);
      } catch (_) { return null; }
    });
    _queue = task.then((_){ });
    return task;
  }
  Future<bool> save(Map<String,dynamic> fields) {
    if (!valid) return Future.value(false);
    final raw = jsonEncode({'savedAt': DateTime.now().millisecondsSinceEpoch, 'data':sanitize(fields,kind:kind)});
    return _enqueue((p)=>p.setString(key,raw));
  }
  Future<bool> clear() => valid ? _enqueue((p)=>p.remove(key)) : Future.value(false);
  static Future<bool> _enqueue(Future<bool> Function(SharedPreferences) action) {
    final task = _queue.then((_) async {try {return await action(await SharedPreferences.getInstance());} catch (_) {return false;}});
    _queue = task.then((_){ });
    return task;
  }
}

class LocalTextDraftCard extends StatefulWidget {
  const LocalTextDraftCard({super.key, required this.kind, required this.title, required this.description, required this.busy});
  final String kind;
  final TextEditingController title, description;
  final bool busy;
  @override State<LocalTextDraftCard> createState()=>LocalTextDraftCardState();
}
class LocalTextDraftCardState extends State<LocalTextDraftCard> with AutomaticKeepAliveClientMixin<LocalTextDraftCard> {
  @override bool get wantKeepAlive => true;
  LocalTextDraftStore? _store;
  Timer? _timer;
  Map<String,String>? _saved, _pending;
  bool _ready=false, _auto=false, _dirty=false, _error=false, _writing=false, _restored=false, _finished=false;
  String? get _uid {try{return FirebaseAuth.instance.currentUser?.uid;}catch(_){return null;}}
  bool get _same => _store!=null && _store!.uid==_uid;
  String _t(String en,String bn)=>Localizations.localeOf(context).languageCode=='bn'?bn:en;
  @override void initState() {
    super.initState();
    widget.title.addListener(_changed);
    widget.description.addListener(_changed);
    final uid=_uid;
    if(uid!=null && LocalTextDraftStore.kinds.contains(widget.kind)) {
      _store=LocalTextDraftStore(uid,widget.kind);
      unawaited(_load());
    }
  }
  Future<void> _load() async {
    final data=await _store!.load();
    if(mounted&&_same)setState((){_saved=data;_ready=true;});
  }
  void _changed() {
    if(!_auto||_finished||!_same||widget.busy)return;
    _dirty=true;
    _pending=LocalTextDraftStore.sanitize({'title':widget.title.text,'description':widget.description.text},kind:widget.kind);
    _timer?.cancel();
    _timer=Timer(const Duration(milliseconds:450),()=>unawaited(_flush()));
  }
  Future<void> _flush({bool updateUi=true}) async {
    if(!_auto||!_dirty||_finished||!_same)return;
    _dirty=false;
    final data=_pending;
    if(data==null)return;
    final ok=await _store!.save(data);
    if(updateUi&&mounted&&_same&&_auto&&!_finished) {
      setState((){if(ok){_saved=data;_error=false;}else{_error=true;_auto=false;}});
    }
  }
  Future<void> _restore() async {
    if(!_same||_saved==null||widget.busy||_writing)return;
    // Recheck persisted expiry at the moment of restoration, not only mount.
    setState(()=>_writing=true);
    final fresh=await _store!.load();
    if(!mounted)return;
    setState((){_writing=false;_saved=fresh;});
    if(!_same||fresh==null||widget.busy)return;
    if(widget.title.text.isNotEmpty||widget.description.text.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t('Clear the current title and description before restoring.','খসড়া ফেরানোর আগে বর্তমান নাম ও বিবরণ খালি করুন।'))));
      return;
    }
    widget.title.text=fresh['title']??'';
    widget.description.text=fresh['description']??'';
    setState(()=>_restored=true);
  }
  Future<void> _delete() async {
    if(!_same)return;
    _timer?.cancel();_dirty=false;
    setState((){_auto=false;_writing=true;});
    final ok=await _store!.clear();
    if(mounted)setState((){_writing=false;_error=!ok;if(ok){_saved=null;_restored=false;}});
  }
  /// Call after the canonical backend publish succeeds, never before it.
  Future<void> clearAfterPublish() async {
    _finished=true;_timer?.cancel();_dirty=false;_auto=false;
    if(_same) {
      final ok=await _store!.clear();
      if(!ok&&mounted&&_same) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t('Published, but the local draft could not be removed.','প্রকাশ হয়েছে, তবে ডিভাইসের খসড়া মোছা যায়নি।'))));
      }
    }
  }
  @override void dispose() {
    _timer?.cancel();
    widget.title.removeListener(_changed);
    widget.description.removeListener(_changed);
    // The pending snapshot is captured on edit, before controller disposal.
    if(_dirty&&_auto&&!_finished)unawaited(_flush(updateUi:false));
    super.dispose();
  }
  @override Widget build(BuildContext context) {
    super.build(context);
    if(!_ready||!_same)return const SizedBox.shrink();
    final enabled=!widget.busy&&!_writing&&!_finished;
    return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(_t('Local text draft','ডিভাইসে লেখার খসড়া'),style:Theme.of(context).textTheme.titleMedium),
      Text(widget.kind=='sos'?_t('Optional: save public request text for up to one hour. Review the need again before publishing. No location, timing or private details are saved. Not encrypted.','ঐচ্ছিক: প্রকাশযোগ্য অনুরোধের লেখা এক ঘণ্টা পর্যন্ত রাখুন। প্রকাশের আগে প্রয়োজনটি আবার যাচাই করুন। স্থান, সময় বা ব্যক্তিগত তথ্য রাখা হয় না। এনক্রিপ্টেড নয়।'):_t('Optional: save only public title and description on this device. Restore is available for 7 days. Not encrypted. Do not include private information or ownership answers.','ঐচ্ছিক: শুধু প্রকাশযোগ্য নাম ও বিবরণ এই ডিভাইসে রাখুন। ৭ দিন পর্যন্ত ফেরানো যাবে। এনক্রিপ্টেড নয়। ব্যক্তিগত তথ্য বা মালিকানা যাচাইয়ের উত্তর লিখবেন না।')), 
      SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(_t('Auto-save text','স্বয়ংক্রিয়ভাবে লেখা রাখুন')),value:_auto,onChanged:enabled&&(_saved==null||_restored||_auto)?(v){setState(()=>_auto=v);if(v){_restored=true;_changed();}else{_timer?.cancel();_dirty=false;}}:null),
      if(_saved!=null)Wrap(spacing:8,runSpacing:4,children:[OutlinedButton.icon(onPressed:enabled?_restore:null,icon:const Icon(Icons.history),label:Text(_t('Restore text','লেখা ফেরান'))),TextButton.icon(onPressed:enabled?_delete:null,icon:const Icon(Icons.delete_outline),label:Text(_t('Delete draft','খসড়া মুছুন')))]),
      if(_error)Text(_t('Local draft operation failed.','ডিভাইসে খসড়ার কাজ সম্পন্ন হয়নি।'),style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ])));
  }
}
