import '../../core/widgets/campus_empty_state.dart';
import '../campus_tools/local_text_draft.dart';
import '../spaces/workspace_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../lending/lending_store.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/cursor_choice_page.dart';
import '../../core/widgets/item_photo.dart';
import '../safety/safety_screen.dart';
import '../communication/context_chat.dart';
import '../inventory/shared_inventory.dart';
import '../../core/release/pending_operation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../profile/public_profile_screen.dart';
import '../verification/student_verification.dart';
import 'campus_store.dart';
import 'kit_components.dart';
import '../swap/swap_screen.dart';

String _t(BuildContext c,String en,String bn) => Localizations.localeOf(c).languageCode=='bn'?bn:en;
String _kind(BuildContext c,String k) => switch(k) {
  'giveaway'=>_t(c,'Giveaways','বিনামূল্যে উপহার'),
  'kit'=>_t(c,'Starter Kits','নতুন শিক্ষার্থীর কিট'),
  'lost'=>_t(c,'Lost item','হারানো পণ্য'),
  'found'=>_t(c,'Found item','পাওয়া পণ্য'),
  _=>_t(c,'Lost & Found','হারানো ও পাওয়া'),
};
String _status(BuildContext c,String s) => switch(s) {
  'open'=>_t(c,'Open','আবেদন চলছে'), 'reserved'=>_t(c,'Reserved','সংরক্ষিত'),
  'handed'=>_t(c,'Awaiting receipt','গ্রহণ নিশ্চিতকরণ বাকি'), 'completed'=>_t(c,'Completed','সম্পন্ন'),
  'cancelled'=>_t(c,'Cancelled','বাতিল'), _=>s,
};
String _digits(String v) => v.replaceAllMapped(RegExp('[০-৯]'), (m)=>'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString());
void _go(BuildContext c,Widget w) { Navigator.of(c).push(MaterialPageRoute<void>(builder:(_)=>w)); }
Widget _error(BuildContext c)=>Padding(padding:const EdgeInsets.all(16),child:Text(_t(c,'Unable to load. Check connection, approved student status and campus rules.','লোড করা যায়নি। সংযোগ, শিক্ষার্থী যাচাই ও ক্যাম্পাসের নিয়ম পরীক্ষা করুন।')));
Widget _wait()=>const Center(child:CircularProgressIndicator());
void _notice(BuildContext c,bool success)=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(success?_t(c,'Updated successfully.','সফলভাবে হালনাগাদ হয়েছে।'):_t(c,'Action blocked. Check status, verification, PIN and connection.','কাজটি আটকে গেছে। অবস্থা, যাচাই, পিন ও সংযোগ পরীক্ষা করুন।'))));

/// Shared entry points; never replaces the existing marketplace or navigation.
class CampusCommunitySection extends StatelessWidget {
  const CampusCommunitySection({super.key});
  @override
  Widget build(BuildContext context) => Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(_t(context,'Campus community','ক্যাম্পাস কমিউনিটি'),style:Theme.of(context).textTheme.titleLarge),
    const SizedBox(height:6),
    Wrap(spacing:8,runSpacing:6,children:[
      for(final entry in [('giveaway',Icons.card_giftcard),('lostFound',Icons.search),('kit',Icons.school_outlined)])
        ActionChip(avatar:Icon(entry.$2,size:18),label:Text(_kind(context,entry.$1)),onPressed:()=>_go(context,CampusFeed(kind:entry.$1))),
      const SwapEntry(),
    ]),
  ]));
}

