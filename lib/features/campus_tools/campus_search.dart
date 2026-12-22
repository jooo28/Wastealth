import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';
import '../discovery/discovery_store.dart';
import '../discovery/smart_match.dart';
import '../lending/lending_screen.dart';
import '../marketplace/item_details_screen.dart';
import '../swap/swap_screen.dart';

String _t(BuildContext c, String en, String bn) => Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

/// No writes, saved queries, background scans or new security rules.
/// Results are bounded public listing reads under the existing user identity.
class CampusSearchResult {
  const CampusSearchResult(this.source, this.id, this.title, this.description, this.data, this.score);
  final String source, id, title, description;
  final Map<String, dynamic> data;
  final int score;
  static int relevance(String query, String title, String description) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return 0;
    if (title.toLowerCase().contains(normalized)) return 100;
    return SmartMatch.score(query, title, description);
  }
  static CampusSearchResult? from(String source, DocumentSnapshot<Map<String,dynamic>> doc, String uid, String query) {
    final d = doc.data();
    if (d == null) return null;
    final title = d['title'];
    final owner = d[source == 'listings' ? 'sellerId' : 'ownerId'];
    if (title is! String || title.trim().isEmpty || owner is! String || owner == uid) return null;
    if (source == 'listings' || source == 'lending_items') {
      if (DiscoveryItem.from(source, doc, uid) == null) return null;
    } else if (source == 'campus_posts') {
      if (d['status'] != 'open' || !['giveaway','kit','lost','found'].contains(d['kind'])) return null;
    } else if (source == 'swap_items') {
      if (d['status'] != 'open' || d['swapId'] != '') return null;
    } else if (source == 'campus_sos') {
      final expires = d['expiresAt'];
      if (d['status'] != 'open' || expires is! Timestamp || !expires.toDate().isAfter(DateTime.now())) return null;
    } else { return null; }
    final description = d['description'] is String ? d['description'] as String : '';
    final score = relevance(query, title, description);
    if (score < 55) return null;
    return CampusSearchResult(source, doc.id, title, description, d, score);
  }
  String get kind => source == 'campus_posts' ? '${data['kind']}' : source;
  Widget page() => switch(source) {
    'lending_items' => LendingItemDetails(id:id),
    'campus_posts' => CampusPostDetails(id:id),
    'swap_items' => SwapItemDetails(id:id),
    'campus_sos' => SosTransactionDetails(id:id),
    _ => ItemDetailsScreen(listingId:id,title:title,category:'${data['category']??''}',quantity:'${data['availableQuantity']??data['quantity']} ${data['unit']??''}',price:(SmartMatch.unitPrice(data)??0).round(),location:'${data['location']??''}',seller:'${data['sellerName']??''}',condition:'${data['condition']??''}',negotiable:data['negotiable']==true),
  };
}

