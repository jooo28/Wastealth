import '../../core/widgets/campus_empty_state.dart';
import '../../core/release/pending_operation.dart';
import '../campus_tools/local_text_draft.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/cursor_page_feed.dart';
import '../../core/widgets/cursor_choice_page.dart';
import '../safety/safety_screen.dart';
import '../communication/context_chat.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../verification/student_verification.dart';
import '../profile/public_profile_screen.dart';
import '../marketplace/item_details_screen.dart';
import '../campus/campus_screen.dart';
import '../lending/lending_screen.dart';
import '../swap/swap_screen.dart';
import 'discovery_store.dart';
import 'smart_match.dart';

String _t(BuildContext c,String en,String bn)=>Localizations.localeOf(c).languageCode=='bn'?bn:en;
Future<T?> _open<T>(BuildContext c,Widget page)=>Navigator.of(c).push<T>(MaterialPageRoute(builder:(_)=>page));
String _ascii(String s)=>s.replaceAllMapped(RegExp('[০-৯]'),(m)=>'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString());
void _notice(BuildContext c,bool ok)=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(ok?_t(c,'Updated.','হালনাগাদ হয়েছে।'):_t(c,'Unable to complete. Check verification, limits and connection.','কাজটি সম্পন্ন হয়নি। যাচাই, সীমা ও সংযোগ পরীক্ষা করুন।'))));
Widget _error(BuildContext c)=>Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(_t(c,'Unable to load. Approved student status and a connection may be required.','লোড হয়নি। শিক্ষার্থী যাচাই ও ইন্টারনেট সংযোগ প্রয়োজন হতে পারে।'))));
String _mode(BuildContext c,String s)=>switch(s){'buy'=>_t(c,'Buy','কিনতে চাই'),'borrow'=>_t(c,'Borrow','ধার নিতে চাই'),'free'=>_t(c,'Free','বিনামূল্যে'),'swap'=>_t(c,'Swap','বিনিময়'),'lost'=>_t(c,'Lost posts','হারানো পোস্ট'),'found'=>_t(c,'Found posts','পাওয়া পোস্ট'),_=>_t(c,'Any type','যেকোনো ধরন')};
String _source(BuildContext c,DiscoveryItem item)=>switch(item.source){'listings'=>_t(c,'Buy / Sell','কেনা / বেচা'),'lending_items'=>_t(c,'Lend / Borrow','ধার দেওয়া / নেওয়া'),'swap_items'=>_t(c,'Swap','বিনিময়'),_=>item.matchMode!='market'?_mode(c,item.matchMode):item.data['kind']=='kit'?_t(c,'Starter kit','স্টার্টার কিট'):_t(c,'Giveaway','উপহার')};
String _price(BuildContext c,double n)=>n==0?_t(c,'Free','বিনামূল্যে'):'৳${n.toStringAsFixed(n==n.roundToDouble()?0:2)}';
void _viewItem(BuildContext c,DiscoveryItem i){
  final d=i.data;
  if(i.source=='lending_items'){_open<void>(c,LendingItemDetails(id:i.id));return;}
  if(i.source=='campus_posts'){_open<void>(c,CampusPostDetails(id:i.id));return;}
  if(i.source=='swap_items'){_open<void>(c,SwapItemDetails(id:i.id));return;}
  _open<void>(c,ItemDetailsScreen(listingId:i.id,title:i.title,category:'${d['category']??''}',quantity:'${d['availableQuantity']??d['quantity']} ${d['unit']??''}',price:i.price.round(),location:'${d['location']??''}',seller:'${d['sellerName']??''}',condition:'${d['condition']??''}',negotiable:d['negotiable']==true));
}