class CampusFeed extends StatefulWidget {
  final String kind;
  final bool initialMine, initialFound;
  const CampusFeed({super.key,required this.kind,this.initialMine=false,this.initialFound=false});
  @override State<CampusFeed> createState()=>_CampusFeedState();
}
class _CampusFeedState extends State<CampusFeed> {
  late bool mine=widget.initialMine;
  String search='';
  late bool found=widget.initialFound;
  final List<QueryDocumentSnapshot<Map<String,dynamic>>> older=[];
  bool loadingMore=false;
  bool end=false;
  int _generation=0;
  late Stream<QuerySnapshot<Map<String,dynamic>>> _feed=query.snapshots(includeMetadataChanges:true);
  Query<Map<String,dynamic>> get query {
    Query<Map<String,dynamic>> q=CampusStore.posts.where('kind',isEqualTo:widget.kind=='lostFound'?(found?'found':'lost'):widget.kind);
    if(mine) q=q.where('ownerId',isEqualTo:FirebaseAuth.instance.currentUser?.uid??'');
    // Avoid new composite index requirements: equality filters + document ID order.
    return q.orderBy(FieldPath.documentId).limit(30);
  }
  void reset(VoidCallback change){setState((){change();_generation++;older.clear();end=false;loadingMore=false;_feed=query.snapshots(includeMetadataChanges:true);});}
  Future<void> more(QueryDocumentSnapshot<Map<String,dynamic>> last) async {
    if(loadingMore||end)return;
    final q=query;
    final generation=_generation;
    setState(()=>loadingMore=true);
    try {
      final next=await q.startAfterDocument(last).get(const GetOptions(source:Source.server));
      if(mounted&&generation==_generation)setState((){older.addAll(next.docs);end=next.docs.length<30;});
    }catch(_){if(mounted&&generation==_generation)_notice(context,false);}finally{if(mounted&&generation==_generation)setState(()=>loadingMore=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_kind(context,widget.kind)),actions:const[AppPreferenceActions()]),body:AdaptiveFeed(header:[
    if(widget.kind=='lostFound') Padding(padding:const EdgeInsets.all(8),child:SegmentedButton<bool>(segments:[ButtonSegment(value:false,label:Text(_kind(context,'lost'))),ButtonSegment(value:true,label:Text(_kind(context,'found')))],selected:{found},onSelectionChanged:(v)=>reset(()=>found=v.first))),
    Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:TextField(onChanged:(v)=>setState(()=>search=v.trim().toLowerCase()),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:_t(context,'Search loaded posts','লোড করা পোস্ট খুঁজুন')))),
    SwitchListTile(title:Text(_t(context,'My posts','আমার পোস্ট')),value:mine,onChanged:(v)=>reset(()=>mine=v)),
    Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:FilledButton.icon(onPressed:()=>_go(context,_Compose(kind:widget.kind=='lostFound'?(found?'found':'lost'):widget.kind)),icon:const Icon(Icons.add),label:Text(_t(context,'Create post','নতুন পোস্ট')))),
    ],content:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(key:ValueKey(_feed),stream:_feed,builder:(c,s){
      if(s.hasError)return FeedLoadError(onRetry:()=>reset((){}));if(!s.hasData)return _wait();
      final all={for(final d in [...s.data!.docs,...older])d.id:d};
      for(final d in s.data!.docs){all[d.id]=d;}
      final loaded=all.values.toList()..sort((a,b)=>a.id.compareTo(b.id));
      final cached=s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites;
      final visible=loaded.where((d){final p=d.data();return '${p['title']} ${p['description']} ${p['department']}'.toLowerCase().contains(search);}).toList();
      final showMore=!end&&loaded.isNotEmpty&&loaded.length>=30;
      final rows=visible.isEmpty?1:visible.length;
      return ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows+1+(showMore?1:0),itemBuilder:(c,index){
        if(index==0){
          return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            DataFreshnessNotice(cached:cached),
            if(cached) OutlinedButton.icon(onPressed:()=>reset((){}),icon:const Icon(Icons.refresh),label:Text(_t(c,'Reconnect / refresh','পুনঃসংযোগ / হালনাগাদ'))),
            if(older.isNotEmpty)Text(_t(c,'Check availability in item details.','পণ্যের বিস্তারিত থেকে প্রাপ্যতা যাচাই করুন।')),
            if(older.isNotEmpty&&!cached)Align(alignment: Alignment.centerRight, child: IconButton(onPressed:()=>reset((){}),tooltip:_t(c,'Refresh','হালনাগাদ'),icon:const Icon(Icons.refresh))),
          ]);
        }
        final row=index-1;
        if(row==rows)return OutlinedButton(onPressed:loadingMore||cached?null:()=>more(loaded.last),child:Text(loadingMore?_t(c,'Loading…','লোড হচ্ছে…'):_t(c,'Load more','আরও দেখুন')));
        if(visible.isEmpty)return cached ? const SizedBox.shrink() : CampusEmptyState(titleEn:'No posts here',titleBn:'এখানে পোস্ট নেই',icon:widget.kind=='kit'?Icons.school_outlined:widget.kind=='giveaway'?Icons.card_giftcard:Icons.search);
        final d=visible[row];
        return Card(key:ValueKey(d.id),child:ListTile(onTap:cached?null:()=>_go(c,_Details(id:d.id)),leading:ItemPhoto(url:d.data()['imageUrl'],placeholder:widget.kind=='kit'?Icons.school_outlined:widget.kind=='giveaway'?Icons.card_giftcard:Icons.search),title:Text('${d.data()['title']}',maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text('${_status(c,d.data()['status'] as String)} • ${d.data()['location']}'),trailing:widget.kind=='lostFound'?const Icon(Icons.chevron_right):Text(d.data()['price']==0?_t(c,'Free','বিনামূল্যে'):'৳${d.data()['price']}')));
      });
    })));
}

