import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import '../../core/release/online_mutation.dart';
import '../../core/widgets/scoped_live_pages.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import '../../core/widgets/app_preference_actions.dart';

String _t(BuildContext c,String en,String bn)=>Localizations.localeOf(c).languageCode=='bn'?bn:en;
String _kind(BuildContext c,String v)=>switch(v){
  'student'=>_t(c,'Student','শিক্ষার্থী'),'listing'=>_t(c,'Sale listing','বিক্রয় পণ্য'),
  'lend_item'=>_t(c,'Lending item','ধারের পণ্য'),'swap_item'=>_t(c,'Swap item','বিনিময়ের পণ্য'),
  'loan'=>_t(c,'Loan','ধার'),'order'=>_t(c,'Order','অর্ডার'),'swap'=>_t(c,'Swap','বিনিময়'),
  'campus'=>_t(c,'Campus exchange','ক্যাম্পাস আদান-প্রদান'),'sos'=>_t(c,'Campus SOS','ক্যাম্পাস সহায়তা'),
  'chat'||'context_chat'=>_t(c,'Conversation','কথোপকথন'),_=>v};
String _category(BuildContext c,String v)=>switch(v){'spam'=>_t(c,'Spam','স্প্যাম'),'harassment'=>_t(c,'Harassment','হয়রানি'),'fraud'=>_t(c,'Fraud','প্রতারণা'),'unsafe'=>_t(c,'Unsafe content','অনিরাপদ বিষয়'),'dispute'=>_t(c,'Transaction dispute','লেনদেনের অভিযোগ'),_=>_t(c,'Other','অন্যান্য')};
String _status(BuildContext c,String v)=>switch(v){'pending'=>_t(c,'Pending review','পর্যালোচনার অপেক্ষায়'),'reviewing'=>_t(c,'Under review','পর্যালোচনাধীন'),'resolved'=>_t(c,'Resolved','নিষ্পত্তি হয়েছে'),'dismissed'=>_t(c,'Closed without action','ব্যবস্থা ছাড়াই বন্ধ'),_=>v};

class SafetyStore {
  static FirebaseFirestore get _db=>FirebaseFirestore.instance;
  static String get _uid=>FirebaseAuth.instance.currentUser!.uid;
  static CollectionReference<Map<String,dynamic>> get cases=>_db.collection('moderation_cases').doc(_uid).collection('moderation_case_entries');
  static CollectionReference<Map<String,dynamic>> get blocks=>_db.collection('student_blocks').doc(_uid).collection('peers');
  static Future<void> report(String kind,String target,String category,String reason) async {
    final uid=_uid;
    final quota=_db.collection('moderation_quota').doc(uid);
    final id='${kind}_$target';
    final entry=_db.collection('moderation_cases').doc(uid).collection('moderation_case_entries').doc(id);
    await _db.runTransaction((tx) async {
      final old=(await tx.get(quota)).data();
      final start=old?['windowStart'];
      final reset=start is! Timestamp||DateTime.now().difference(start.toDate())>=const Duration(hours:24);
      final count=reset?1:(old?['count'] as int)+1;
      if(count>5){throw StateError('quota');}
      tx.set(quota,{'windowStart':reset?FieldValue.serverTimestamp():start,'count':count,'lastCaseId':id,'updatedAt':FieldValue.serverTimestamp()});
      tx.set(entry,{'kind':kind,'targetId':target,'category':category,'reason':reason,'status':'pending','createdAt':FieldValue.serverTimestamp()});
    });
  }
  static Future<void> setBlocked(String peer,bool value) async {
    final ref=blocks.doc(peer);
    if(value){await ref.set({'createdAt':FieldValue.serverTimestamp()});}
    else{await ref.delete();}
  }
}