class SmartDiscoverySection extends StatelessWidget {
  const SmartDiscoverySection({super.key});
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
    ActionChip(avatar:const Icon(Icons.auto_awesome,size:18),label:Text(_t(context,'Smart Match','স্মার্ট ম্যাচ')),onPressed:()=>_open<void>(context,const SmartDiscoveryScreen(initialMatches:true))),
    const SizedBox(width:8),
    ActionChip(avatar:const Icon(Icons.favorite_outline,size:18),label:Text(_t(context,'Wishlist','পছন্দের তালিকা')),onPressed:()=>_open<void>(context,const SmartDiscoveryScreen())),
    const SizedBox(width:8),
    ActionChip(avatar:const Icon(Icons.bolt,size:18),label:Text(_t(context,'Campus SOS','জরুরি প্রয়োজন')),onPressed:()=>_open<void>(context,const CampusSosScreen())),
  ])));
}
class SmartDiscoveryScreen extends StatefulWidget {
  final bool initialMatches;
  final bool lockMode;
  final bool priceOnly;
  final bool smartTitle;
  const SmartDiscoveryScreen({super.key,this.initialMatches=false,this.lockMode=false,this.priceOnly=false,this.smartTitle=false});
  @override State<SmartDiscoveryScreen> createState()=>_SmartDiscoveryScreenState();
}
class _SmartDiscoveryScreenState extends State<SmartDiscoveryScreen> {
  late bool matches=widget.initialMatches;
  List<DiscoveryItem> items=[];
  Map<String,DiscoveryItem> watched={};
  bool busy=false,scanned=false,failed=false;
  String? _streamUid;
  late final String? _account;
  StreamSubscription<User?>? _auth;
  bool _accountChanged=false;
  Stream<QuerySnapshot<Map<String,dynamic>>>? _needsStream,_alertsStream;
  void _bindStreams(String uid){
    if(_streamUid!=uid||_needsStream==null||_alertsStream==null){
      _streamUid=uid;
      _needsStream=DiscoveryStore.needs(uid).limit(20).snapshots();
      _alertsStream=DiscoveryStore.alerts(uid).limit(20).snapshots();
    }
  }
  @override void initState(){super.initState();_account=FirebaseAuth.instance.currentUser?.uid;_auth=FirebaseAuth.instance.authStateChanges().listen((u){if(mounted&&u?.uid!=_account){setState((){_accountChanged=true;items=[];watched={};});}});if(widget.initialMatches)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_refresh();});}
  @override void dispose(){_auth?.cancel();super.dispose();}
  Future<void> _refresh()async {
    if(busy||_accountChanged)return;
    final user=FirebaseAuth.instance.currentUser;if(user==null)return;
    setState((){busy=true;failed=false;scanned=false;items=[];watched={};});
    try{
      final needs=await DiscoveryStore.needs(user.uid).limit(20).get(const GetOptions(source:Source.server));
      final loaded=await DiscoveryStore.scan(user.uid,includeSwap:needs.docs.any((d)=>d.data()['mode']=='swap'));
      final watch=<String,DiscoveryItem>{};
      for(final d in needs.docs){final id=d.data()['watchId'];if(id is String&&id.isNotEmpty&&!watch.containsKey(id)){final item=await DiscoveryStore.watched(user.uid,id);if(item!=null)watch[id]=item;}}
      if(mounted&&!_accountChanged&&FirebaseAuth.instance.currentUser?.uid==user.uid)setState((){items=loaded;watched=watch;scanned=true;});
    }catch(_){if(mounted)setState(()=>failed=true);}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _add([DiscoveryItem? watch])async {final saved=await _open<bool>(context,_NeedForm(watch:watch));if(saved==true&&mounted){await _refresh();}}
  Future<void> _change(Future<void> Function() action)async {try{await action();if(mounted)_notice(context,true);}catch(_){if(mounted)_notice(context,false);}}
  @override Widget build(BuildContext context){
    final user=_accountChanged||FirebaseAuth.instance.currentUser?.uid!=_account?null:FirebaseAuth.instance.currentUser;
    if(user!=null){_bindStreams(user.uid);}
    return Scaffold(appBar:AppBar(title:Text(widget.priceOnly?_t(context,'Price drops & alerts','দাম কমার খবর'):widget.lockMode?(matches||widget.smartTitle?_t(context,'Smart Match','স্মার্ট ম্যাচ'):_t(context,'Wishlist','পছন্দের তালিকা')):_t(context,'Smart discovery','স্মার্ট অনুসন্ধান')),actions:const[AppPreferenceActions()]),body:user==null?_error(context):AdaptiveFeed(header:[
      if(!widget.lockMode) Padding(padding:const EdgeInsets.all(12),child:SegmentedButton<bool>(segments:[ButtonSegment(value:false,label:Text(_t(context,'Wishlist','পছন্দের তালিকা'))),ButtonSegment(value:true,label:Text(_t(context,'Matches & alerts','মিল ও বার্তা')))],selected:{matches},onSelectionChanged:(v){setState(()=>matches=v.first);if(matches&&!scanned)_refresh();})),
      Wrap(spacing:8,children:[if(!widget.priceOnly) FilledButton.icon(onPressed:()=>_add(),icon:const Icon(Icons.add),label:Text(_t(context,'Save a need','প্রয়োজন সংরক্ষণ'))),OutlinedButton.icon(onPressed:busy?null:_refresh,icon:const Icon(Icons.refresh),label:Text(widget.priceOnly?_t(context,'Check prices','দাম যাচাই করুন'):_t(context,'Find matches','মিল খুঁজুন')))]),
      if(busy)const LinearProgressIndicator(),if(failed)Padding(padding:const EdgeInsets.all(8),child:Text(_t(context,'Could not find matches. Try again after verification.','অনুসন্ধান ব্যর্থ। যাচাই করে আবার চেষ্টা করুন।'))),
      ],content:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(key:ValueKey(_needsStream),stream:_needsStream,builder:(c,s){
        if(s.hasError)return FeedLoadError(onRetry:()=>setState(()=>_needsStream=null));if(!s.hasData)return const Center(child:CircularProgressIndicator());
        final docs=s.data!.docs;
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text(_t(c,'Save up to 20 items. Matches may not include every listing. Prices are per unit or whole kit.','২০টি পর্যন্ত প্রয়োজন সংরক্ষণ করুন। সব লিস্টিংয়ে মিল খোঁজা নাও হতে পারে। দাম প্রতি ইউনিট বা পুরো কিটের।')),
          if(docs.isEmpty&&(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites))const DataFreshnessNotice(cached:true),
          if(docs.isEmpty&&!s.data!.metadata.isFromCache&&!s.data!.metadata.hasPendingWrites)const CampusEmptyState(titleEn:'Save what you need to get started',titleBn:'শুরু করতে প্রয়োজনীয় পণ্য সংরক্ষণ করুন',icon:Icons.favorite_border_rounded),
          for(final d in docs.where((d)=>!widget.priceOnly||(d.data()['watchId'] is String&&(d.data()['watchId'] as String).isNotEmpty))) ...[
            Card(child:Column(children:[ListTile(title:Text('${d.data()['query']}'),subtitle:Text('${_mode(c,'${d.data()['mode']}')}${['swap','lost','found'].contains(d.data()['mode'])?'':' • ${_t(c,'Budget','বাজেট')}: ৳${d.data()['budget']}'}'),trailing:IconButton(tooltip:_t(c,'Delete','মুছুন'),icon:const Icon(Icons.delete_outline),onPressed:()=>_change(()=>DiscoveryStore.changeNeed(_account!,d.id,d.data(),delete:true)))),
              SwitchListTile(title:Text(_t(c,'Optional push alerts','ঐচ্ছিক পুশ বার্তা')),subtitle:Text(_t(c,'Generic alerts when server is configured','সার্ভার প্রস্তুত থাকলে সাধারণ বার্তা')),value:d.data()['pushEnabled']==true,onChanged:(v)=>_change(()=>DiscoveryStore.changeNeed(_account!,d.id,d.data(),push:v))),
            ])),
            if(matches) ..._results(c,d.data()),
          ],
          if(matches) ...[const Divider(),Text(_t(c,'Alerts','বার্তা'),style:Theme.of(c).textTheme.titleMedium),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(key:ValueKey(_alertsStream),stream:_alertsStream,builder:(c,a){if(a.hasError)return _error(c);if(!a.hasData)return const LinearProgressIndicator();final active={for(final d in docs)d.id:d.data()['createdAt']};final events=a.data!.docs.where((e)=>active[e.id]==e.data()['needCreatedAt']&&(!widget.priceOnly||e.data()['kind']=='drop'));return Column(children:[if(events.isEmpty&&!a.data!.metadata.isFromCache&&!a.data!.metadata.hasPendingWrites)const CampusEmptyState(titleEn:'No alerts yet',titleBn:'এখনো কোনো বার্তা নেই',icon:Icons.notifications_outlined,compact:true),for(final e in events)ListTile(leading:const Icon(Icons.notifications_outlined),title:Text(e.data()['kind']=='drop'?_t(c,'Saved item below its saved price','সংরক্ষিত পণ্যের দাম কমেছে'):_t(c,'A possible match was found','সম্ভাব্য মিল পাওয়া গেছে')),subtitle:Text('${e.data()['title']??''} • ${['swap','lost','found'].contains(e.data()['matchMode'])?_mode(c,'${e.data()['matchMode']}'):'৳${e.data()['price']??''}'}'))]);})],
        ]);
      })));
  }
  List<Widget> _results(BuildContext c,Map<String,dynamic> need){
    if(!scanned)return [Text(_t(c,'Tap Find matches to explore.','মিল খুঁজুন বাটন চাপুন।'))];
    final watch=watched[need['watchId']];final base=need['baseline'];
    final matching=items.where((i)=>!widget.priceOnly&&i.matches(need)).toList()..sort((a,b)=>SmartMatch.score('${need['query']}',b.title,b.description).compareTo(SmartMatch.score('${need['query']}',a.title,a.description)));
    return [if(watch!=null&&base is num&&watch.price<base)Card(child:ListTile(leading:const Icon(Icons.trending_down),title:Text(_t(c,'Price below saved baseline','সংরক্ষিত দামের চেয়ে কম')),subtitle:Text('${watch.title} • ৳$base → ${_price(c,watch.price)}'),onTap:()=>_viewItem(c,watch))),
      if(!widget.priceOnly&&matching.isEmpty&&!busy&&!failed)const CampusEmptyState(titleEn:'No matches yet',titleBn:'অনুসন্ধানে বর্তমানে মিল নেই',icon:Icons.search,compact:true),
      for(final i in matching.take(12))Card(child:ListTile(onTap:()=>_viewItem(c,i),title:Text(i.title),subtitle:Text('${_source(c,i)} • ${i.matchMode=='market'?_price(c,i.price):_t(c,'No sale price','বিক্রয়মূল্য নেই')} • ${SmartMatch.score('${need['query']}',i.title,i.description)}% ${_t(c,'keyword relevance','শব্দের মিল')}'),trailing:i.source=='listings'&&i.price>0?IconButton(icon:const Icon(Icons.notifications_active_outlined),tooltip:_t(c,'Watch this price','এই দামের খবর রাখুন'),onPressed:()=>_add(i)):const Icon(Icons.chevron_right))),
    ];
  }
}
class _NeedForm extends StatefulWidget {
  final DiscoveryItem? watch;
  const _NeedForm({this.watch});
  @override State<_NeedForm> createState()=>_NeedFormState();
}
class _NeedFormState extends State<_NeedForm> {
  late final query=TextEditingController(text:widget.watch?.title??'');
  late final String? _owner;
  // Rendering the form does not require an initialized Firebase app.
  // A missing backend never grants permission to save.
  String? get _currentAccount {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } on FirebaseException catch (error) {
      if (error.code != 'no-app') {
        rethrow;
      }
      return null;
    }
  }
  @override void initState(){super.initState();_owner=_currentAccount;}
  late final budget=TextEditingController(text:widget.watch?.price.ceil().toString()??'1000');
  late String mode=widget.watch==null?'any':'buy';bool push=false,busy=false;
  @override void dispose(){query.dispose();budget.dispose();super.dispose();}
  Future<void> _save()async {if(busy)return;if(_owner==null||_currentAccount!=_owner){_notice(context,false);return;}final b=['swap','lost','found'].contains(mode)?0:int.tryParse(_ascii(budget.text.trim()));if(query.text.trim().length<2||b==null||b<0||b>1000000){_notice(context,false);return;}setState(()=>busy=true);try{await DiscoveryStore.saveNeed(query:query.text.trim(),budget:b,mode:mode,push:push,watch:widget.watch);if(mounted)Navigator.pop(context,true);} on PreviousOperationCommitted {if(mounted&&_currentAccount==_owner)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'An earlier save was confirmed. Review your wishlist before saving again.','আগের সংরক্ষণ নিশ্চিত হয়েছে। আবার সংরক্ষণের আগে পছন্দের তালিকা দেখুন।'))));}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Save a need','প্রয়োজন সংরক্ষণ')),actions:const[AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(widget.watch!=null)Text('${_t(context,'Watch price','দাম পর্যবেক্ষণ')}: ${_price(context,widget.watch!.price)}'),
    WorkspaceForm(busy:busy,canAdvance:(step)=>step==0?query.text.trim().length>=2:(int.tryParse(_ascii(budget.text.trim()))??-1)>=0&&(int.tryParse(_ascii(budget.text.trim()))??1000001)<=1000000,sections:[(('What you need','আপনার প্রয়োজন'),Icons.search,[TextField(controller:query,maxLength:120,decoration:InputDecoration(labelText:_t(context,'Item or keywords','পণ্য বা মূল শব্দ')))]), (('Preferences','পছন্দ ও বাজেট'),Icons.tune,[
    TextField(controller:budget,enabled:!['swap','lost','found'].contains(mode),keyboardType:TextInputType.number,decoration:InputDecoration(labelText:_t(context,'Maximum budget (BDT)','সর্বোচ্চ বাজেট (টাকা)'))),
    if(widget.watch==null)DropdownButton<String>(value:mode,isExpanded:true,items:[for(final m in ['any','buy','borrow','free','swap','lost','found'])DropdownMenuItem(value:m,child:Text(_mode(context,m)))],onChanged:(v){if(v!=null)setState((){mode=v;if(['swap','lost','found'].contains(mode))budget.text='0';});}),
    SwitchListTile(value:push,onChanged:(v)=>setState(()=>push=v),title:Text(_t(context,'Allow generic push alerts','সাধারণ পুশ বার্তার অনুমতি'))),
    ]), (('Review and save','যাচাই ও সংরক্ষণ'),Icons.fact_check_outlined,[WorkspaceReview(fields:[(('Item or keywords','পণ্য বা মূল শব্দ'),query),(('Maximum budget','সর্বোচ্চ বাজেট'),budget)]),WorkspaceFact(label:_t(context,'Mode','ধরন'),value:_mode(context,mode)),WorkspaceFact(label:_t(context,'Push alerts','পুশ বার্তা'),value:push?_t(context,'Enabled','চালু'):_t(context,'Disabled','বন্ধ')),FilledButton(onPressed:busy||_owner==null?null:_save,child:Text(_t(context,'Save','সংরক্ষণ')))])]),
  ]));
}

