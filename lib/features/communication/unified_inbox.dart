import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/release/inbox_read_state.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../chat/chat_screen.dart';
import '../lending/lending_screen.dart';
import 'context_chat.dart';

typedef _Doc = QueryDocumentSnapshot<Map<String,dynamic>>;
class _Entry {
  const _Entry({required this.kind,required this.doc,required this.title,required this.message,required this.at,required this.unread});
  final String kind,title,message;
  final _Doc doc;
  final int at;
  final bool? unread;
}

/// Single account-scoped inbox for all three existing communication systems.
/// Reads are explicit, server-only and bounded. No copied private message index.
class UnifiedInbox extends StatefulWidget {
  const UnifiedInbox({super.key});
  @override State<UnifiedInbox> createState()=>_UnifiedInboxState();
}
class _UnifiedInboxState extends State<UnifiedInbox> {
  static const _size=15;
  static const _sources=['sale','context','lender','borrower'];
  final _cursors=<String,_Doc?>{};
  Map<String,int> _hiddenSales={};
  final _previous=<Map<String,_Doc?>>[];
  late final String? _uid;
  StreamSubscription<User?>? _auth;
  bool _invalid=false,_busy=false,_error=false,_hasNext=false;
  int _generation=0;
  static const _scanLimit=500;
  bool _scanning=false,_scanFailed=false,_scanComplete=false;
  InboxUnreadScan? _scanResult;
  int _scanRecords=0;
  List<_Entry> _entries=[];
  Map<String,_Doc?> _next={};
  String _filter='all';
  bool get _same=>!_invalid&&_uid!=null&&FirebaseAuth.instance.currentUser?.uid==_uid;
  String _t(String en,String bn)=>communicationText(context,en,bn);
  FirebaseFirestore get _db=>FirebaseFirestore.instance;
  @override void initState(){
    super.initState();_uid=FirebaseAuth.instance.currentUser?.uid;
    _auth=FirebaseAuth.instance.authStateChanges().listen((user){
      if(mounted&&user?.uid!=_uid){setState((){_invalid=true;_generation++;_entries=[];_hiddenSales={};_busy=false;_next={};_previous.clear();_cursors.clear();_scanning=false;_scanResult=null;_scanFailed=false;_scanRecords=0;});}
    });
    _load();
  }
  @override void dispose(){_generation++;_auth?.cancel();super.dispose();}
  static int? _micros(Object? v)=>v is Timestamp?v.toDate().microsecondsSinceEpoch:null;
  Query<Map<String,dynamic>> _query(String source){
    final uid=_uid!;
    return switch(source){
      'sale'=>_db.collection('conversations').where('participantIds',arrayContains:uid),
      'context'=>_db.collection('campus_conversations').where('participantIds',arrayContains:uid),
      'lender'=>_db.collection('lending_loans').where('lenderId',isEqualTo:uid),
      _=>_db.collection('lending_loans').where('borrowerId',isEqualTo:uid),
    };
  }
  void _check(int generation){if(!_same||!mounted||generation!=_generation)throw StateError('Inbox account or request changed');}
  Future<bool?> _incomingUnread(_Doc doc,String peer,Object? sender,int? latest,
      DocumentSnapshot<Map<String,dynamic>> read,int generation) async {
    final readValue=read.data()?['readAt'];
    if(read.exists&&readValue is! Timestamp)return null;
    final readAt=_micros(readValue);
    if(latest==null||latest<=0)return null;
    if(sender==peer)return unreadConversation(uid:_uid!,sender:peer,latestMicros:latest,readMicros:readAt);
    if(sender!=_uid)return null;
    // A last outgoing message alone is not proof that incoming messages were
    // read. Look up the newest peer message, using the staged composite index.
    if(readAt!=null&&readAt>=latest)return false;
    try{
      final incoming=await doc.reference.collection('messages').where('senderId',isEqualTo:peer)
        .orderBy('createdAt',descending:true).limit(1).get(const GetOptions(source:Source.server));
      _check(generation);
      if(incoming.metadata.isFromCache||incoming.metadata.hasPendingWrites)return null;
      if(incoming.docs.isEmpty)return false;
      final msg=incoming.docs.first.data();
      if(msg['senderId']!=peer)return null;
      return unreadConversation(uid:_uid!,sender:msg['senderId'],latestMicros:_micros(msg['createdAt']),readMicros:readAt);
    }on FirebaseException catch(e){
      _check(generation);
      if(e.code=='failed-precondition')return null; // index absent/building
      rethrow;
    }
  }
  Future<_Entry?> _entry(String source,_Doc doc,int generation)async{
    _check(generation);final d=doc.data(),uid=_uid!;
    if(source=='sale'){
      final buyer=d['buyerId'],seller=d['sellerId'];
      if(![buyer,seller].contains(uid)||buyer is! String||seller is! String||buyer==seller)throw StateError('Invalid participants');
      final hiddenAt=_hiddenSales[doc.id];
      final latestAt=d['lastMessageAt'];
      if(hiddenAt!=null&&(latestAt is Timestamp?latestAt.millisecondsSinceEpoch:0)<=hiddenAt)return null;
      final n=d[buyer==uid?'buyerUnreadCount':'sellerUnreadCount'];
      return _Entry(kind:'sale',doc:doc,title:'${d['itemTitle']??''}',message:'${d['lastMessage']??''}',at:_micros(d['lastMessageAt'])??0,unread:n is int&&n>=0?n>0:null);
    }
    if(source=='context'){
      final parties=d['participantIds'];
      if(parties is! List||parties.length!=2||!parties.contains(uid)||parties.any((v)=>v is! String)||parties[0]==parties[1]||!['swap','campus','sos'].contains(d['kind'])||d['sourceId'] is! String)throw StateError('Invalid context');
      final read=await doc.reference.collection('read_state').doc(uid).get(const GetOptions(source:Source.server));
      _check(generation);
      if(read.metadata.isFromCache||read.metadata.hasPendingWrites)throw StateError('Read state not confirmed');
      final at=_micros(d['lastMessageAt']);
      final peer=parties.firstWhere((v)=>v!=uid) as String;
      final unread=await _incomingUnread(doc,peer,d['lastSenderId'],at,read,generation);
      _check(generation);
      return _Entry(kind:'context',doc:doc,title:'${d['kind']}',message:'${d['lastMessage']??''}',at:at??0,unread:unread);
    }
    if(d[source=='lender'?'lenderId':'borrowerId']!=uid)throw StateError('Invalid loan participant');
    final peer=d[source=='lender'?'borrowerId':'lenderId'];
    if(peer is! String||peer.isEmpty||peer==uid)throw StateError('Invalid loan peer');
    final latest=await doc.reference.collection('messages').orderBy('createdAt',descending:true).limit(1).get(const GetOptions(source:Source.server));
    _check(generation);
    if(latest.metadata.isFromCache||latest.metadata.hasPendingWrites)throw StateError('Messages not confirmed');
    if(latest.docs.isEmpty)return null;
    final msg=latest.docs.first.data();
    final read=await doc.reference.collection('read_state').doc(uid).get(const GetOptions(source:Source.server));
    _check(generation);
    if(read.metadata.isFromCache||read.metadata.hasPendingWrites)throw StateError('Read state not confirmed');
    final at=_micros(msg['createdAt']);
    final unread=await _incomingUnread(doc,peer,msg['senderId'],at,read,generation);
    _check(generation);
    return _Entry(kind:'loan',doc:doc,title:'${d['title']??''}',message:'${msg['text']??''}',at:at??0,unread:unread);
  }
  Future<void> _load()async{
    if(!_same||_busy||_scanning)return;
    final generation=++_generation;
    setState((){_busy=true;_error=false;_entries=[];_hasNext=false;_scanResult=null;_scanFailed=false;_scanRecords=0;});
    try{
      final prefs=await SharedPreferences.getInstance();_check(generation);
      final hidden=<String,int>{};
      for(final raw in prefs.getStringList('hidden_chats_${_uid!}')??<String>[]){
        final split=raw.lastIndexOf('|');if(split<1)continue;
        final stamp=int.tryParse(raw.substring(split+1));
        if(stamp!=null){hidden[raw.substring(0,split)]=stamp;}
      }
      _hiddenSales=hidden;
      final entries=<_Entry>[];final next=<String,_Doc?>{};bool more=false;
      // A null value in the cursor map means an exhausted source; absence means first page.
      for(final source in _sources){
        _check(generation);
        if(_cursors.containsKey(source)&&_cursors[source]==null){next[source]=null;continue;}
        var q=_query(source).orderBy(FieldPath.documentId).limit(_size);
        final cursor=_cursors[source];if(cursor!=null)q=q.startAfterDocument(cursor);
        final snap=await q.get(const GetOptions(source:Source.server));_check(generation);
        if(snap.metadata.isFromCache||snap.metadata.hasPendingWrites)throw StateError('Inbox not confirmed');
        next[source]=snap.docs.length==_size?snap.docs.last:null;
        more=more||next[source]!=null;
        for(final doc in snap.docs){final entry=await _entry(source,doc,generation);if(entry!=null)entries.add(entry);}
      }
      _check(generation);
      final seen=<String>{};
      final unique=entries.where((e)=>seen.add('${e.kind}/${e.doc.id}')).toList()..sort((a,b)=>b.at.compareTo(a.at));
      setState((){_entries=unique;_next=next;_hasNext=more;});
    }catch(_){if(mounted&&generation==_generation&&_same)setState((){_entries=[];_error=true;});}
    finally{if(mounted&&generation==_generation)setState(()=>_busy=false);}
  }
  // Explicit scan, not a background polling job. All sources use the same
  // membership and server-only reads as the paginated inbox. The 500-record
  // cap bounds Spark reads; a partial/failed scan never becomes a global count.
  Future<void> _scanUnread() async {
    if (!_same || _busy || _error || _scanning) return;
    final generation=++_generation;
    setState(() {_scanning=true;_scanResult=null;_scanFailed=false;_scanComplete=false;_scanRecords=0;});
    final result=InboxUnreadScan();
    var scanned=0;
    var complete=true;
    try {
      for (final source in _sources) {
        _Doc? cursor;
        while (true) {
          _check(generation);
          final remaining=_scanLimit-scanned;
          if (remaining==0) {complete=false;break;}
          final size=remaining<_size?remaining:_size;
          var q=_query(source).orderBy(FieldPath.documentId).limit(size);
          if (cursor!=null) q=q.startAfterDocument(cursor);
          final snap=await q.get(const GetOptions(source:Source.server));
          _check(generation);
          if (snap.metadata.isFromCache||snap.metadata.hasPendingWrites) throw StateError('Scan not confirmed');
          for (final doc in snap.docs) {
            final entry=await _entry(source,doc,generation);
            scanned++;
            if (entry!=null) result.add('${entry.kind}/${entry.doc.id}',entry.unread);
          }
          _check(generation);
          setState(()=>_scanRecords=scanned);
          if (snap.docs.length<size) break;
          cursor=snap.docs.last;
        }
        if (!complete) break;
      }
      _check(generation);
      setState(() {_scanResult=result;_scanComplete=complete;});
    } catch (_) {
      if (mounted&&_same&&generation==_generation) setState(()=>_scanFailed=true);
    } finally {
      if (mounted&&generation==_generation) setState(()=>_scanning=false);
    }
  }
  void _cancelScan(){
    if (!_scanning) return;
    ++_generation;
    setState(() {_scanning=false;_scanResult=null;_scanRecords=0;});
  }
  void _first(){if(_busy||_scanning)return;_previous.clear();_cursors.clear();_load();}
  void _advance(){if(_busy||_scanning||!_hasNext)return;_previous.add(Map.of(_cursors));_cursors..clear()..addAll(_next);_load();}
  void _back(){if(_busy||_scanning||_previous.isEmpty)return;_cursors..clear()..addAll(_previous.removeLast());_load();}
  Future<void> _open(_Entry e)async{
    if(!_same||_scanning)return;
    final d=e.doc.data(),uid=_uid!;
    Widget page;
    if(e.kind=='sale'){
        final isBuyer=d['buyerId']==uid;
        final other=d[isBuyer?'sellerId':'buyerId'];
        if(other is! String||d['listingId'] is! String)return;
        page=ChatScreen(sellerName:'${d[isBuyer?'sellerName':'buyerName']??''}',itemTitle:e.title,itemPrice:d['itemPrice'] is num?(d['itemPrice'] as num).round():0,conversationId:e.doc.id,listingId:d['listingId'] as String,otherUserId:other);
    }else if(e.kind=='context'){
        final parties=d['participantIds'] as List;
        page=ContextChat(kind:d['kind'] as String,sourceId:d['sourceId'] as String,ownerId:parties[0] as String,peerId:parties[1] as String);
    }else{page=LendingConversationDetails(id:e.doc.id);
    }
    await Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>page));
    if(mounted&&_same)_load();
  }
  @override Widget build(BuildContext context){
    final entries=_entries.where((e)=>_filter=='all'||_filter==e.kind||_filter=='unread'&&e.unread==true).toList();
    final unread=_entries.where((e)=>e.unread==true).length;
    final unknown=_entries.any((e)=>e.unread==null);
    return Scaffold(appBar:AppBar(title:Text(_t('All conversations','সব কথোপকথন')),actions:const[AppPreferenceActions()]),body:!_same?Center(child:Text(_t('Sign in and reopen this screen','লগইন করে আবার খুলুন'))):Column(children:[
      Flexible(child:SingleChildScrollView(child:Column(children:[
      Padding(padding:const EdgeInsets.all(8),child:Text(_t('Sale, campus and lending • page ${_previous.length+1}. Unread counts cover this loaded page, not all messages.','বিক্রি, ক্যাম্পাস ও ধার • পৃষ্ঠা ${_previous.length+1}। অপঠিত সংখ্যা শুধু এই পাতার কথোপকথনের।'),textAlign:TextAlign.center)),
      if(!_busy&&!_error)Text(_t('Unread conversations: $unread${unknown?' (some unknown)':''}','অপঠিত কথোপকথন: $unread${unknown?' (কিছু অনিশ্চিত)':''}')),
      if (!_busy&&!_error) Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[
        TextButton.icon(onPressed:_scanning?_cancelScan:_scanUnread,icon:Icon(_scanning?Icons.close:Icons.mark_chat_unread_outlined),label:Text(_scanning?_t('Cancel scan ($_scanRecords)','স্ক্যান বাতিল ($_scanRecords)'):_t('Check unread across inbox','পুরো ইনবক্সের অপঠিত যাচাই'))),
        if (_scanning) const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)),
        if (_scanFailed) Text(_t('Full scan not confirmed.','সম্পূর্ণ স্ক্যান নিশ্চিত নয়।')),
        if (_scanResult!=null) Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Text(_scanComplete
          ?_t('All scanned: ${_scanResult!.unread} unread conversations; ${_scanResult!.unknown} unknown. Multi-query scan, not a live total.','সব স্ক্যান: ${_scanResult!.unread} অপঠিত কথোপকথন; ${_scanResult!.unknown} অনিশ্চিত। এটি একাধিক কুয়েরির হিসাব, লাইভ মোট সংখ্যা নয়।')
          :_t('Partial scan: ${_scanResult!.unread} unread among $_scanRecords records; ${_scanResult!.unknown} unknown. Not a global total.','আংশিক স্ক্যান: $_scanRecords রেকর্ডে ${_scanResult!.unread} অপঠিত; ${_scanResult!.unknown} অনিশ্চিত। এটি মোট হিসাব নয়।'),textAlign:TextAlign.center)),
      ]),
      Wrap(spacing:4,children:[for(final pair in [('all',_t('All','সব')),('sale',_t('Buy / Sell','কেনা / বেচা')),('context',_t('Campus','ক্যাম্পাস')),('loan',_t('Lending','ধার')),('unread',_t('Unread','অপঠিত'))])ChoiceChip(label:Text(pair.$2),selected:_filter==pair.$1,onSelected:(_)=>setState(()=>_filter=pair.$1))]),
      ]))),
      Expanded(flex:2,child:_busy?const Center(child:CircularProgressIndicator()):_error?Center(child:TextButton(onPressed:_load,child:Text(_t('Inbox not confirmed. Retry.','ইনবক্স নিশ্চিত নয়। আবার চেষ্টা করুন।')))):entries.isEmpty?Center(child:Text(_t('No matching conversation on this page','এই পাতায় কথোপকথন নেই'))):ListView.builder(itemCount:entries.length,itemBuilder:(c,i){final e=entries[i];return Card(child:ListTile(leading:Icon(e.unread==true?Icons.mark_chat_unread_outlined:Icons.chat_bubble_outline),title:Text(e.kind=='context'?communicationKind(c,e.title):e.title,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text(e.message,maxLines:2,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:_scanning?null:()=>_open(e)));})),
      SafeArea(top:false,child:Wrap(alignment:WrapAlignment.center,children:[TextButton(onPressed:_busy||_scanning||_previous.isEmpty?null:_back,child:Text(_t('Previous','আগের পাতা'))),TextButton(onPressed:_busy||_scanning||!_hasNext?null:_advance,child:Text(_t('Next','পরের পাতা'))),IconButton(onPressed:_busy||_scanning?null:_first,icon:const Icon(Icons.refresh),tooltip:_t('First page','প্রথম পাতা'))]))
    ]));
  }
}