/// The case target is verified by Firestore rules, not trusted from UI input.
class SafetyReportPage extends StatefulWidget {
  final String? kind,target;
  const SafetyReportPage({super.key,this.kind,this.target});
  @override State<SafetyReportPage> createState()=>_SafetyReportPageState();
}
class _SafetyReportPageState extends State<SafetyReportPage> {
  static const kinds=['student','listing','lend_item','swap_item','loan','order','swap','campus','sos','chat','context_chat'];
  late String kind=widget.kind??'student';
  String category='other';
  late final target=TextEditingController(text:widget.target??'');
  final reason=TextEditingController();
  bool busy=false;
  bool get dispute=>['loan','order','swap','campus','sos'].contains(kind);
  @override void dispose(){target.dispose();reason.dispose();super.dispose();}
  Future<void> submit() async {
    final id=target.text.trim(),note=reason.text.trim();
    if(busy||!RegExp(r'^[A-Za-z0-9_-]{1,180}$').hasMatch(id)||note.length<10||note.length>1000){return;}
    setState(()=>busy=true);
    try{
      await SafetyStore.report(kind,id,category,note);
      if(!mounted){return;}
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'Private case submitted.','ব্যক্তিগত অভিযোগ জমা হয়েছে।'))));
      Navigator.pop(context);
    }catch(_){
      if(mounted){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'Unable to submit. Check verification, target, existing case and daily limit.','জমা হয়নি। যাচাই, সঠিক আইডি, আগের অভিযোগ ও দৈনিক সীমা পরীক্ষা করুন।'))));}
    }finally{if(mounted){setState(()=>busy=false);}}
  }
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(_t(c,'Report or dispute','রিপোর্ট বা অভিযোগ')),actions:const[AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(18),children:[
    Text(_t(c,'Only an authorized operator reviews your report. A report is not proof of wrongdoing. For immediate danger, contact appropriate campus authorities.','শুধু অনুমোদিত অপারেটর রিপোর্ট পর্যালোচনা করবেন। রিপোর্ট অপরাধের প্রমাণ নয়। তাৎক্ষণিক বিপদে সংশ্লিষ্ট ক্যাম্পাস কর্তৃপক্ষের সাহায্য নিন।')),
    const SizedBox(height:14),
    DropdownButton<String>(isExpanded:true,value:kind,onChanged:busy||widget.kind!=null?null:(v){if(v!=null){setState((){kind=v;category='other';});}},items:[for(final k in kinds)DropdownMenuItem(value:k,child:Text(_kind(c,k)))]),
    TextField(controller:target,readOnly:widget.target!=null,enabled:!busy,maxLength:180,decoration:InputDecoration(labelText:_t(c,'Target / transaction reference ID','সংশ্লিষ্ট ব্যক্তি বা লেনদেনের রেফারেন্স আইডি'))),
    DropdownButton<String>(isExpanded:true,value:category,onChanged:busy?null:(v){if(v!=null){setState(()=>category=v);}},items:[for(final k in ['spam','harassment','fraud','unsafe',if(dispute)'dispute','other'])DropdownMenuItem(value:k,child:Text(_category(c,k)))]),
    TextField(controller:reason,enabled:!busy,maxLength:1000,maxLines:5,decoration:InputDecoration(labelText:_t(c,'Explain the issue (at least 10 characters)','সমস্যাটি লিখুন (অন্তত ১০ অক্ষর)'))),
    Text(_t(c,'Do not include ID-card images, passwords, payment credentials or handover PINs. Up to five new cases in a 24-hour window; one case per target.','পরিচয়পত্রের ছবি, পাসওয়ার্ড, পেমেন্ট তথ্য বা হস্তান্তরের পিন দেবেন না। ২৪ ঘণ্টার নির্ধারিত সময়ে সর্বোচ্চ পাঁচটি নতুন অভিযোগ; প্রতি বিষয়ে একটি অভিযোগ।')),
    const SizedBox(height:12),FilledButton(onPressed:busy?null:submit,child:Text(_t(c,busy?'Submitting…':'Submit private case',busy?'জমা হচ্ছে…':'ব্যক্তিগত অভিযোগ জমা দিন'))),
  ]));
}

class SafetyActions extends StatelessWidget {
  final String kind,target;
  final String? peer;
  const SafetyActions({super.key,required this.kind,required this.target,this.peer});
  @override Widget build(BuildContext c){
    final uid=FirebaseAuth.instance.currentUser?.uid;
    if(uid==null||target.isEmpty||kind=='student'&&target==uid){return const SizedBox.shrink();}
    return PopupMenuButton<String>(tooltip:_t(c,'Safety options','নিরাপত্তা অপশন'),icon:const Icon(Icons.shield_outlined),
      onSelected:(value){
        if(value=='report'){Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>SafetyReportPage(kind:kind,target:target)));}
        else if(value=='block'&&peer!=null){Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>SafetyCenter(focusPeer:peer)));}
      },itemBuilder:(_)=>[PopupMenuItem(value:'report',child:Text(_t(c,'Report or dispute','রিপোর্ট বা অভিযোগ'))),if(peer!=null&&peer!.isNotEmpty&&peer!=uid)PopupMenuItem(value:'block',child:Text(_t(c,'Block / unblock student','শিক্ষার্থী ব্লক / আনব্লক')))]);
  }
}

class SafetyCenter extends StatefulWidget {
  final String? focusPeer;
  const SafetyCenter({super.key,this.focusPeer});
  @override
  State<SafetyCenter> createState() => _SafetyCenterState();
}