class CampusSosScreen extends StatefulWidget {
  final bool initialMine;
  const CampusSosScreen({super.key,this.initialMine=false});
  @override State<CampusSosScreen> createState()=>_CampusSosScreenState();
}
class _CampusSosScreenState extends State<CampusSosScreen> {
  late bool mine=widget.initialMine;
  Timer? timer;
  Query<Map<String,dynamic>> _query(String uid){final q=DiscoveryStore.sos;return mine?q.where('ownerId',isEqualTo:uid):q.where('expiresAt',isGreaterThan:Timestamp.now()).orderBy('expiresAt');}
  @override void initState(){super.initState();timer=Timer.periodic(const Duration(minutes:1),(_){if(mounted&&!mine)setState((){});});}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context){
    final uid=FirebaseAuth.instance.currentUser?.uid??'';
    return Scaffold(appBar:AppBar(title:Text(_t(context,'Campus SOS','জরুরি প্রয়োজন')),actions:const[AppPreferenceActions()]),body:AdaptiveFeed(header:[
      Padding(padding:const EdgeInsets.all(12),child:Text(_t(context,'For everyday campus needs only. Not a medical or security emergency service.','শুধু দৈনন্দিন ক্যাম্পাস প্রয়োজনের জন্য। চিকিৎসা বা নিরাপত্তা জরুরি সেবা নয়।'))),
      Wrap(spacing:8,children:[FilledButton.icon(onPressed:()=>_open<void>(context,const _SosForm()),icon:const Icon(Icons.add),label:Text(_t(context,'Ask for help','সাহায্য চাই'))),FilterChip(selected:mine,label:Text(_t(context,'My requests','আমার অনুরোধ')),onSelected:(v)=>setState(()=>mine=v))]),
    ],content:CursorPageFeed(key:ValueKey('sos-$uid-$mine'),uid:uid,query:_query(uid),
      include:(d)=>mine||(['open','selected'].contains(d.data()['status'])&&SosExpiry.isActive(d.data()['expiresAt'],DateTime.now())),
      buildRow:(c,d,confirmed)=>Card(child:ListTile(leading:const Icon(Icons.bolt),title:Text('${d.data()['title']}'),subtitle:Text('${d.data()['location']} • ${_sosStatus(c,d.data())}'),onTap:confirmed?()=>_open<void>(c,_SosDetails(id:d.id)):null)),
      emptyEn:'No current requests.',emptyBn:'বর্তমানে কোনো অনুরোধ নেই।',emptyIcon:Icons.volunteer_activism_outlined)));
  }
}
/// An invalid or expired timestamp is never actionable.
class SosExpiry {
  static bool isActive(Object? expiry, DateTime now) => expiry is Timestamp && expiry.toDate().isAfter(now);
}
String _sosStatus(BuildContext c,Map<String,dynamic> d){final status=d['status'];if(['open','selected'].contains(status)&&!SosExpiry.isActive(d['expiresAt'],DateTime.now()))return _t(c,'Expired','সময় শেষ');return switch(status){'open'=>_t(c,'Open','চলমান'),'selected'=>_t(c,'Helper selected','সহায়তাকারী নির্বাচিত'),'resolved'=>_t(c,'Resolved','সমাধান হয়েছে'),'cancelled'=>_t(c,'Cancelled','বাতিল'),_=>''};}
class _SosForm extends StatefulWidget {const _SosForm();@override State<_SosForm> createState()=>_SosFormState();}
class _SosFormState extends State<_SosForm>{
  final _draft=GlobalKey<LocalTextDraftCardState>();
  final title=TextEditingController(),description=TextEditingController(),location=TextEditingController();int minutes=30;bool busy=false;
  @override void dispose(){title.dispose();description.dispose();location.dispose();super.dispose();}
  Future<void> _save() async {
    if (busy) return;
    final account = FirebaseAuth.instance.currentUser?.uid;
    final headline = title.text.trim(), details = description.text.trim(), place = location.text.trim(), duration = minutes;
    if (account == null || [headline,details,place].any((v)=>v.isEmpty)) { _notice(context,false); return; }
    setState(()=>busy=true);
    try {
      if (!await StudentGate.authorize(context) || !mounted || FirebaseAuth.instance.currentUser?.uid != account) return;
      await DiscoveryStore.postSos(title:headline,description:details,location:place,minutes:duration);
      if (mounted && FirebaseAuth.instance.currentUser?.uid == account) {
        await _draft.currentState?.clearAfterPublish();
        if (mounted) Navigator.pop(context);
      }
    } on PreviousOperationCommitted {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == account) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'A previous request was confirmed. Review your SOS activity before posting again.','আগের অনুরোধ নিশ্চিত হয়েছে। আবার পোস্টের আগে SOS কার্যক্রম দেখুন।'))));
    } catch (_) { if(mounted)_notice(context,false); }
    finally { if(mounted)setState(()=>busy=false); }
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Urgent request','জরুরি অনুরোধ')),actions:const[AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text(_t(context,'One active request; maximum three in a 24-hour quota window. Use a public campus meeting point. No personal contact or live location.','একবারে একটি সক্রিয় অনুরোধ; ২৪ ঘণ্টার সীমায় সর্বোচ্চ তিনটি। জনসমাগমপূর্ণ ক্যাম্পাস স্থান ব্যবহার করুন। ব্যক্তিগত যোগাযোগ বা লাইভ লোকেশন নয়।')),
    LocalTextDraftCard(key:_draft,kind:'sos',title:title,description:description,busy:busy),
    WorkspaceForm(busy:busy,canAdvance:(step)=>step==0?title.text.trim().isNotEmpty&&description.text.trim().isNotEmpty:location.text.trim().isNotEmpty,sections:[(('Describe the need','প্রয়োজনের বিবরণ'),Icons.description_outlined,[TextField(controller:title,maxLength:100,decoration:InputDecoration(labelText:_t(context,'What do you need?','কী প্রয়োজন?'))),TextField(controller:description,maxLength:500,maxLines:3,decoration:InputDecoration(labelText:_t(context,'Describe your need','প্রয়োজনের বিবরণ')))]), (('Meeting and time','সাক্ষাৎ ও সময়'),Icons.place_outlined,[TextField(controller:location,maxLength:120,decoration:InputDecoration(labelText:_t(context,'Public meeting point','জনসমাগমপূর্ণ স্থান'))),
    DropdownButton<int>(value:minutes,items:[for(final m in [15,30,60,120])DropdownMenuItem(value:m,child:Text('$m ${_t(context,'minutes','মিনিট')}'))],onChanged:(v){if(v!=null)setState(()=>minutes=v);})]), (('Review and publish','যাচাই ও প্রকাশ'),Icons.fact_check_outlined,[WorkspaceReview(fields:[(('Need','প্রয়োজন'),title),(('Description','বিবরণ'),description),(('Meeting point','সাক্ষাতের স্থান'),location)]),WorkspaceFact(label:_t(context,'Duration','সময়'),value:'$minutes ${_t(context,'minutes','মিনিট')}'),FilledButton(onPressed:busy?null:_save,child:Text(_t(context,'Publish request','অনুরোধ প্রকাশ')))])]),
  ]));
}
class _SosDetails extends StatefulWidget {final String id;const _SosDetails({required this.id});@override State<_SosDetails> createState()=>_SosDetailsState();}
class _SosDetailsState extends State<_SosDetails>{
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _detailStream=DiscoveryStore.sos.doc(widget.id).snapshots(includeMetadataChanges:true);
  void _retryDetails()=>setState(()=>_detailStream=DiscoveryStore.sos.doc(widget.id).snapshots(includeMetadataChanges:true));
  bool busy=false;
  Future<void> _act(Future<void> Function() action)async{if(busy)return;setState(()=>busy=true);try{await action();if(mounted)_notice(context,true);}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> _note(bool report)async{final text=await _open<String>(context,_NoteForm(report:report));if(text==null||!mounted)return;await _act(()=>report?DiscoveryStore.report(widget.id,text):DiscoveryStore.help(widget.id,text));}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Request details','অনুরোধের বিবরণ')),actions:const[AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_detailStream,builder:(c,s){if(s.hasError)return FeedLoadError(onRetry:_retryDetails);if(!s.hasData||s.connectionState!=ConnectionState.active)return const FeedSkeleton();final d=s.data!.data();final uid=FirebaseAuth.instance.currentUser?.uid;if(d==null||uid==null)return _error(c);if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return CachedTransactionView(title:_t(c,'Request details','অনুরোধের বিবরণ'),pending:s.data!.metadata.hasPendingWrites,onRetry:_retryDetails);
    final owner=d['ownerId']==uid;final active=SosExpiry.isActive(d['expiresAt'],DateTime.now());return ListView(padding:const EdgeInsets.all(16),children:[
    WorkspaceSection(title:'${d['title']}',icon:Icons.bolt_outlined,children:[WorkspaceFact(label:_t(c,'Need','প্রয়োজন'),value:'${d['description']}'),WorkspaceFact(label:_t(c,'Meeting point','সাক্ষাতের স্থান'),value:'${d['location']}')]),
    WorkspaceProgress(status:!active&&['open','selected'].contains(d['status'])?'expired':'${d['status']}',statusLabel:_sosStatus(c,d),steps:const [('open',('Help requested','সাহায্য চাওয়া হয়েছে')),('selected',('Helper selected','সহায়তাকারী নির্বাচিত')),('resolved',('Help received','সাহায্য পাওয়া গেছে'))],next:active&&d['status']=='open'?(owner?_t(c,'Next: choose a helper.','পরবর্তী কাজ: সহায়তাকারী নির্বাচন করুন।'):_t(c,'Next: offer help if you can.','পরবর্তী কাজ: সম্ভব হলে সহায়তার প্রস্তাব দিন।')):active&&d['status']=='selected'&&(owner||d['selectedUid']==uid)?_t(c,'Next: meet at the agreed campus point.','পরবর্তী কাজ: নির্ধারিত ক্যাম্পাস স্থানে দেখা করুন।'):null),
    OutlinedButton(onPressed:()=>_open<void>(c,PublicProfileScreen(userId:d['ownerId'] as String)),child:Text(_t(c,'View student','শিক্ষার্থীর প্রোফাইল'))),
    if(!owner&&active&&d['status']=='open')FilledButton.icon(onPressed:busy?null:()=>_note(false),icon:const Icon(Icons.volunteer_activism),label:Text(_t(c,'I can help','আমি সাহায্য করতে পারি'))),
    if(owner&&d['status']=='open'&&active)OutlinedButton.icon(onPressed:busy?null:()async{
      final selected=await _open<CursorChoice>(context,CursorChoicePage(uid:uid,
        query:DiscoveryStore.sos.doc(widget.id).collection('offers'),include:(_)=>true,
        label:(offer)=>'${offer.data()['note']}',titleEn:'Private help offers',titleBn:'ব্যক্তিগত সহায়তার প্রস্তাব',
        details:(c,offer){_open<void>(c,PublicProfileScreen(userId:offer.id));}));
      if(!mounted||selected==null||FirebaseAuth.instance.currentUser?.uid!=uid)return;
      await _act(()=>DiscoveryStore.select(widget.id,selected.id,d,uid));
    },icon:const Icon(Icons.people_outline),label:Text(_t(c,'Review helpers','সহায়তাকারীদের পর্যালোচনা'))),
    if((owner||d['selectedUid']==uid)&&d['selectedUid'] is String&&(d['selectedUid'] as String).isNotEmpty)ContextChatButton(kind:'sos',sourceId:widget.id,ownerId:d['ownerId'] as String,peerId:d['selectedUid'] as String),
    if(d['status']=='selected'&&(owner||d['selectedUid']==uid))Text(_t(c,'Helper chosen. Meet only at the agreed public campus point.','সহায়তাকারী নির্বাচিত। নির্ধারিত জনসমাগমপূর্ণ ক্যাম্পাস স্থানে দেখা করুন।')),
    if(owner&&d['status']=='selected') ...[OutlinedButton(onPressed:()=>_open<void>(c,PublicProfileScreen(userId:d['selectedUid'] as String)),child:Text(_t(c,'View helper','সহায়তাকারীর প্রোফাইল'))),FilledButton(onPressed:busy?null:()=>_act(()=>DiscoveryStore.finish(widget.id,'resolved',d,uid)),child:Text(_t(c,'Help received','সাহায্য পেয়েছি')))],
    if(owner&&['open','selected'].contains(d['status']))OutlinedButton(onPressed:busy?null:()=>_act(()=>DiscoveryStore.finish(widget.id,'cancelled',d,uid)),child:Text(_t(c,'Cancel request','অনুরোধ বাতিল'))),
    if(!owner || d['selectedUid'] is String && (d['selectedUid'] as String).isNotEmpty) SafetyActions(kind:'sos',target:widget.id),
  ]);}));
}
class _NoteForm extends StatefulWidget {final bool report;const _NoteForm({required this.report});@override State<_NoteForm> createState()=>_NoteFormState();}
class _NoteFormState extends State<_NoteForm>{final text=TextEditingController();@override void dispose(){text.dispose();super.dispose();}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.report?_t(context,'Report','অভিযোগ'):_t(context,'Offer help','সহায়তার প্রস্তাব')),actions:const[AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(16),children:[TextField(controller:text,maxLength:300,maxLines:3,decoration:InputDecoration(labelText:_t(context,'Private message','ব্যক্তিগত বার্তা'))),FilledButton(onPressed:(){if(text.text.trim().isNotEmpty)Navigator.pop(context,text.text.trim());},child:Text(_t(context,'Submit','জমা দিন')))]));}

