import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import '../../core/widgets/scoped_live_pages.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../safety/safety_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../lending/lending_screen.dart';
import '../swap/swap_screen.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';
import 'context_chat.dart';

enum CommunicationView { inbox, activity, updates }

class CommunicationEntry extends StatelessWidget {
  final CommunicationView view;
  const CommunicationEntry({super.key,required this.view});
  @override Widget build(BuildContext context) => Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:OutlinedButton.icon(
    onPressed:()=>Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>CommunicationHub(view:view))),
    icon:Icon(switch(view){CommunicationView.inbox=>Icons.forum_outlined,CommunicationView.activity=>Icons.history,CommunicationView.updates=>Icons.notifications_active_outlined}),
    label:Text(switch(view){CommunicationView.inbox=>communicationText(context,'Campus conversations','ক্যাম্পাস কথোপকথন'),CommunicationView.activity=>communicationText(context,'Campus activity history','ক্যাম্পাস কার্যক্রমের ইতিহাস'),CommunicationView.updates=>communicationText(context,'Campus updates & alerts','ক্যাম্পাস হালনাগাদ ও বার্তা')})));
}

class CommunicationHub extends StatefulWidget {
  final CommunicationView view;
  const CommunicationHub({super.key,required this.view});
  @override State<CommunicationHub> createState()=>_CommunicationHubState();
}
class _CommunicationHubState extends State<CommunicationHub> {
  String _kind='swap';
  String _search='';
  String _inboxKind='all';
  late final _needsStream=_collection('smart_wishlists').doc(_uid!).collection('campus_needs').limit(20).snapshots();
  late final _alertStream=_collection('smart_alerts').doc(_uid!).collection('events').limit(20).snapshots();
  late final String? _routeUid;
  StreamSubscription<User?>? _auth;
  bool _invalid = false;
  int _refreshGeneration = 0;
  String? get _uid => !_invalid && FirebaseAuth.instance.currentUser?.uid == _routeUid ? _routeUid : null;
  bool get _inbox=>widget.view==CommunicationView.inbox;
  bool get _updates=>widget.view==CommunicationView.updates;
  CollectionReference<Map<String,dynamic>> _collection(String name)=>FirebaseFirestore.instance.collection(name);
  List<LivePageSource> _transactionSources(String uid) {
    final (collection,left,right)=switch(_kind){'loan'=>('lending_loans','lenderId','borrowerId'),'swap'=>('swap_offers','ownerId','proposerId'),'campus'=>('campus_posts','ownerId','selectedUid'),_=>('campus_sos','ownerId','selectedUid')};
    return [LivePageSource(_collection(collection).where(left,isEqualTo:uid),'First role','প্রথম ভূমিকা'),
      LivePageSource(_collection(collection).where(right,isEqualTo:uid),'Second role','দ্বিতীয় ভূমিকা')];
  }
  static int _stamp(dynamic value)=>value is Timestamp?value.millisecondsSinceEpoch:0;
  @override void initState(){
    super.initState();
    _routeUid=FirebaseAuth.instance.currentUser?.uid;
    _auth=FirebaseAuth.instance.authStateChanges().listen((user){
      if(mounted && user?.uid!=_routeUid && !_invalid) setState(()=>_invalid=true);
    });
  }
  @override void dispose(){_auth?.cancel();super.dispose();}
  String _status(BuildContext c,dynamic v)=>switch(v){
    'open'=>communicationText(c,'Open','খোলা'),'pending'=>communicationText(c,'Pending','অপেক্ষমাণ'),
    'accepted'=>communicationText(c,'Accepted','গৃহীত'),'reserved'=>communicationText(c,'Reserved','সংরক্ষিত'),
    'selected'=>communicationText(c,'Selected','নির্বাচিত'),'handed'||'handover'=>communicationText(c,'Handover','হস্তান্তর'),
    'active'=>communicationText(c,'Active','সক্রিয়'),'returned'=>communicationText(c,'Returned','ফেরত দেওয়া হয়েছে'),
    'resolved'=>communicationText(c,'Resolved','সমাধান হয়েছে'),'completed'=>communicationText(c,'Completed','সম্পন্ন'),
    'cancelled'=>communicationText(c,'Cancelled','বাতিল'),'rejected'=>communicationText(c,'Rejected','প্রত্যাখ্যাত'),
    'returning'=>communicationText(c,'Returning','ফেরত চলছে'),_=>'$v'};
  void _open(Widget page){if(_uid!=null)Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>page));}
  Widget _details(String id)=>switch(_kind){'loan'=>LendingTransactionDetails(id:id),'swap'=>SwapTransactionDetails(id:id),'campus'=>CampusPostDetails(id:id),_=>SosTransactionDetails(id:id)};
  Widget _record(BuildContext c,QueryDocumentSnapshot<Map<String,dynamic>> doc){
    final d=doc.data(), uid=_uid;
    final rawA=d[_kind=='loan'?'lenderId':'ownerId'];
    final rawB=d[_kind=='loan'?'borrowerId':_kind=='swap'?'proposerId':'selectedUid'];
    final a=rawA is String?rawA:'';
    final b=rawB is String?rawB:'';
    final canChat=a.isNotEmpty&&b.isNotEmpty&&a!=b&&[a,b].contains(uid);
    final title=d['title'] is String?d['title'] as String:communicationKind(c,_kind);
    final timestamp=d['updatedAt'];
    final date=timestamp is Timestamp?MaterialLocalizations.of(c).formatShortDate(timestamp.toDate()):'';
    return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(communicationKind(c,_kind=='campus'?'${d['kind']}':_kind),style:Theme.of(c).textTheme.labelLarge),
      Text(title,style:Theme.of(c).textTheme.titleMedium),Text('${_status(c,d['status'])} • $date'),
      if(_kind=='swap')Text('${communicationText(c,'Revision','সংস্করণ')}: ${d['revision']}'),
      if(_kind=='loan' && d['requestedDays'] is int && (d['requestedDays'] as int)>0)Text(communicationText(c,'Extension requested','সময় বৃদ্ধির অনুরোধ')),
      Wrap(spacing:8,children:[TextButton(onPressed:()=>_open(_details(doc.id)),child:Text(communicationText(c,'Details','বিস্তারিত'))),
        if(canChat)SafetyActions(kind:_kind,target:doc.id,peer:uid==a?b:a),
        if(canChat)OutlinedButton.icon(onPressed:()=>_open(_kind=='loan'?LendingConversationDetails(id:doc.id):ContextChat(kind:_kind,sourceId:doc.id,ownerId:a,peerId:b)),icon:const Icon(Icons.chat_bubble_outline),label:Text(communicationText(c,'Chat','চ্যাট')))])
    ])));
  }
  Widget _inboxList(String uid)=>ScopedLivePages(
    key:ValueKey(('inbox',uid,_refreshGeneration)),uid:uid,scope:'campus-inbox',
    sources:[LivePageSource(ContextChat.threads.where('participantIds',arrayContains:uid),'Conversations','কথোপকথন')],
    pageSize:30,
    builder:(c,records,cached,controls){
      final docs=records.where((d)=>(_inboxKind=='all'||d.data()['kind']==_inboxKind)&&'${d.data()['lastMessage']} ${d.data()['kind']}'.toLowerCase().contains(_search)).toList()..sort((a,b)=>_stamp(b.data()['lastMessageAt']).compareTo(_stamp(a.data()['lastMessageAt'])));
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(communicationText(c,'Started campus conversations','শুরু হওয়া ক্যাম্পাস কথোপকথন'),style:Theme.of(c).textTheme.titleMedium),
        DataFreshnessNotice(cached:cached),
        if(!cached&&docs.isEmpty)const Center(child:CampusEmptyState(titleEn:'No conversations here',titleBn:'এখানে কথোপকথন নেই',icon:Icons.forum_outlined,compact:true)),
        if(!cached)for(final doc in docs) _ThreadTile(key:ValueKey(doc.id),doc:doc,uid:uid),
        Tooltip(message: communicationText(c,'Search applies to conversations shown. Open loan details to chat about a loan.','অনুসন্ধান দেখানো কথোপকথনে প্রযোজ্য। ধার বিষয়ে চ্যাট করতে ধারের বিস্তারিত খুলুন।'), triggerMode: TooltipTriggerMode.tap, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.info_outline, size: 18))),
        controls]);
    });
  Widget _transactions(String uid)=>ScopedLivePages(
    key:ValueKey(('transactions',uid,_kind,_refreshGeneration)),uid:uid,scope:_kind,
    sources:_transactionSources(uid),pageSize:30,
    builder:(c,records,cached,controls){
      final docs=records.toList()..sort((a,b)=>_stamp(b.data()['updatedAt']).compareTo(_stamp(a.data()['updatedAt'])));
      return Column(children:[DataFreshnessNotice(cached:cached),
        if(!cached&&docs.isEmpty)const Center(child:CampusEmptyState(titleEn:'No transactions here',titleBn:'এখানে লেনদেন নেই',icon:Icons.receipt_long_outlined)),
        if(!cached)for(final d in docs)_record(c,d),controls]);
    });
  Widget _alerts()=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_needsStream,builder:(c,w){
    if(w.hasError)return Text(communicationText(c,'Saved needs unavailable','সংরক্ষিত প্রয়োজন পাওয়া যায়নি'));
    if(!w.hasData)return const LinearProgressIndicator();
    final active={for(final d in w.data!.docs)d.id:d.data()['createdAt']};
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_alertStream,builder:(c,s){
      if(s.hasError)return Text(communicationText(c,'Alerts unavailable','বার্তা পাওয়া যায়নি'));
      if(!s.hasData)return const LinearProgressIndicator();
      final docs=s.data!.docs.where((d)=>active.containsKey(d.id)&&active[d.id]==d.data()['needCreatedAt']).toList();
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(communicationText(c,'Saved need alerts','সংরক্ষিত প্রয়োজনের বার্তা'),style:Theme.of(c).textTheme.titleMedium),if(docs.isEmpty)Text(communicationText(c,'No alerts yet','এখনো কোনো বার্তা নেই')),
        for(final doc in docs)ListTile(leading:const Icon(Icons.notifications_outlined),title:Text(doc.data()['kind']=='drop'?communicationText(c,'Price drop','দাম কমেছে'):communicationText(c,'Possible match','সম্ভাব্য মিল')),subtitle:Text('${doc.data()['title']??''} • ৳${doc.data()['price']??''}'))]);
    });
  });
  @override Widget build(BuildContext context){final uid=_uid;return Scaffold(appBar:AppBar(title:Text(switch(widget.view){CommunicationView.inbox=>communicationText(context,'Campus conversations','ক্যাম্পাস কথোপকথন'),CommunicationView.activity=>communicationText(context,'Campus activity','ক্যাম্পাস কার্যক্রম'),CommunicationView.updates=>communicationText(context,'Campus updates','ক্যাম্পাস হালনাগাদ')}),actions:const[AppPreferenceActions()]),body:uid==null?Center(child:Text(communicationText(context,'Sign in first','আগে লগইন করুন'))):RefreshIndicator(onRefresh:()async{if(_uid!=null)setState(()=>_refreshGeneration++);},child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
    if(_inbox)...[TextField(onChanged:(v)=>setState(()=>_search=v.trim().toLowerCase()),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:communicationText(context,'Search loaded conversations','লোড হওয়া কথোপকথন খুঁজুন'))),Wrap(spacing:8,children:[for(final k in ['all','swap','campus','sos'])ChoiceChip(label:Text(k=='all'?communicationText(context,'All','সব'):communicationKind(context,k)),selected:_inboxKind==k,onSelected:(_)=>setState(()=>_inboxKind=k))]),_inboxList(uid),const Divider()],
    if(_updates)...[_alerts(),const Divider(),_inboxList(uid),const Divider(),Text(communicationText(context,'Latest transaction status','লেনদেনের সর্বশেষ অবস্থা'))],
    Text(communicationText(context,'Your transactions','আপনার লেনদেন'),style:Theme.of(context).textTheme.titleLarge),
    Wrap(spacing:8,children:[for(final k in ['loan','swap','campus','sos'])ChoiceChip(label:Text(communicationKind(context,k)),selected:_kind==k,onSelected:(_){setState(()=>_kind=k);})]),
    Tooltip(message: communicationText(context,'Transactions are sorted within the results shown. Buy and sell orders are in their own history.','দেখানো লেনদেনগুলো সাজানো হয়। কেনাবেচার অর্ডার নিজস্ব ইতিহাসে রয়েছে।'), triggerMode: TooltipTriggerMode.tap, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.info_outline, size: 18))),
    _transactions(uid),
    ])));}

}

class _ThreadTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String,dynamic>> doc;
  final String uid;
  const _ThreadTile({super.key,required this.doc,required this.uid});
  @override Widget build(BuildContext context){final d=doc.data();final parties=d['participantIds'];if(parties is! List||parties.length!=2||parties[0] is! String||parties[1] is! String)return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:doc.reference.collection('read_state').doc(uid).snapshots(),builder:(c,s){final read=s.data?.data()?['readAt'];final at=d['lastMessageAt'];final unread=s.hasData&&d['lastSenderId']!=uid&&at is Timestamp&&(read is! Timestamp||read.compareTo(at)<0);return Card(child:ListTile(leading:Icon(unread?Icons.mark_chat_unread_outlined:Icons.chat_bubble_outline),title:Text(communicationKind(c,'${d['kind']}')),subtitle:Text('${d['lastMessage']}',maxLines:2,overflow:TextOverflow.ellipsis),trailing:unread?const Icon(Icons.circle,size:10):const Icon(Icons.chevron_right),onTap:(){if(FirebaseAuth.instance.currentUser?.uid==uid)Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>ContextChat(kind:'${d['kind']}',sourceId:'${d['sourceId']}',ownerId:parties[0] as String,peerId:parties[1] as String)));}));});
  }
}