class _Compose extends StatefulWidget {
  final String kind;
  const _Compose({required this.kind});
  @override State<_Compose> createState()=>_ComposeState();
}
class _ComposeState extends State<_Compose> {
  final form=GlobalKey<FormState>();
  final _draft=GlobalKey<LocalTextDraftCardState>();
  final title=TextEditingController(),description=TextEditingController(),location=TextEditingController(),department=TextEditingController(),question=TextEditingController(),price=TextEditingController(text:'0');
  final components=TextEditingController();
  bool busy=false;
  bool acknowledged=false;
  XFile? photo;
  bool get lost=>['lost','found'].contains(widget.kind);
  @override void dispose(){for(final c in [title,description,location,department,question,price,components]){c.dispose();}super.dispose();}
  Widget field(TextEditingController ctrl,String label,int max,{bool optional=false,int lines=1})=>TextFormField(controller:ctrl,enabled:!busy,decoration:InputDecoration(labelText:label),maxLength:max,maxLines:lines,validator:(v)=>!optional&&(v??'').trim().isEmpty?_t(context,'Required','প্রয়োজনীয়'):null);
  Future<void> submit() async {
    if(busy||!acknowledged||!form.currentState!.validate())return;
    final amount=widget.kind=='kit'?int.tryParse(_digits(price.text.trim())):0;
    if(amount==null||amount<0||amount>1000000){_notice(context,false);return;}
    List<KitComponent> manifest=const [];
    if(widget.kind=='kit'){
      try{manifest=KitComponent.parse(components.text);}
      on FormatException{_notice(context,false);return;}
    }
    final account=FirebaseAuth.instance.currentUser?.uid;
    if(account==null)return;
    setState(()=>busy=true);
    try{
      if(!await StudentGate.authorize(context)||!mounted)return;
      final inventoryId=lost?null:await SharedInventory.pick(context,'campus_posts');
      if((!lost&&inventoryId==null)||!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
      final selectedPhoto=photo;
      final imageUrl=selectedPhoto==null?'':await LendingStore.uploadPhoto(selectedPhoto,account);
      if(!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
      await CampusStore.post(imageUrl:imageUrl,kind:widget.kind,title:title.text.trim(),description:description.text.trim(),location:location.text.trim(),department:department.text.trim(),question:lost?question.text.trim():'',price:amount,inventoryId:inventoryId,kitComponents:manifest);
      if(mounted){await _draft.currentState?.clearAfterPublish();}
      if(mounted){_notice(context,true);Navigator.pop(context);}
    } on PreviousOperationCommitted {if(mounted&&FirebaseAuth.instance.currentUser?.uid==account)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'An earlier post was confirmed. Review your posts before posting again.','আগের পোস্ট নিশ্চিত হয়েছে। আবার পোস্টের আগে নিজের পোস্টগুলো দেখুন।'))));}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Create campus post','ক্যাম্পাস পোস্ট তৈরি')),actions:const[AppPreferenceActions()]),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[
    Text(_kind(context,widget.kind),style:Theme.of(context).textTheme.headlineSmall),
    if(widget.kind=='giveaway'||widget.kind=='kit')LocalTextDraftCard(key:_draft,kind:widget.kind,title:title,description:description,busy:busy),
    WorkspaceForm(busy:busy,canAdvance:(step)=>step!=1||widget.kind!='kit'||(int.tryParse(_digits(price.text.trim()))??-1)>=0&&(int.tryParse(_digits(price.text.trim()))??1000001)<=1000000,sections:[(('Item information','পণ্যের তথ্য'),Icons.description_outlined,[
    field(title,_t(context,'Item name','পণ্যের নাম'),120),
    field(description,widget.kind=='kit'?_t(context,'List every included item and its condition','প্রতিটি অন্তর্ভুক্ত পণ্য ও অবস্থা লিখুন'):_t(context,'Description and condition','বিবরণ ও অবস্থা'),1500,lines:5),
    ]), (('Meeting and conditions','সাক্ষাৎ ও শর্ত'),Icons.place_outlined,[
    field(location,_t(context,'Safe campus meeting point','নিরাপদ ক্যাম্পাস সাক্ষাতের স্থান'),120),
    field(department,_t(context,'Relevant department (optional)','সংশ্লিষ্ট বিভাগ (ঐচ্ছিক)'),120,optional:true),
    if(lost)field(question,_t(context,'Ownership question (do not include answer)','মালিকানা যাচাইয়ের প্রশ্ন (উত্তর লিখবেন না)'),300,lines:2),
    if(widget.kind=='kit')TextFormField(controller:components,enabled:!busy,maxLines:4,maxLength:450,decoration:InputDecoration(labelText:_t(context,'Kit contents (optional)','কিটের উপকরণ (ঐচ্ছিক)'),helperText:_t(context,'One per line: name | quantity (max 5). Whole kit only.','প্রতি লাইনে: নাম | পরিমাণ (সর্বোচ্চ ৫টি)। সম্পূর্ণ কিট।')),validator:(v){try{KitComponent.parse(v??'');return null;}on FormatException{return _t(context,'Enter valid names and quantities 1–100','সঠিক নাম ও ১–১০০ পরিমাণ দিন');}}),
    if(widget.kind=='kit')TextFormField(controller:price,enabled:!busy,keyboardType:TextInputType.number,maxLength:7,decoration:InputDecoration(labelText:_t(context,'Total price in BDT (0 = free)','মোট মূল্য টাকায় (০ = বিনামূল্যে)'))),
    if(!lost)...[
      OutlinedButton.icon(onPressed:busy?null:()async{try{final selected=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:75,maxWidth:1200,maxHeight:1200);if(mounted&&selected!=null)setState(()=>photo=selected);}catch(_){if(context.mounted)_notice(context,false);}},icon:const Icon(Icons.photo_library_outlined),label:Text(_t(context,'Select optional item photo','ঐচ্ছিক পণ্যের ছবি নির্বাচন'))),
      if(photo!=null)SelectedItemPhoto(photo:photo!,onRemove:busy?null:()=>setState(()=>photo=null)),
      Text(_t(context,'Public item photo only. Anyone with the image link may view it. Never upload identity documents or personal information.','শুধু প্রকাশযোগ্য পণ্যের ছবি। ছবির লিংক থাকলে অন্যরাও দেখতে পারেন। পরিচয়পত্র বা ব্যক্তিগত তথ্য দেবেন না।')),
    ],
    ]), (('Review and publish','যাচাই ও প্রকাশ'),Icons.fact_check_outlined,[
    WorkspaceReview(fields:[(('Item name','পণ্যের নাম'),title),(('Description','বিবরণ'),description),(('Meeting point','সাক্ষাতের স্থান'),location),(('Department (optional)','বিভাগ (ঐচ্ছিক)'),department),if(lost)(('Ownership question','মালিকানা প্রশ্ন'),question),if(widget.kind=='kit')(('Price (BDT)','মূল্য (টাকা)'),price),if(widget.kind=='kit')(('Kit contents','কিটের উপকরণ'),components)]),
    CheckboxListTile(value:acknowledged,onChanged:busy?null:(v)=>setState(()=>acknowledged=v==true),title:Text(_t(context,'No ID numbers, private documents or contact details. Items are mine to give, or found property to return. Kits are separate bundles, not listed elsewhere.','আইডি নম্বর, ব্যক্তিগত নথি বা যোগাযোগের তথ্য দেব না। পণ্য আমার দেওয়ার অধিকার আছে অথবা পাওয়া পণ্য ফেরত দেব। কিটের পণ্য আলাদা, অন্যত্র তালিকাভুক্ত নয়।'))),
    FilledButton(onPressed:busy||!acknowledged?null:submit,child:Text(busy?_t(context,'Submitting…','জমা হচ্ছে…'):_t(context,'Publish','প্রকাশ করুন'))),
    ])]),
  ])));
}