/// A direct price-watch entry on existing product details; fetch current price from server.
class PriceWatchButton extends StatefulWidget {
  final String listingId;
  const PriceWatchButton({super.key,required this.listingId});
  @override State<PriceWatchButton> createState()=>_PriceWatchButtonState();
}
class _PriceWatchButtonState extends State<PriceWatchButton>{
  bool busy=false;
  Future<void> _watch()async{
    final user=FirebaseAuth.instance.currentUser;
    if(user==null){_notice(context,false);return;}
    setState(()=>busy=true);
    try{
      final item=await DiscoveryStore.watched(user.uid,widget.listingId);
      if(!mounted)return;
      if(item==null||item.price<=0||FirebaseAuth.instance.currentUser?.uid!=user.uid){_notice(context,false);return;}
      final saved=await _open<bool>(context,_NeedForm(watch:item));
      if(saved==true&&mounted)_notice(context,true);
    }catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>OutlinedButton.icon(onPressed:busy?null:_watch,icon:const Icon(Icons.notifications_active_outlined),label:Text(_t(context,'Watch this price','এই দামের খবর রাখুন')));
}

class SosTransactionDetails extends StatelessWidget {
  final String id;
  const SosTransactionDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_SosDetails(id:id);
}

class SmartNeedCreatePage extends StatelessWidget {
  const SmartNeedCreatePage({super.key});
  @override Widget build(BuildContext context)=>const _NeedForm();
}
class SosCreatePage extends StatelessWidget {
  const SosCreatePage({super.key});
  @override Widget build(BuildContext context)=>const _SosForm();
}