class _SafetyCenterState extends State<SafetyCenter> {
  late final String? _uid;
  StreamSubscription<User?>? _auth;
  bool _invalid = false;
  final _busy = <String>{};
  Stream<DocumentSnapshot<Map<String,dynamic>>>? _focus;
  bool get _same => !_invalid && _uid != null &&
      FirebaseAuth.instance.currentUser?.uid == _uid;
  CollectionReference<Map<String,dynamic>> get _blocks => FirebaseFirestore.instance
      .collection('student_blocks').doc(_uid!).collection('peers');
  CollectionReference<Map<String,dynamic>> get _cases => FirebaseFirestore.instance
      .collection('moderation_cases').doc(_uid!).collection('moderation_case_entries');

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    if (_uid != null && widget.focusPeer != null) {
      _focus = _blocks.doc(widget.focusPeer!).snapshots(includeMetadataChanges: true);
    }
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != _uid && !_invalid) {
        setState(() => _invalid = true);
      }
    });
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _toggle(String id, bool value) async {
    if (!_same || _busy.contains(id) || id == _uid) return;
    final uid = _uid!;
    final ref = _blocks.doc(id);
    setState(() => _busy.add(id));
    try {
      // Confirm the intended state on the server; do not queue private block
      // mutations offline or derive the account from a later authentication.
      await OnlineMutation.run(uid, (tx) async {
        final snap = await tx.get(ref);
        if (value && !snap.exists) {
          tx.set(ref, {'createdAt': FieldValue.serverTimestamp()});
        } else if (!value && snap.exists) {
          tx.delete(ref);
        }
      });
    } catch (_) {
      if (mounted && _same) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t(context,
          'Unable to confirm block update. Reconnect and check the current status.',
          'ব্লক পরিবর্তন নিশ্চিত করা যায়নি। সংযোগ দিয়ে বর্তমান অবস্থা দেখুন।'))));
      }
    } finally {
      if (mounted) {
        setState(() => _busy.remove(id));
      }
    }
  }

  Widget _page(BuildContext c, {required bool cases}) => ScopedLivePages(
    key: ValueKey((_uid, cases)), uid: _uid!, scope: cases ? 'safety-cases' : 'safety-blocks',
    pageSize: 30,
    sources: [LivePageSource(cases ? _cases : _blocks,
      cases ? 'Cases' : 'Blocked students', cases ? 'অভিযোগ' : 'ব্লক করা শিক্ষার্থী')],
    builder: (c, docs, cached, controls) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (cached) Text(_t(c,'Waiting for an update…','হালনাগাদের অপেক্ষায়…'))
      else ...[
        if (docs.isEmpty) CampusEmptyState(titleEn:cases?'No cases here':'No blocked students here',titleBn:cases?'এখানে অভিযোগ নেই':'এখানে ব্লক করা শিক্ষার্থী নেই',icon:cases?Icons.shield_outlined:Icons.person_off_outlined,compact:true),
        for (final d in docs) if (cases)
          Card(key: ValueKey(d.id), child: ListTile(
            title: Text('${_kind(c,"${d.data()['kind']}")} · ${_status(c,"${d.data()['status']}")}'),
            subtitle: Text.raw('${d.data()['targetId']}\n${d.data()['reason']}')))
        else ListTile(key: ValueKey(d.id), title: Text.raw(d.id), trailing: TextButton(
          onPressed: _busy.contains(d.id) ? null : () => _toggle(d.id,false),
          child: Text(_t(c,'Unblock','আনব্লক')))),
      ],
      controls,
    ]),
  );

  @override
  Widget build(BuildContext c) {
    if (!_same) {
      return Scaffold(appBar: AppBar(title: Text(_t(c,'Safety center','নিরাপত্তা কেন্দ্র'))),
        body: Center(child: Text(_t(c,'Sign in and reopen this screen.','লগইন করে স্ক্রিনটি আবার খুলুন।'))));
    }
    return Scaffold(appBar: AppBar(title: Text(_t(c,'Safety center','নিরাপত্তা কেন্দ্র')),actions: const [AppPreferenceActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_t(c,'Blocking stops new chat messages in both directions. Previous messages and existing transaction obligations remain available.','ব্লক করলে উভয় দিকের নতুন চ্যাট বন্ধ হয়। পুরোনো বার্তা ও বিদ্যমান লেনদেনের দায়বদ্ধতা বহাল থাকে।')),
        if (_focus != null) StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream: _focus, builder: (c,s) {
          if (!_same) return const SizedBox.shrink();
          if (s.hasError) {
            return Text(_t(c,'Block status unavailable','ব্লকের অবস্থা পাওয়া যায়নি'));
          }
          if (!s.hasData) return const LinearProgressIndicator();
          final data = s.data!;
          final blocked = data.exists;
          final confirmed = !data.metadata.isFromCache && !data.metadata.hasPendingWrites;
          return OutlinedButton.icon(onPressed: confirmed && !_busy.contains(widget.focusPeer!) ? () => _toggle(widget.focusPeer!,!blocked) : null,
            icon: Icon(blocked ? Icons.lock_open : Icons.block),
            label: Text(confirmed ? _t(c,blocked?'Unblock this student':'Block this student',blocked?'আনব্লক করুন':'এই শিক্ষার্থীকে ব্লক করুন') : _t(c,'Updating…','হালনাগাদ হচ্ছে…')));
        }),
        FilledButton.icon(onPressed: () {
          if (_same) {
            Navigator.of(c).push<void>(MaterialPageRoute(builder: (_) => const SafetyReportPage()));
          }
        },
          icon: const Icon(Icons.flag_outlined), label: Text(_t(c,'New report or dispute','নতুন রিপোর্ট বা অভিযোগ'))),
        const SizedBox(height:20), Text(_t(c,'My cases','আমার অভিযোগ'),style:Theme.of(c).textTheme.titleLarge),
        _page(c,cases:true),
        const SizedBox(height:20), Text(_t(c,'Blocked students','ব্লক করা শিক্ষার্থী'),style:Theme.of(c).textTheme.titleLarge),
        _page(c,cases:false),
      ]));
  }
}