class _Details extends StatefulWidget {
  final String id;
  const _Details({required this.id});
  @override State<_Details> createState()=>_DetailsState();
}
class _DetailsState extends State<_Details> {
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _detailStream=CampusStore.posts.doc(widget.id).snapshots(includeMetadataChanges:true);
  void _retryDetails()=>setState(()=>_detailStream=CampusStore.posts.doc(widget.id).snapshots(includeMetadataChanges:true));
  bool busy=false;
  Future<void> act(Future<void> Function() action,{bool verify=false}) async {
    if(busy)return;setState(()=>busy=true);
    try{if(verify&&(!await StudentGate.authorize(context)||!mounted))return;await action();if(mounted)_notice(context,true);}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<String?> ask(String title,{int limit=500,bool pin=false}) async {
    String value='';
    return showDialog<String>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:TextField(maxLength:limit,keyboardType:pin?TextInputType.number:TextInputType.multiline,onChanged:(v)=>value=v,decoration:InputDecoration(labelText:pin?_t(c,'12-digit PIN','১২ সংখ্যার পিন'):_t(c,'Private response','ব্যক্তিগত উত্তর'))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(_t(c,'Cancel','বাতিল'))),FilledButton(onPressed:()=>Navigator.pop(c,value.trim()),child:Text(_t(c,'Continue','এগিয়ে যান')))]));
  }
  Future<void> confirm(String title,Future<void> Function() action,{bool verify=false}) async {
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(_t(c,'No','না'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(_t(c,'Yes','হ্যাঁ')))]));
    if(yes==true&&mounted)await act(action,verify:verify);
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Campus post','ক্যাম্পাস পোস্ট')),actions:const[AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_detailStream,builder:(c,s){
    if(s.hasError)return FeedLoadError(onRetry:_retryDetails);if(!s.hasData||s.connectionState!=ConnectionState.active)return const FeedSkeleton();final p=s.data!.data();if(p==null)return _error(c);
    final uid=FirebaseAuth.instance.currentUser?.uid;