class CampusUniversalSearch extends StatefulWidget {
  const CampusUniversalSearch({super.key});
  @override State<CampusUniversalSearch> createState()=>_CampusUniversalSearchState();
}
class _CampusUniversalSearchState extends State<CampusUniversalSearch> {
  final _query = TextEditingController();
  final _pages = <String,List<CampusSearchResult>>{};
  final _cursors = <String,List<QueryDocumentSnapshot<Map<String,dynamic>>>>{};
  final _ends = <String,bool>{};
  final _last = <String,QueryDocumentSnapshot<Map<String,dynamic>>>{};
  final _failed = <String>{};
  StreamSubscription<User?>? _auth;
  int _generation=0;
  String? _routeUid;
  bool _invalid=false;
  static const _sources = {'listings':40,'lending_items':40,'campus_posts':30,'swap_items':30,'campus_sos':20};
  String? _uid;
  String _filter = 'all';
  String _lastQuery = '';
  bool _busy = false, _searched = false;
  String? get _currentUid {try{return FirebaseAuth.instance.currentUser?.uid;}catch(_){return null;}}
  @override void initState(){super.initState();_routeUid=_currentUid;
    if (_routeUid != null) {
      _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (mounted && user?.uid != _routeUid && !_invalid) {
          setState(() {
            _invalid = true;
            _generation++;
            _pages.clear();
            _cursors.clear();
            _last.clear();
            _ends.clear();
            _failed.clear();
            _busy = false;
          });
        }
      });
    }
  }
  @override void dispose(){_generation++;_auth?.cancel();_query.dispose();super.dispose();}
  bool _same(String uid)=>!_invalid&&_routeUid==uid&&_currentUid==uid;
  String _label(BuildContext c,String kind)=>switch(kind){
    'listings'=>_t(c,'Buy','কেনাকাটা'), 'lending_items'=>_t(c,'Borrow','ধার নিন'),
    'giveaway'=>_t(c,'Giveaway','উপহার'), 'kit'=>_t(c,'Starter kits','স্টার্টার কিট'),
    'lost'||'found'||'campus_posts'=>_t(c,'Lost & Found / Campus posts','হারানো ও প্রাপ্তি / ক্যাম্পাস পোস্ট'),
    'swap_items'=>_t(c,'Swap','বিনিময়'), 'campus_sos'=>_t(c,'Campus SOS','ক্যাম্পাস সাহায্য'),
    _=>_t(c,'All','সব'),
  };
  Future<void> _loadSource(String source,String uid,int generation,
      List<QueryDocumentSnapshot<Map<String,dynamic>>> cursor) async {
    try {
      var q=FirebaseFirestore.instance.collection(source).orderBy(FieldPath.documentId).limit(_sources[source]!);
      if(cursor.isNotEmpty)q=q.startAfterDocument(cursor.last);
      final snapshot=await q.get(const GetOptions(source:Source.server)).timeout(const Duration(seconds:15));
      if(!mounted||generation!=_generation||!_same(uid))return;
      if(snapshot.metadata.isFromCache||snapshot.metadata.hasPendingWrites)throw StateError('Unconfirmed results');
      final results=<CampusSearchResult>[];
      for(final doc in snapshot.docs){final item=CampusSearchResult.from(source,doc,uid,_lastQuery);if(item!=null)results.add(item);}
      setState((){_pages[source]=results;_cursors[source]=cursor;
        if(snapshot.docs.isNotEmpty){_last[source]=snapshot.docs.last;}else{_last.remove(source);}
        _ends[source]=snapshot.docs.length<_sources[source]!;_failed.remove(source);});
    }catch(_){if(mounted&&generation==_generation&&_same(uid))setState(()=>_failed.add(source));}
  }
  Future<void> _search() async {
    if (_busy) return;
    final uid = _currentUid;
    final query = _query.text.trim();
    if(uid==null||!_same(uid)||query.isEmpty)return;
    FocusScope.of(context).unfocus();
    final generation=++_generation;
    setState((){_busy=true;_searched=true;_uid=uid;_lastQuery=query;_pages.clear();_cursors.clear();_last.clear();_ends.clear();_failed.clear();});
    await Future.wait([for(final source in _sources.keys)_loadSource(source,uid,generation,[])]);
    if(mounted&&generation==_generation&&_same(uid))setState(()=>_busy=false);
  }
  Future<void> _move(String source,int direction) async {
    final uid=_uid;
    if(_busy||uid==null||!_same(uid))return;
    final cursor=<QueryDocumentSnapshot<Map<String,dynamic>>>[...?_cursors[source]];
    if(direction==1){final last=_last[source];if(last==null||_ends[source]==true)return;cursor.add(last);}
    if(direction==-1){if(cursor.isEmpty)return;cursor.removeLast();}
    final generation=++_generation;
    setState(()=>_busy=true);
    await _loadSource(source,uid,generation,cursor);
    if(mounted&&generation==_generation&&_same(uid))setState(()=>_busy=false);
  }
  String _sourceLabel(BuildContext c,String source)=>source=='campus_posts'?_t(c,'Campus posts','ক্যাম্পাস পোস্ট'):_label(c,source);
  Widget _pageControls(BuildContext c,String source)=>Wrap(spacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
    Text(_sourceLabel(c,source), style: Theme.of(c).textTheme.labelMedium),
    if (!(_cursors[source]?.isEmpty??true)) TextButton(onPressed:_busy||(_cursors[source]?.isEmpty??true)?null:()=>_move(source,-1),child:Text(_t(c,'Previous','আগের পাতা'))),
    if (_ends[source]==false) TextButton(onPressed:_busy||_ends[source]!=false||!_last.containsKey(source)?null:()=>_move(source,1),child:Text(_t(c,'Next','পরের পাতা'))),
    IconButton(onPressed:_busy?null:()=>_move(source,0),tooltip:_t(c,'Refresh results','ফলাফল হালনাগাদ'),icon:const Icon(Icons.refresh)),
  ]);
  @override Widget build(BuildContext context){
    final user=_invalid?null:_currentUid;
    final visible=_uid!=null&&_uid==user?_pages.entries.where((e)=>!_failed.contains(e.key)).expand((e)=>e.value).where((r)=>_filter=='all'||r.kind==_filter||(_filter=='lost'&&r.kind=='found')).toList():<CampusSearchResult>[];
    visible.sort((a,b){final score=b.score.compareTo(a.score);return score!=0?score:a.title.compareTo(b.title);});
    return Scaffold(appBar:AppBar(title:Text(_t(context,'Campus search','ক্যাম্পাস অনুসন্ধান'),maxLines:2),toolbarHeight:MediaQuery.textScalerOf(context).scale(16)>20?80:56,actions:const[AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(16),children:[
      Text(_t(context,'Find it across campus','ক্যাম্পাসজুড়ে খুঁজুন'),style:Theme.of(context).textTheme.headlineSmall),
      Text(_t(context,'Find items, offers and help across campus. Explore more results below.','ক্যাম্পাসজুড়ে পণ্য, প্রস্তাব ও সাহায্য খুঁজুন। নিচে আরও ফলাফল দেখুন।')),
      const SizedBox(height:16),
      TextField(controller:_query,maxLength:120,enabled:!_busy,textInputAction:TextInputAction.search,onSubmitted:(_)=>_search(),decoration:InputDecoration(labelText:_t(context,'What do you need?','কী প্রয়োজন?'),prefixIcon:const Icon(Icons.search))),
      FilledButton.icon(onPressed:_busy||user==null||!_same(user)?null:_search,icon:const Icon(Icons.search),label:Text(_t(context,'Search','খুঁজুন'))),
      if(_busy)Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const LinearProgressIndicator(),const SizedBox(height:8),Text(_t(context,'Searching campus sources…','ক্যাম্পাসের উৎসগুলোতে খোঁজা হচ্ছে…'))])),
      if(user==null||!_same(user))Text(_t(context,'Sign in and reopen this screen.','লগইন করে স্ক্রিনটি আবার খুলুন।')),
      if(_searched&&_uid==user)...[
        const SizedBox(height:12),
        Text('${_t(context,'Results shown for','দেখানো ফলাফল')}: $_lastQuery'),
        if(_failed.isNotEmpty) Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(_t(context,'Some results are unavailable. Check your connection or try again.','কিছু ফলাফল পাওয়া যায়নি। সংযোগ পরীক্ষা করুন অথবা আবার চেষ্টা করুন।')))),
        Wrap(spacing:6,runSpacing:6,children:[for(final kind in ['all','listings','lending_items','giveaway','kit','lost','swap_items','campus_sos']) ChoiceChip(label:Text(_label(context,kind)),selected:_filter==kind,onSelected:(_)=>setState(()=>_filter=kind))]),
        for(final source in _sources.keys)_pageControls(context,source),
        if(!_busy&&_failed.isEmpty&&visible.isEmpty)const CampusEmptyState(titleEn:'No matches here',titleBn:'এখানে কোনো মিল নেই',icon:Icons.search),
        for(final result in visible) Card(child:ListTile(title:Text(result.title),subtitle:Text('${_label(context,result.kind)}\n${result.description}',maxLines:3,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:(){if(_uid!=null&&_same(_uid!))Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>result.page()));})),
      ],
    ]));
  }
}