if(uid==null)return _error(c);
    if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return CachedTransactionView(title:_t(c,'Campus post','ক্যাম্পাস পোস্ট'),pending:s.data!.metadata.hasPendingWrites,onRetry:_retryDetails);
    final owner=p['ownerId']==uid, selected=p['selectedUid']==uid;
    final status=p['status'] as String, kind=p['kind'] as String;
    final manifest=kind=='kit'?KitComponent.fromRecord(p['kitComponents']):const <KitComponent>[];
    return ListView(padding:const EdgeInsets.all(16),children:[
      if(ItemPhoto.isPublicUrl(p['imageUrl']))Center(child:ItemPhoto(url:p['imageUrl'],size:220,fit:BoxFit.contain)),
      WorkspaceSection(title:'${p['title']}',icon:Icons.inventory_2_outlined,children:[
        WorkspaceFact(label:_t(c,'Post type','পোস্টের ধরন'),value:_kind(c,kind)),
        WorkspaceFact(label:_t(c,'Description','বিবরণ'),value:'${p['description']}'),
        for(final component in manifest)WorkspaceFact(label:component.name,value:'${component.quantity} • ${_status(c,status)}'),
        WorkspaceFact(label:_t(c,'Meeting point','সাক্ষাতের স্থান'),value:'${p['location']}'),
        if('${p['department']}'.isNotEmpty)WorkspaceFact(label:_t(c,'Department','বিভাগ'),value:'${p['department']}'),
        if(kind=='kit'||kind=='giveaway')WorkspaceFact(label:_t(c,'Price','মূল্য'),value:p['price']==0?_t(c,'Free','বিনামূল্যে'):'৳${p['price']} • ${_t(c,'Pay in person at handover','হস্তান্তরের সময় সরাসরি মূল্য দিন')}'),
      ]),
      WorkspaceProgress(status:status,statusLabel:_status(c,status),steps:const [
        ('open',('Applications open','আবেদন চলছে')),('reserved',('Participant selected','অংশগ্রহণকারী নির্বাচিত')),('handed',('Handover confirmation','হস্তান্তর নিশ্চয়ন')),('completed',('Exchange complete','আদান-প্রদান সম্পন্ন')),
      ],next:switch(status){
        'open'=>owner?_t(c,'Next: review applications and select the right participant.','পরবর্তী কাজ: আবেদন দেখে সঠিক অংশগ্রহণকারী নির্বাচন করুন।'):_t(c,'Next: apply or claim if appropriate.','পরবর্তী কাজ: প্রযোজ্য হলে আবেদন করুন।'),
        'reserved'=>owner||selected?_t(c,'Next: arrange an actual handover.','পরবর্তী কাজ: বাস্তব হস্তান্তরের ব্যবস্থা করুন।'):null,
        'handed'=>owner||selected?_t(c,'Next: receiver confirms only after receipt.','পরবর্তী কাজ: পণ্য গ্রহণের পরেই নিশ্চয়ন করুন।'):null,
        _=>null,
      }),
      OutlinedButton.icon(onPressed:()=>_go(c,PublicProfileScreen(userId:p['ownerId'] as String)),icon:const Icon(Icons.person_outline),label:Text(_t(c,'View posting student','পোস্টদাতার প্রোফাইল'))),
      if('${p['question']}'.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(12),child:Text('${_t(c,'Ownership question','মালিকানা যাচাইয়ের প্রশ্ন')}: ${p['question']}'))),
      if(owner&&status=='open')_claims(p),
      if(!owner&&status=='open')StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:CampusStore.claim(widget.id,uid).snapshots(),builder:(c,a){
        if(a.hasError)return _error(c);if(!a.hasData)return _wait();
        if(a.data!.exists)return a.data!.data()?['active']==true?OutlinedButton(onPressed:busy?null:()=>act(()=>CampusStore.withdraw(widget.id)),child:Text(_t(c,'Withdraw request','আবেদন প্রত্যাহার'))):Text(_t(c,'Request withdrawn','আবেদন প্রত্যাহৃত'));
        return FilledButton(onPressed:busy?null:()async{final answer=await ask(_t(context,'Answer the question or explain your need','প্রশ্নের উত্তর অথবা প্রয়োজন লিখুন'));if(answer!=null&&answer.isNotEmpty&&mounted)await act(()=>CampusStore.apply(widget.id,answer),verify:true);},child:Text(_t(c,'Apply / claim','আবেদন করুন')));
      }),
      if((owner||selected)&&p['selectedUid'] is String&&(p['selectedUid'] as String).isNotEmpty)ContextChatButton(kind:'campus',sourceId:widget.id,ownerId:p['ownerId'] as String,peerId:p['selectedUid'] as String),
      if((owner||selected)&&['reserved','handed','completed'].contains(status))...[
        const Divider(),Text(_t(c,'Selected exchange','নির্বাচিত আদান-প্রদান'),style:Theme.of(c).textTheme.titleMedium),
        OutlinedButton(onPressed:()=>_go(c,PublicProfileScreen(userId:(owner?p['selectedUid']:p['ownerId']) as String)),child:Text(_t(c,'View other participant','অন্য অংশগ্রহণকারীর প্রোফাইল'))),
        if(status=='reserved'&&uid==CampusStore.giver(p))FilledButton(onPressed:busy?null:()=>confirm(_t(context,'Have you physically handed over the item and agreed payment (if any)?','বাস্তবে পণ্য হস্তান্তর ও প্রযোজ্য মূল্য আদান-প্রদান হয়েছে কি?'),()=>CampusStore.handover(widget.id),verify:true),child:Text(_t(c,'Confirm handover & issue PIN','হস্তান্তর নিশ্চিত করে পিন তৈরি'))),
        if(status=='handed'&&uid==CampusStore.giver(p))StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:CampusStore.secret(widget.id,'handover').snapshots(),builder:(c,a){if(a.hasError)return _error(c);if(!a.hasData)return _wait();final pin=a.data!.data()?['pin'];return pin is String?Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[Text(_t(c,'Share only with the selected receiver','শুধু নির্বাচিত গ্রহণকারীকে দিন')),QrImageView(data:'wastealth:campus:${widget.id}:$pin',size:180,backgroundColor:Colors.white),SelectableText(pin,style:Theme.of(c).textTheme.headlineSmall),TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:pin)),icon:const Icon(Icons.copy),label:Text(_t(c,'Copy PIN','পিন কপি')))]))):_error(c);}),
        if(status=='handed'&&uid==CampusStore.receiver(p))Text(_t(c,'Up to 5 PIN attempts per 15-minute window.','১৫ মিনিটের নির্ধারিত সময়ে সর্বোচ্চ ৫ বার পিন চেষ্টা।')),
        if(status=='handed'&&uid==CampusStore.receiver(p))FilledButton(onPressed:busy?null:()async{final pin=await ask(_t(context,'Enter PIN only after receiving the item','পণ্য হাতে পাওয়ার পরেই পিন দিন'),limit:12,pin:true);if(pin!=null&&RegExp(r'^\d{12}$').hasMatch(_digits(pin))&&mounted)await act(()=>CampusStore.receive(widget.id,_digits(pin)),verify:true);},child:Text(_t(c,'Confirm receipt','গ্রহণ নিশ্চিত করুন'))),
        if(status=='handed'&&uid==CampusStore.receiver(p))OutlinedButton.icon(onPressed:busy?null:()async{final pin=await Navigator.of(context).push<String>(MaterialPageRoute(builder:(_)=>_CampusScanner(id:widget.id)));if(pin!=null&&context.mounted)await confirm(_t(context,'Have you received the item in person?','আপনি কি বাস্তবে পণ্য গ্রহণ করেছেন?'),()=>CampusStore.receive(widget.id,pin),verify:true);},icon:const Icon(Icons.qr_code_scanner),label:Text(_t(c,'Scan QR','কিউআর স্ক্যান'))),
      ],
      if(owner&&['open','reserved'].contains(status))OutlinedButton(onPressed:busy?null:()=>confirm(_t(context,'Cancel this post permanently?','পোস্টটি স্থায়ীভাবে বাতিল করবেন?'),()=>CampusStore.cancel(widget.id,p,uid)),child:Text(_t(c,'Cancel post','পোস্ট বাতিল'))),
      if(!owner || p['selectedUid'] is String && (p['selectedUid'] as String).isNotEmpty) SafetyActions(kind:'campus',target:widget.id),
      if(busy)const LinearProgressIndicator(),
    ]);
  }));
  Widget _claims(Map<String,dynamic> shown)=>OutlinedButton.icon(onPressed:busy?null:()async{
    final account=FirebaseAuth.instance.currentUser?.uid;
    if(account==null)return;
    final selected=await Navigator.of(context).push<CursorChoice>(MaterialPageRoute(builder:(_)=>CursorChoicePage(uid:account,
      query:CampusStore.posts.doc(widget.id).collection('claims'),include:(d)=>d.data()['active']==true,
      label:(d)=>'${d.data()['answer']}',titleEn:'Private applications',titleBn:'ব্যক্তিগত আবেদন',
      details:(c,d)=>_go(c,PublicProfileScreen(userId:d.id)))));
    if(!mounted||selected==null||FirebaseAuth.instance.currentUser?.uid!=account)return;
    await confirm(_t(context,'Choose this applicant? Review the ownership answer first.','এই আবেদনকারীকে নির্বাচন করবেন? আগে মালিকানার উত্তর যাচাই করুন।'),()async{
      if(FirebaseAuth.instance.currentUser?.uid!=account)throw StateError('Account changed');
      await CampusStore.select(widget.id,selected.id,shown,account);
    },verify:true);
  },icon:const Icon(Icons.people_outline),label:Text(_t(context,'Review private applications','ব্যক্তিগত আবেদন পর্যালোচনা')));

}

class _CampusScanner extends StatefulWidget {
  final String id;
  const _CampusScanner({required this.id});
  @override State<_CampusScanner> createState()=>_CampusScannerState();
}
class _CampusScannerState extends State<_CampusScanner> {
  bool done=false;
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Scan handover QR','হস্তান্তরের কিউআর স্ক্যান'))),body:MobileScanner(onDetect:(capture){
    if(done||!mounted)return;
    final prefix='wastealth:campus:${widget.id}:';
    for(final barcode in capture.barcodes){final raw=barcode.rawValue;if(raw!=null&&raw.startsWith(prefix)){final pin=raw.substring(prefix.length);if(RegExp(r'^[0-9]{12}$').hasMatch(pin)){done=true;Navigator.pop(context,pin);break;}}}
  }));
}

/// Opens a matched campus post using its existing detail screen.
class CampusPostDetails extends StatelessWidget {
  final String id;
  const CampusPostDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_Details(id:id);
}

class CampusCreatePage extends StatelessWidget {
  const CampusCreatePage({super.key,required this.kind});
  final String kind;
  @override Widget build(BuildContext context)=>_Compose(kind:kind);
}
