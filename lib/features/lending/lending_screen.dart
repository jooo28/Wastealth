import '../../core/widgets/campus_empty_state.dart';
import '../../core/release/pending_operation.dart';
import '../../core/release/paged_message_history.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/chat_write_quota.dart';
import '../../core/widgets/message_send_guard.dart';
import '../campus_tools/local_text_draft.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/cursor_page_feed.dart';
import '../../core/widgets/paged_query_panel.dart';
import '../../core/widgets/catalogue_pages.dart';
import '../../core/widgets/item_photo.dart';
import '../safety/safety_screen.dart';
import '../inventory/shared_inventory.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../categories/categories_screen.dart';
import '../verification/student_verification.dart';
import '../profile/public_profile_screen.dart';
import 'lending_store.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';

String _l(BuildContext c,String en,String bn) => Localizations.localeOf(c).languageCode == 'bn' ? bn : en;
String _number(BuildContext c,num n) => Localizations.localeOf(c).languageCode == 'bn' ? n.toString().replaceAllMapped(RegExp(r'[0-9]'),(m)=>'০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]) : n.toString();
String _days(BuildContext c,int n) => '${_number(c,n)} ${_l(c,n==1?'day':'days','দিন')}';
String _ascii(String s) => s.replaceAllMapped(RegExp('[০-৯]'),(m)=>'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString());
String _status(BuildContext c,String value) {
  const en = {'pending':'Requested','accepted':'Accepted','handover':'Handover confirmation','borrowed':'Borrowed','returning':'Return confirmation','returned':'Returned','rejected':'Rejected','cancelled':'Cancelled','overdue':'Overdue','available':'Available','unavailable':'Unavailable','reserved':'Reserved','new':'New','good':'Good','used':'Used'};
  const bn = {'pending':'আবেদন করা হয়েছে','accepted':'গৃহীত','handover':'হস্তান্তর নিশ্চিতকরণ','borrowed':'ধার নেওয়া হয়েছে','returning':'ফেরত নিশ্চিতকরণ','returned':'ফেরত দেওয়া হয়েছে','rejected':'প্রত্যাখ্যাত','cancelled':'বাতিল','overdue':'ফেরতের সময় পেরিয়েছে','available':'ধার দেওয়া যাবে','unavailable':'অনুপলব্ধ','reserved':'সংরক্ষিত','new':'নতুন','good':'ভালো','used':'ব্যবহৃত'};
  return _l(c,en[value]??'Unknown',bn[value]??'অজানা');
}
void _notice(BuildContext c,String en,String bn) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(_l(c,en,bn))));
Future<T?> _page<T>(BuildContext c,Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder:(_)=>page));
Widget _loading() => const Center(child:CircularProgressIndicator());
Widget _error(BuildContext c) => Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(_l(c,'Unable to load. Check connection and lending rules.','লোড করা যায়নি। সংযোগ ও ধার দেওয়ার নিয়ম যাচাই করুন।'),textAlign:TextAlign.center)));
Widget _empty(BuildContext c) => Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(_l(c,'Nothing to show yet.','এখনো কিছু নেই।'))));
String _displayStatus(Map<String,dynamic> d) => d['activeLoanId'] != '' ? 'reserved' : d['available']==true ? 'available' : 'unavailable';

/// Retains the original Buy/Sell category browser and adds a separate free marketplace.
class MarketplaceTabs extends StatefulWidget {
  final VoidCallback? onBack;
  const MarketplaceTabs({super.key, this.onBack});
  @override
  State<MarketplaceTabs> createState()=>_MarketplaceTabsState();
}
class _MarketplaceTabsState extends State<MarketplaceTabs> {
  int selected=0;
  @override
  Widget build(BuildContext context)=>SafeArea(bottom:false,child:AdaptiveFeed(headerFraction:.38,header:[
    if(widget.onBack!=null || Navigator.of(context).canPop())
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        BackButton(onPressed:widget.onBack),
        Expanded(child:Text(_l(context,'Marketplace','মার্কেটপ্লেস'),style:Theme.of(context).textTheme.titleMedium)),
      ])),
    Padding(padding:const EdgeInsets.fromLTRB(16,8,16,4),child:SizedBox(width:double.infinity,child:SegmentedButton<int>(
      segments:[ButtonSegment(value:0,label:Text(_l(context,'Buy / Sell','কেনা / বেচা')),icon:MediaQuery.sizeOf(context).width>=400?const Icon(Icons.shopping_bag_outlined):null),ButtonSegment(value:1,label:Text(_l(context,'Lend / Borrow','ধার দেওয়া / নেওয়া')),icon:MediaQuery.sizeOf(context).width>=400?const Icon(Icons.handshake_outlined):null)],
      selected:{selected},onSelectionChanged:(value)=>setState(()=>selected=value.first)))),
    const CampusCommunitySection(),
    const SmartDiscoverySection(),
    ],content:IndexedStack(index:selected,children:const [CategoriesScreen(),LendingMarketplace()])));
}
class LendingMarketplace extends StatefulWidget {
  final bool? lending;
  final int initialTab;
  const LendingMarketplace({super.key, this.lending, this.initialTab = 0});
  @override
  State<LendingMarketplace> createState()=>_LendingMarketplaceState();
}
class _LendingMarketplaceState extends State<LendingMarketplace> {
  late int tab=widget.initialTab;
  String search='';
  bool onlyAvailable=true;
  @override
  Widget build(BuildContext context) {
    final user=FirebaseAuth.instance.currentUser;
    if(user==null) return Center(child:Text(_l(context,'Sign in to continue.','চালিয়ে যেতে লগইন করুন।')));
    final scheme=Theme.of(context).colorScheme;
    return AdaptiveFeed(header:[
      Padding(padding:const EdgeInsets.fromLTRB(16,10,16,4),child:Row(children:[Expanded(child:Text(widget.lending == null ? _l(context,'Campus sharing','ক্যাম্পাসে বিনামূল্যে ধার') : widget.lending! ? _l(context,'Your lending workspace','ধার দেওয়ার স্পেস') : _l(context,'Borrow for free','বিনামূল্যে ধার নিন'),style:Theme.of(context).textTheme.titleLarge)),const AppPreferenceActions()])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Card(color:scheme.surface,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(_l(context,'Share more. Spend nothing.','ভাগ করে ব্যবহার করুন, খরচ ছাড়াই।'),style:Theme.of(context).textTheme.titleMedium),
        const SizedBox(height:4),Text(_l(context,'Verified students only. One open borrowing request or loan per student. No payment or deposit.','শুধু যাচাইকৃত শিক্ষার্থী। একজনের একবারে একটি অসমাপ্ত আবেদন বা ধার। কোনো টাকা বা জামানত নেই।')),
        const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[
          if(widget.lending != false) FilledButton.icon(onPressed:()=>_page(context,const _PostPage()),icon:const Icon(Icons.add),label:Text(_l(context,'Lend an item','ধার দেওয়ার পণ্য যোগ'))),
          if(widget.lending != true) OutlinedButton.icon(onPressed:()=>_page(context,const _PostPage(wanted:true)),icon:const Icon(Icons.edit_note),label:Text(_l(context,'Post a need','প্রয়োজন জানিয়ে পোস্ট'))),
          OutlinedButton.icon(onPressed:()=>_page(context,_ActivityPage(lending:widget.lending)),icon:const Icon(Icons.history),label:Text(_l(context,'My activity','আমার কার্যক্রম'))),
        ]),
      ])))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:SegmentedButton<int>(segments:[ButtonSegment(value:0,label:Text(widget.lending==true?_l(context,'My items','আমার পণ্য'):_l(context,'Items','পণ্য'))),ButtonSegment(value:1,label:Text(widget.lending==false?_l(context,'My needs','আমার প্রয়োজন'):_l(context,'Wanted','প্রয়োজনীয় পণ্য')))],selected:{tab},onSelectionChanged:(v)=>setState(()=>tab=v.first))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(onChanged:(v)=>setState(()=>search=v.trim().toLowerCase()),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:_l(context,'Search by name or description','নাম বা বিবরণ দিয়ে খুঁজুন')))),
      if(tab==0 && widget.lending != true) SwitchListTile(value:onlyAvailable,onChanged:(v)=>setState(()=>onlyAvailable=v),title:Text(_l(context,'Available only','শুধু উপলভ্য পণ্য'))),
      ],content:tab==0?_items(user.uid):_wanted(user.uid));
  }
  bool _matches(Map<String,dynamic> d)=>'${d['title']} ${d['description']}'.toLowerCase().contains(search);
  Widget _items(String uid)=>CursorPageFeed(
    key:ValueKey('lend-items:$uid:${widget.lending}'),uid:uid,
    query:widget.lending==true?LendingStore.items.where('ownerId',isEqualTo:uid):LendingStore.items,
    include:(e)=>_matches(e.data())&&(widget.lending==true?e.data()['ownerId']==uid:widget.lending==false?e.data()['ownerId']!=uid&&(!onlyAvailable||_displayStatus(e.data())=='available'):(!onlyAvailable||_displayStatus(e.data())=='available'||e.data()['ownerId']==uid)),
    emptyEn:'No items to borrow here',emptyBn:'ধার নেওয়ার পণ্য নেই',emptyIcon:Icons.inventory_2_outlined,padding:const EdgeInsets.fromLTRB(16,8,16,140),
    buildRow:(c,d,confirmed)=>AbsorbPointer(absorbing:!confirmed,child:_ItemCard(doc:d)),
  );
  Widget _wanted(String uid)=>CursorPageFeed(
    key:ValueKey('lend-wanted:$uid:${widget.lending}'),uid:uid,
    query:widget.lending==false?LendingStore.wanted.where('ownerId',isEqualTo:uid):LendingStore.wanted,
    include:(e)=>_matches(e.data())&&(widget.lending==true?e.data()['ownerId']!=uid&&e.data()['open']==true:widget.lending==false?e.data()['ownerId']==uid:(e.data()['open']==true||e.data()['ownerId']==uid)),
    emptyEn:'No borrowing needs here',emptyBn:'ধার নেওয়ার আবেদন নেই',emptyIcon:Icons.assignment_outlined,padding:const EdgeInsets.fromLTRB(16,8,16,140),
    buildRow:(c,d,confirmed)=>AbsorbPointer(absorbing:!confirmed,child:_WantedCard(doc:d)),
  );
}
class _ItemCard extends StatelessWidget {
  final LendingDoc doc;
  const _ItemCard({required this.doc});
  @override
  Widget build(BuildContext context) {
    final d=doc.data(); final url=d['imageUrl'] as String? ?? '';
    return Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>_page(context,_ItemPage(id:doc.id)),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
      ItemPhoto(url:url,size:72),
      const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(d['title'] as String,style:Theme.of(context).textTheme.titleMedium,maxLines:2,overflow:TextOverflow.ellipsis),Text(_l(context,'Free to borrow','বিনামূল্যে ধার'),style:TextStyle(color:Theme.of(context).colorScheme.primary)),Text('${_l(context,'Up to','সর্বোচ্চ')} ${_days(context,d['maxDays'] as int)}'),Text(_status(context,_displayStatus(d)))])),const Icon(Icons.chevron_right),
    ]))));
  }
}
class _PostPage extends StatefulWidget {
  final bool wanted;
  final String wantedId;
  final String initialTitle;
  const _PostPage({this.wanted=false,this.wantedId='',this.initialTitle=''});
  @override
  State<_PostPage> createState()=>_PostPageState();
}
class _PostPageState extends State<_PostPage> {
  final form=GlobalKey<FormState>();
  final _draft=GlobalKey<LocalTextDraftCardState>();
  late final TextEditingController title=TextEditingController(text:widget.initialTitle);
  final description=TextEditingController(),location=TextEditingController(),days=TextEditingController(text:'7');
  String condition='good'; XFile? photo; bool busy=false;
  @override
  void dispose(){title.dispose();description.dispose();location.dispose();days.dispose();super.dispose();}
  Widget _field(TextEditingController controller,String label,int max,{bool numeric=false,int lines=1})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:controller,enabled:!busy,maxLength:max,maxLines:lines,keyboardType:numeric?TextInputType.number:TextInputType.text,decoration:InputDecoration(labelText:label),validator:(value){final text=value?.trim()??'';if(text.isEmpty)return _l(context,'Required','আবশ্যক');if(numeric){final n=int.tryParse(_ascii(text));if(n==null||n<1||n>90)return _l(context,'Enter 1–90 days','১–৯০ দিন লিখুন');}return null;}));
  Future<void> _save()async {
    if(busy||!form.currentState!.validate())return;
    final account=FirebaseAuth.instance.currentUser?.uid;
    if(account==null)return;
    setState(()=>busy=true);
    try {
      if(!await StudentGate.authorize(context))return;
      if(!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
      final n=int.parse(_ascii(days.text.trim()));
      if(widget.wanted){await LendingStore.postWanted(title.text.trim(),description.text.trim(),n);}else{
        final inventoryId=await SharedInventory.pick(context,'lending_items');
        if(inventoryId==null||!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
        final url=photo==null?'':await LendingStore.uploadPhoto(photo!,account);
        if(!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
        await LendingStore.postItem(title:title.text.trim(),description:description.text.trim(),condition:condition,location:location.text.trim(),maxDays:n,imageUrl:url,wantedId:widget.wantedId,inventoryId:inventoryId);
      }
      if(mounted){await _draft.currentState?.clearAfterPublish();}
      if(mounted){_notice(context,'Posted successfully.','সফলভাবে পোস্ট করা হয়েছে।');Navigator.pop(context);}
    } on PreviousOperationCommitted {if(mounted&&FirebaseAuth.instance.currentUser?.uid==account)_notice(context,'A previous post was confirmed. Review My activity before posting again.','আগের পোস্ট নিশ্চিত হয়েছে। আবার পোস্টের আগে আমার কার্যক্রম দেখুন।');}catch(_){if(mounted)_notice(context,'Could not post. Check verification, photo upload and connection.','পোস্ট করা যায়নি। যাচাই, ছবি আপলোড ও সংযোগ দেখুন।');}finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.wanted?_l(context,'Post a borrowing need','ধার নেওয়ার প্রয়োজন পোস্ট'):_l(context,'Lend an item','ধার দেওয়ার পণ্য')),actions:const [AppPreferenceActions()]),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[
    if(widget.wantedId.isEmpty&&widget.initialTitle.isEmpty)LocalTextDraftCard(key:_draft,kind:widget.wanted?'borrowNeed':'lend',title:title,description:description,busy:busy),
    WorkspaceForm(busy:busy,sections:[(('Item information','পণ্যের তথ্য'),Icons.description_outlined,[
    _field(title,_l(context,'Item title','পণ্যের নাম'),120),_field(description,_l(context,'Description','বিবরণ'),1000,lines:4)]),
    (('Duration and handover','সময় ও হস্তান্তর'),Icons.calendar_today_outlined,[_field(days,widget.wanted?_l(context,'Needed duration (days)','প্রয়োজনীয় সময় (দিন)'):_l(context,'Maximum duration (days)','সর্বোচ্চ সময় (দিন)'),2,numeric:true),
    if(!widget.wanted)...[
      _field(location,_l(context,'Campus pickup location','ক্যাম্পাসে সংগ্রহের স্থান'),200),
      DropdownButtonFormField<String>(initialValue:condition,decoration:InputDecoration(labelText:_l(context,'Item condition','পণ্যের অবস্থা')),items:['new','good','used'].map((v)=>DropdownMenuItem(value:v,child:Text(_status(context,v)))).toList(),onChanged:busy?null:(v)=>setState(()=>condition=v!)),
      const SizedBox(height:12),OutlinedButton.icon(onPressed:busy?null:()async{try{final selected=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:75,maxWidth:1400,maxHeight:1400);if(mounted&&selected!=null)setState(()=>photo=selected);}catch(_){if(context.mounted)_notice(context,'Unable to select photo.','ছবি নির্বাচন করা যায়নি।');}},icon:const Icon(Icons.photo_library_outlined),label:Text(photo==null?_l(context,'Add optional item photo','ঐচ্ছিক পণ্যের ছবি দিন'):_l(context,'Photo selected (replace)','ছবি নির্বাচিত (পরিবর্তন করুন)'))),
      if(photo!=null)SelectedItemPhoto(photo:photo!,onRemove:busy?null:()=>setState(()=>photo=null)),
      Text(_l(context,'Only public item photos. Never upload a student ID or personal document here.','শুধু প্রকাশযোগ্য পণ্যের ছবি। এখানে পরিচয়পত্র বা ব্যক্তিগত নথি দেবেন না।')),
    ],
    ]), (('Review and publish','যাচাই ও প্রকাশ'),Icons.fact_check_outlined,[
    WorkspaceReview(fields:[(('Item title','পণ্যের নাম'),title),(('Description','বিবরণ'),description),(('Duration (days)','সময় (দিন)'),days),if(!widget.wanted)(('Pickup location','সংগ্রহের স্থান'),location)]),
    if(!widget.wanted)WorkspaceFact(label:_l(context,'Condition','অবস্থা'),value:_status(context,condition)),
    Text(_l(context,'Free sharing only. No fee, deposit or payment.','শুধু বিনামূল্যে ধার। কোনো ফি, জামানত বা অর্থ প্রদান নয়।')),
    const SizedBox(height:12),FilledButton(onPressed:busy?null:_save,child:busy?const CircularProgressIndicator():Text(_l(context,'Publish','প্রকাশ করুন'))),
    ])]),
  ])));
}
class _ItemPage extends StatefulWidget {
  final String id;
  const _ItemPage({required this.id});
  @override
  State<_ItemPage> createState()=>_ItemPageState();
}
class _ItemPageState extends State<_ItemPage> {
  bool busy=false;
  Future<void> _request(Map<String,dynamic> d)async {
    final account=FirebaseAuth.instance.currentUser?.uid;
    if(account==null||busy)return;
    final input=await _page<_BorrowInput>(context,_BorrowForm(maxDays:d['maxDays'] as int));
    if(input==null||!mounted)return;
    setState(()=>busy=true);
    try{if(!await StudentGate.authorize(context))return;await LendingStore.request(widget.id,input.days,input.reason,d,account);if(mounted)_notice(context,'Request sent. Check My activity.','আবেদন পাঠানো হয়েছে। আমার কার্যক্রম দেখুন।');} on PreviousOperationCommitted {if(mounted&&FirebaseAuth.instance.currentUser?.uid==account)_notice(context,'A previous request was confirmed. Review My activity before retrying.','আগের আবেদন নিশ্চিত হয়েছে। আবার চেষ্টা করার আগে আমার কার্যক্রম দেখুন।');}catch(_){if(mounted)_notice(context,'Request blocked. Item may be reserved, verification expired, or you already have an open request/loan.','আবেদন আটকে গেছে। পণ্য সংরক্ষিত, যাচাইয়ের মেয়াদ শেষ অথবা আপনার অসমাপ্ত আবেদন/ধার রয়েছে।');}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _toggle(bool available,Map<String,dynamic> shown)async {
    final expectedUid=FirebaseAuth.instance.currentUser?.uid;
    if(expectedUid==null||busy)return;
    setState(()=>busy=true);
    try{if(available&&!await StudentGate.authorize(context))return;await LendingStore.setAvailability(widget.id,available,expectedUid,shown);}catch(_){if(mounted)_notice(context,'Unable to change availability.','উপলভ্যতা পরিবর্তন করা যায়নি।');}finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Lending item','ধার দেওয়ার পণ্য')),actions:[SafetyActions(kind:'lend_item',target:widget.id),const AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:LendingStore.items.doc(widget.id).snapshots(includeMetadataChanges:true),builder:(c,s){
    if(s.hasError)return _error(c);if(!s.hasData)return _loading();final d=s.data!.data();if(d==null)return _empty(c);
    if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return CachedTransactionView(title:_l(c,'Lending item','ধার দেওয়ার পণ্য'),pending:s.data!.metadata.hasPendingWrites,onRetry:()=>setState((){}));
    final mine=d['ownerId']==FirebaseAuth.instance.currentUser?.uid;final available=_displayStatus(d)=='available';final url=d['imageUrl'] as String? ?? '';
    return ListView(padding:const EdgeInsets.all(20),children:[
      if(url.isNotEmpty)Center(child:ItemPhoto(url:url,size:220,fit:BoxFit.contain)),
      const SizedBox(height:12),Text(d['title'] as String,style:Theme.of(c).textTheme.headlineSmall),Text(_l(c,'Free to borrow','বিনামূল্যে ধার'),style:TextStyle(color:Theme.of(c).colorScheme.primary)),const SizedBox(height:12),Text(d['description'] as String),
      const SizedBox(height:12),Text('${_l(c,'Maximum duration','সর্বোচ্চ সময়')}: ${_days(c,d['maxDays'] as int)}'),Text('${_l(c,'Condition','অবস্থা')}: ${_status(c,d['condition'] as String)}'),Text('${_l(c,'Pickup location','সংগ্রহের স্থান')}: ${d['location']}'),Text(_status(c,_displayStatus(d))),
      const SizedBox(height:12),OutlinedButton(onPressed:()=>_page(c,_RatingsPage(userId:d['ownerId'] as String)),child:Text(_l(c,'Lender ratings','ধারদাতার মূল্যায়ন'))),
      OutlinedButton.icon(onPressed:()=>_page(c,PublicProfileScreen(userId:d['ownerId'] as String)),icon:const Icon(Icons.badge_outlined),label:Text(_l(c,'View lender profile','ধারদাতার প্রোফাইল দেখুন'))),
      if(mine&&d['activeLoanId']=='')FilledButton(onPressed:busy?null:()=>_toggle(d['available']!=true,d),child:Text(d['available']==true?_l(c,'Make unavailable','অনুপলভ্য করুন'):_l(c,'Make available','উপলভ্য করুন'))),
      if(!mine&&available)FilledButton(onPressed:busy?null:()=>_request(d),child:Text(_l(c,'Request to borrow','ধার নেওয়ার আবেদন'))),
      if(busy)const LinearProgressIndicator(),
    ]);
  }));
}
class _BorrowInput {final int days;final String reason;const _BorrowInput(this.days,this.reason);}
class _BorrowForm extends StatefulWidget {final int maxDays;const _BorrowForm({required this.maxDays});@override State<_BorrowForm> createState()=>_BorrowFormState();}
class _BorrowFormState extends State<_BorrowForm> {
  int days=1;final reason=TextEditingController();
  @override void dispose(){reason.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Borrow request','ধার নেওয়ার আবেদন')),actions:const [AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(20),children:[
    DropdownButtonFormField<int>(initialValue:days,decoration:InputDecoration(labelText:_l(context,'Duration','সময়সীমা')),items:List.generate(widget.maxDays,(i)=>DropdownMenuItem(value:i+1,child:Text(_days(context,i+1)))),onChanged:(v)=>setState(()=>days=v!)),
    const SizedBox(height:12),TextField(controller:reason,maxLength:500,maxLines:4,decoration:InputDecoration(labelText:_l(context,'Why do you need this item?','কী প্রয়োজনে পণ্যটি ধার নিচ্ছেন?'))),
    const SizedBox(height:12),Text(_l(context,'Return on time. No payment is required.','সময়সীমার মধ্যে ফেরত দিন। কোনো অর্থ প্রদান প্রয়োজন নেই।')),
    const SizedBox(height:12),FilledButton(onPressed:(){if(reason.text.trim().isEmpty){_notice(context,'Enter a reason.','প্রয়োজনের কারণ লিখুন।');return;}Navigator.pop(context,_BorrowInput(days,reason.text.trim()));},child:Text(_l(context,'Continue','এগিয়ে যান'))),
  ]));
}
class _WantedCard extends StatelessWidget {
  final LendingDoc doc;const _WantedCard({required this.doc});
  @override Widget build(BuildContext context){final d=doc.data();final mine=d['ownerId']==FirebaseAuth.instance.currentUser?.uid;return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(d['title'] as String,style:Theme.of(context).textTheme.titleMedium),Text(d['description'] as String),Text('${_l(context,'Needed for','প্রয়োজনীয় সময়')}: ${_days(context,d['days'] as int)}'),Text(d['open']==true?_l(context,'Open request','চলমান আবেদন'):_l(context,'Closed request','বন্ধ আবেদন')),
    Wrap(spacing:8,children:[TextButton(onPressed:()=>_page(context,_OffersPage(wantedId:doc.id)),child:Text(_l(context,'View offers','প্রস্তাব দেখুন'))),
      if(d['open']==true&&!mine)FilledButton(onPressed:()=>_page(context,_PostPage(wantedId:doc.id,initialTitle:d['title'] as String)),child:Text(_l(context,'Offer to lend','ধার দেওয়ার প্রস্তাব'))),
      if(d['open']==true&&mine)OutlinedButton(onPressed:()async{try{await LendingStore.closeWanted(doc.id,d['ownerId'] as String);}catch(_){if(context.mounted)_notice(context,'Unable to close request.','আবেদন বন্ধ করা যায়নি।');}},child:Text(_l(context,'Close request','আবেদন বন্ধ করুন'))),
    ]),
  ])));}
}
class _OffersPage extends StatelessWidget {final String wantedId;const _OffersPage({required this.wantedId});@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Lending offers','ধার দেওয়ার প্রস্তাব')),actions:const [AppPreferenceActions()]),body:CursorPageFeed(key:ValueKey('wanted-offers-$wantedId-${FirebaseAuth.instance.currentUser?.uid}'),uid:FirebaseAuth.instance.currentUser?.uid??'',query:LendingStore.items.where('wantedId',isEqualTo:wantedId),include:(_)=>true,buildRow:(c,d,confirmed)=>confirmed?_ItemCard(doc:d):ListTile(title:Text(_l(c,'Waiting for confirmed offer','নিশ্চিত প্রস্তাবের অপেক্ষায়'))),emptyEn:'No lending offers',emptyBn:'ধার দেওয়ার প্রস্তাব নেই'));}
class _ActivityPage extends StatefulWidget {final bool? lending; final bool initialHistory; final String? statusGroup; final bool lockRole; const _ActivityPage({this.lending,this.initialHistory=false,this.statusGroup,this.lockRole=false});@override State<_ActivityPage> createState()=>_ActivityPageState();}
class _ActivityPageState extends State<_ActivityPage> {
  late int role=widget.lending==true?1:0;late bool history=widget.initialHistory;Timer? timer;
  @override void initState(){super.initState();timer=Timer.periodic(const Duration(minutes:1),(_){if(mounted)setState((){});});}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context){final uid=FirebaseAuth.instance.currentUser?.uid;return Scaffold(appBar:AppBar(title:Text(widget.statusGroup=='requests'?_l(context,'Requests','আবেদন'):widget.statusGroup=='loans'?_l(context,'Active loans & returns','সক্রিয় ধার ও ফেরত'):widget.initialHistory&&widget.lockRole?_l(context,'History','ইতিহাস'):_l(context,'My lending activity','আমার ধার কার্যক্রম')),actions:const [AppPreferenceActions()]),body:uid==null?_empty(context):Column(children:[
    if(widget.lending!=false && !widget.lockRole) Padding(padding:const EdgeInsets.all(12),child:SegmentedButton<int>(segments:[if(widget.lending!=true) ButtonSegment(value:0,label:Text(_l(context,'Borrowing','ধার নিচ্ছি'))),if(widget.lending!=false) ButtonSegment(value:1,label:Text(_l(context,'Lending','ধার দিচ্ছি'))),if(widget.lending!=false) ButtonSegment(value:2,label:Text(_l(context,'My items','আমার পণ্য')))],selected:{role},onSelectionChanged:(v)=>setState(()=>role=v.first))),
    if(role!=2 && !widget.lockRole)SwitchListTile(title:Text(_l(context,'Show completed history','সম্পন্ন কার্যক্রমের ইতিহাস')),value:history,onChanged:(v)=>setState(()=>history=v)),
    Expanded(child:role==2?PagedQueryPanel(uid:uid,scope:'own-lending-items-$uid',query:LendingStore.items.where('ownerId',isEqualTo:uid),builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _loading();final docs=s.data!.docs;if(docs.isEmpty)return const Center(child:SingleChildScrollView(child:CampusEmptyState(titleEn:'No listed items here',titleBn:'এখানে তালিকাভুক্ত পণ্য নেই')));return ListView.builder(padding:const EdgeInsets.all(12),itemCount:docs.length,itemBuilder:(_,i)=>_ItemCard(doc:docs[i]));}):PagedQueryPanel(uid:uid,scope:'loan-activity-$uid-$role-$history-${widget.statusGroup}',query:LendingStore.loans.where(role==0?'borrowerId':'lenderId',isEqualTo:uid),builder:(c,s){
      if(s.hasError)return _error(c);if(!s.hasData)return _loading();final docs=s.data!.docs.where((e)=>widget.statusGroup=='requests'?['pending','accepted','handover'].contains(e.data()['status']):widget.statusGroup=='loans'?['borrowed','returning'].contains(e.data()['status']):history?!LendingStore.isOpen(e.data()):LendingStore.isOpen(e.data())).toList();
      docs.sort((a,b){final x=a.data()['updatedAt'];final y=b.data()['updatedAt'];return (y is Timestamp?y.toDate():DateTime(1970)).compareTo(x is Timestamp?x.toDate():DateTime(1970));});
      if(docs.isEmpty)return Center(child:SingleChildScrollView(child:CampusEmptyState(titleEn:widget.statusGroup=='requests'?'No requests here':widget.statusGroup=='loans'?'No active loans here':history?'No history here':'No activity here',titleBn:widget.statusGroup=='requests'?'এখানে কোনো আবেদন নেই':widget.statusGroup=='loans'?'এখানে সক্রিয় ধার নেই':history?'এখানে ইতিহাস নেই':'এখানে কার্যক্রম নেই',icon:widget.statusGroup=='requests'?Icons.assignment_outlined:widget.statusGroup=='loans'?Icons.swap_horiz_rounded:Icons.history_rounded)));return ListView.builder(padding:const EdgeInsets.all(12),itemCount:docs.length,itemBuilder:(c,i){final doc=docs[i];final d=doc.data();final overdue=LendingStore.overdue(d,DateTime.now());return Card(child:ListTile(title:Text(d['title'] as String),subtitle:Text(overdue?_status(c,'overdue'):_status(c,d['status'] as String),style:overdue?TextStyle(color:Theme.of(c).colorScheme.error):null),trailing:const Icon(Icons.chevron_right),onTap:()=>_page(c,_LoanPage(id:doc.id))));});
    })),
  ]));}
}
class _LoanPage extends StatefulWidget {final String id;const _LoanPage({required this.id});@override State<_LoanPage> createState()=>_LoanPageState();}
class _LoanPageState extends State<_LoanPage> {
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _detailStream=LendingStore.loans.doc(widget.id).snapshots(includeMetadataChanges:true);
  void _retryDetails()=>setState(()=>_detailStream=LendingStore.loans.doc(widget.id).snapshots(includeMetadataChanges:true));
  bool busy=false;Timer? timer;
  @override void initState(){super.initState();timer=Timer.periodic(const Duration(minutes:1),(_){if(mounted)setState((){});});}
  @override void dispose(){timer?.cancel();super.dispose();}
  Future<void> _perform(Future<void> Function() action,{bool verify=false})async {
    if(busy)return;setState(()=>busy=true);
    try{if(verify&&!await StudentGate.authorize(context))return;await action();if(mounted)_notice(context,'Updated successfully.','সফলভাবে হালনাগাদ হয়েছে।');}catch(_){if(mounted)_notice(context,'Action blocked. Check the code, current status and connection.','কাজটি আটকে গেছে। কোড, বর্তমান অবস্থা ও সংযোগ যাচাই করুন।');}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _confirmAction(Map<String,dynamic> d,String status,String en,String bn,{bool verify=false})async {
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(_l(c,en,bn)),content:Text(_l(c,'Confirm only if this action reflects what actually happened.','বাস্তবে যা ঘটেছে শুধু সেটিই নিশ্চিত করুন।')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(_l(c,'Cancel','বাতিল'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(_l(c,'Confirm','নিশ্চিত করুন')))]));
    if(yes==true&&mounted)await _perform(()=>LendingStore.transition(widget.id,d,status),verify:verify);
  }
  Future<void> _enterCode(Map<String,dynamic> d,String stage)async {
    final pin=await _page<String>(context,_CodeEntryPage(loanId:widget.id,stage:stage));
    if(pin==null||!mounted)return;
    await _perform(()=>LendingStore.transition(widget.id,d,stage=='handover'?'borrowed':'returned',confirmation:pin));
  }
  Future<void> _askExtension(Map<String,dynamic> d)async {
    final old=d['days'] as int;final max=d['maxDays'] as int;
    final selected=await showDialog<int>(context:context,builder:(c)=>SimpleDialog(title:Text(_l(c,'Select new total duration','নতুন মোট সময় নির্বাচন করুন')),children:[for(int i=old+1;i<=max;i++)SimpleDialogOption(onPressed:()=>Navigator.pop(c,i),child:Text(_days(c,i)))]));
    if(selected!=null&&mounted)await _perform(()=>LendingStore.extend(widget.id,selected,d));
  }
  Future<void> _review(Map<String,dynamic> d)async {
    final review=await _page<_ReviewInput>(context,const _ReviewPage());
    if(review!=null&&mounted)await _perform(()=>LendingStore.rate(widget.id,d,review.rating,review.comment));
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Loan details','ধারের বিস্তারিত')),actions:[SafetyActions(kind:'loan',target:widget.id),const AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_detailStream,builder:(c,s){
    if(s.hasError)return FeedLoadError(onRetry:_retryDetails);if(!s.hasData||s.connectionState!=ConnectionState.active)return const FeedSkeleton();final d=s.data!.data();if(d==null)return _empty(c);
    final uid=FirebaseAuth.instance.currentUser?.uid;final lender=d['lenderId']==uid;final borrower=d['borrowerId']==uid;if(uid==null||(!lender&&!borrower))return _error(c);
    if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return CachedTransactionView(title:_l(c,'Loan details','ধারের বিস্তারিত'),pending:s.data!.metadata.hasPendingWrites,onRetry:_retryDetails);
    final status=d['status'] as String;final due=LendingStore.due(d);final overdue=LendingStore.overdue(d,DateTime.now());final pendingExtension=d['requestedDays'] as int;
    Widget action(String en,String bn,VoidCallback callback,{bool primary=true})=>Padding(padding:const EdgeInsets.only(bottom:8),child:primary?FilledButton(onPressed:busy?null:callback,child:Text(_l(c,en,bn))):OutlinedButton(onPressed:busy?null:callback,child:Text(_l(c,en,bn))));
    return ListView(padding:const EdgeInsets.all(20),children:[
      WorkspaceSection(title:d['title'] as String,icon:Icons.inventory_2_outlined,children:[
        WorkspaceFact(label:_l(c,'Your role','আপনার ভূমিকা'),value:lender?_l(c,'Lender','ধারদাতা'):_l(c,'Borrower','ধারগ্রহীতা')),
        WorkspaceFact(label:_l(c,'Agreed duration','সম্মত সময়'),value:_days(c,d['days'] as int)),
        WorkspaceFact(label:_l(c,'Reason','কারণ'),value:'${d['reason']}'),
        if(due!=null)WorkspaceFact(label:_l(c,'Return by','ফেরতের শেষ সময়'),value:'${MaterialLocalizations.of(c).formatFullDate(due)} ${MaterialLocalizations.of(c).formatTimeOfDay(TimeOfDay.fromDateTime(due))}'),
      ]),
      WorkspaceProgress(status:status,statusLabel:_status(c,status),steps:const [
        ('pending',('Request submitted','আবেদন জমা')),('accepted',('Request accepted','আবেদন গৃহীত')),('handover',('Handover confirmation','হস্তান্তর নিশ্চয়ন')),('borrowed',('In use','ব্যবহার চলছে')),('returning',('Return confirmation','ফেরত নিশ্চয়ন')),('returned',('Returned','ফেরত সম্পন্ন')),
      ],next:switch(status){
        'pending'=>lender?_l(c,'Next: review the request.','পরবর্তী কাজ: আবেদন যাচাই করুন।'):_l(c,'Next: wait for the lender.','পরবর্তী কাজ: ধারদাতার সিদ্ধান্তের অপেক্ষা করুন।'),
        'accepted'=>_l(c,'Next: arrange an actual campus handover.','পরবর্তী কাজ: ক্যাম্পাসে বাস্তব হস্তান্তর ঠিক করুন।'),
        'handover'=>lender?_l(c,'Next: share the code only with the borrower.','পরবর্তী কাজ: শুধু ধারগ্রহীতাকে কোড দিন।'):_l(c,'Next: confirm after receiving the item.','পরবর্তী কাজ: পণ্য হাতে পাওয়ার পর নিশ্চিত করুন।'),
        'borrowed'=>_l(c,'Next: return within the agreed duration.','পরবর্তী কাজ: সম্মত সময়ের মধ্যে ফেরত দিন।'),
        'returning'=>lender?_l(c,'Next: verify after receiving the returned item.','পরবর্তী কাজ: ফেরত পেয়ে কোড যাচাই করুন।'):_l(c,'Next: share the return code after handing back the item.','পরবর্তী কাজ: পণ্য ফেরত দিয়ে কোড দিন।'),
        _=>null,
      }),
      if(overdue)Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(_l(c,'Overdue: return the item as soon as possible. New borrowing remains blocked until confirmed return.','ফেরতের সময় পেরিয়েছে: দ্রুত পণ্য ফেরত দিন। ফেরত নিশ্চিত না হওয়া পর্যন্ত নতুন ধার বন্ধ থাকবে।'),style:TextStyle(color:Theme.of(c).colorScheme.error)))),
      if(due!=null&&LendingStore.isOpen(d)&&!overdue&&due.difference(DateTime.now()).inHours<24)Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(_l(c,'Reminder: return is due within 24 hours.','স্মরণিকা: ২৪ ঘণ্টার মধ্যে ফেরত দিতে হবে।')))),
      const SizedBox(height:12),
      action('View item','পণ্য দেখুন',()=>_page(c,_ItemPage(id:d['itemId'] as String)),primary:false),
      action('Messages','বার্তা',()=>_page(c,_LoanChatPage(id:widget.id)),primary:false),
      action('Other student’s profile','অপর শিক্ষার্থীর প্রোফাইল',()=>_page(c,PublicProfileScreen(userId:(lender?d['borrowerId']:d['lenderId']) as String)),primary:false),
      action('Other student’s ratings','অপর শিক্ষার্থীর মূল্যায়ন',()=>_page(c,_RatingsPage(userId:(lender?d['borrowerId']:d['lenderId']) as String)),primary:false),
      const SizedBox(height:8),
      if(status=='pending'&&lender)action('Accept request','আবেদন গ্রহণ',()=>_confirmAction(d,'accepted','Accept this request?','আবেদন গ্রহণ করবেন?',verify:true)),
      if(['pending','accepted'].contains(status)&&lender)action('Reject request','আবেদন প্রত্যাখ্যান',()=>_confirmAction(d,'rejected','Reject this request?','আবেদন প্রত্যাখ্যান করবেন?'),primary:false),
      if(['pending','accepted'].contains(status)&&borrower)action('Cancel request','আবেদন বাতিল',()=>_confirmAction(d,'cancelled','Cancel this request?','আবেদন বাতিল করবেন?'),primary:false),
      if(status=='accepted'&&lender)action('Confirm handover and generate code','হস্তান্তর নিশ্চিত করে কোড তৈরি',()=>_confirmAction(d,'handover','Have you handed over the item?','পণ্যটি হস্তান্তর করেছেন?')),
      if(status=='handover'&&lender)...[_CodePanel(loanId:widget.id,stage:'handover'),action('Generate a new code','নতুন কোড তৈরি',()=>_perform(()=>LendingStore.regenerateCode(widget.id,'handover',uid)),primary:false)],
      if(status=='handover'&&borrower)action('Confirm receipt with QR / PIN','কিউআর / পিন দিয়ে পণ্য গ্রহণ নিশ্চিত',()=>_enterCode(d,'handover')),
      if(status=='borrowed'&&borrower&&pendingExtension==0&&!overdue&&(d['days'] as int)<(d['maxDays'] as int))action('Request more time','অতিরিক্ত সময়ের আবেদন',()=>_askExtension(d),primary:false),
      if(status=='borrowed'&&pendingExtension>0)...[Text('${_l(c,'Requested total duration','আবেদনকৃত মোট সময়')}: ${_days(c,pendingExtension)}'),if(lender)...[if(!overdue)action('Approve extension','সময় বৃদ্ধি অনুমোদন',()=>_perform(()=>LendingStore.decideExtension(widget.id,d,true))),action('Decline extension','সময় বৃদ্ধি প্রত্যাখ্যান',()=>_perform(()=>LendingStore.decideExtension(widget.id,d,false)),primary:false)]],
      if(status=='borrowed'&&borrower)action('Confirm return handover','ফেরতের হস্তান্তর নিশ্চিত',()=>_confirmAction(d,'returning','Have you handed the item back?','পণ্যটি ফেরত দিয়েছেন?')),
      if(status=='returning'&&borrower)...[_CodePanel(loanId:widget.id,stage:'return'),action('Generate a new code','নতুন কোড তৈরি',()=>_perform(()=>LendingStore.regenerateCode(widget.id,'return',uid)),primary:false)],
      if(status=='returning'&&lender)action('Confirm return with QR / PIN','কিউআর / পিন দিয়ে ফেরত নিশ্চিত',()=>_enterCode(d,'return')),
      if(status=='returned')StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:LendingStore.reviews.doc('${widget.id}_$uid').snapshots(),builder:(c,r){if(r.hasError)return _error(c);if(!r.hasData)return _loading();return r.data!.exists?Text(_l(c,'Your review has been submitted.','আপনার মূল্যায়ন জমা হয়েছে।')):action('Rate this experience','এই অভিজ্ঞতার মূল্যায়ন',()=>_review(d));}),
      if(busy)const LinearProgressIndicator(),
    ]);
  }));
}
class _CodePanel extends StatelessWidget {final String loanId,stage;const _CodePanel({required this.loanId,required this.stage});@override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:LendingStore.code(loanId,stage).snapshots(),builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _loading();final code=s.data!.data()?['code'];if(code is! String)return _empty(c);return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
  Text(_l(c,'Show this only to the other student after physical handover.','বাস্তবে হস্তান্তরের পর শুধু অপর শিক্ষার্থীকে দেখান।')),const SizedBox(height:12),
  Center(child:QrImageView(data:'wastealth:$loanId:$stage:$code',size:200,backgroundColor:Colors.white)),const SizedBox(height:12),SelectableText(code,style:Theme.of(c).textTheme.titleLarge),
  Text(_l(c,'One-time confirmation code for this stage.','এই ধাপের একবারের নিশ্চিতকরণ কোড।')),
])));});}
class _CodeEntryPage extends StatefulWidget {final String loanId,stage;const _CodeEntryPage({required this.loanId,required this.stage});@override State<_CodeEntryPage> createState()=>_CodeEntryPageState();}
class _CodeEntryPageState extends State<_CodeEntryPage> {
  final pin = TextEditingController();
  bool scanning = false;

  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    if (scanning) return;
    FocusScope.of(context).unfocus();
    setState(() => scanning = true);
    try {
      final scanned = await _page<String>(context, _ScannerPage(
        loanId: widget.loanId, stage: widget.stage,
      ));
      if (!mounted) return;
      if (scanned != null) pin.text = scanned;
    } catch (_) {
      if (!mounted) return;
      _notice(context, 'Could not open scanner (QR_ROUTE_FAILED). Try again or enter the PIN.',
          'স্ক্যানার খোলা যায়নি (QR_ROUTE_FAILED)। আবার চেষ্টা করুন অথবা পিন লিখুন।');
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Verify handover','হস্তান্তর যাচাই')),actions:const [AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(20),children:[
    Text(_l(context,'Confirm only after physically receiving the item.','বাস্তবে পণ্য গ্রহণের পরই নিশ্চিত করুন।')),Text(_l(context,'Up to 5 PIN attempts per 15-minute window, including wrong PINs.','ভুল পিনসহ ১৫ মিনিটের নির্ধারিত সময়ে সর্বোচ্চ ৫ বার চেষ্টা।')),const SizedBox(height:12),
    TextField(controller:pin,keyboardType:TextInputType.number,maxLength:12,inputFormatters:[FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]'))],decoration:InputDecoration(labelText:_l(context,'12-digit PIN','১২ সংখ্যার পিন'))),
    OutlinedButton.icon(onPressed:scanning?null:_scan,icon:const Icon(Icons.qr_code_scanner),label:Text(_l(context,'Scan QR code','কিউআর কোড স্ক্যান করুন'))),
    FilledButton(onPressed:(){final value=_ascii(pin.text.trim());if(!RegExp(r'^[0-9]{12}$').hasMatch(value)){_notice(context,'Enter the full PIN.','সম্পূর্ণ পিন লিখুন।');return;}Navigator.pop(context,value);},child:Text(_l(context,'Confirm receipt','গ্রহণ নিশ্চিত করুন'))),
  ]));}

class _ScannerPage extends StatefulWidget {
  final String loanId, stage;
  const _ScannerPage({required this.loanId, required this.stage});
  @override State<_ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<_ScannerPage> {
  Animation<double>? _routeAnimation;
  bool _ready = false;
  bool _completed = false;
  bool _wrongCode = false;
  String? _detectError;

  // Mount the plugin only after the scanner route is fully visible.
  // The plugin owns its controller and camera lifecycle; never start twice.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (identical(animation, _routeAnimation) && _ready) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _routeAnimation = animation;
    _ready = animation == null || animation.status == AnimationStatus.completed;
    if (!_ready) animation?.addStatusListener(_onRouteStatus);
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted || _ready) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_completed || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final prefix = 'wastealth:${widget.loanId}:${widget.stage}:';
    var sawCode = false;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      sawCode = true;
      if (!raw.startsWith(prefix)) continue;
      final value = raw.substring(prefix.length);
      if (!RegExp(r'^[0-9]{12}$').hasMatch(value)) continue;
      _completed = true;
      Navigator.pop(context, value);
      return;
    }
    if (sawCode && !_wrongCode) setState(() => _wrongCode = true);
  }

  Widget _loadingCamera(BuildContext c) => Center(child: Padding(
    padding: const EdgeInsets.all(20),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const CircularProgressIndicator(),
      const SizedBox(height: 16),
      Text(_l(c, 'Starting camera…', 'ক্যামেরা চালু হচ্ছে…')),
      const SizedBox(height: 8),
      Text(_l(c, 'If the camera stays here, go back and open the scanner again.',
          'ক্যামেরা চালু না হলে ফিরে গিয়ে আবার স্ক্যানার খুলুন।'), textAlign: TextAlign.center),
    ]),
  ));

  Widget _cameraError(BuildContext c, String code) => Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.no_photography_outlined, size: 48, color: Theme.of(c).colorScheme.error),
      const SizedBox(height: 12),
      Text(_l(c, 'Camera could not start or scan.', 'ক্যামেরা চালু বা স্ক্যান করা যায়নি।'), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      ExpansionTile(title: Text(_l(c, 'Error details', 'ত্রুটির বিবরণ')), children: [SelectableText('QR_SCANNER: $code')]),
      const SizedBox(height: 12),
      Text(_l(c, 'Check camera access, close other camera apps, then go back and reopen the scanner. You can also enter the PIN.',
          'ক্যামেরার অনুমতি যাচাই করুন, অন্য ক্যামেরা অ্যাপ বন্ধ করুন, তারপর ফিরে গিয়ে আবার স্ক্যানার খুলুন। পিনও লিখতে পারবেন।'), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: () => Navigator.pop(c), child: Text(_l(c, 'Back to PIN', 'পিনে ফিরে যান'))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_l(context, 'Scan confirmation code', 'নিশ্চিতকরণ কোড স্ক্যান'))),
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Text(_l(context,
        'Scan the correct code for this loan, or go back to enter the PIN.',
        'এই ধারের সঠিক কোড স্ক্যান করুন, অথবা ফিরে গিয়ে পিন লিখুন।'))),
      Expanded(child: !_ready ? _loadingCamera(context) : _detectError != null
        ? _cameraError(context, _detectError!) : MobileScanner(
          useAppLifecycleState: true,
          tapToFocus: true,
          placeholderBuilder: _loadingCamera,
          errorBuilder: (c, error) => _cameraError(c, error.errorCode.name),
          onDetect: _onDetect,
          onDetectError: (error, stackTrace) {
            if (!mounted || _completed || _detectError != null) return;
            setState(() => _detectError = error is MobileScannerException
              ? error.errorCode.name : 'DETECTION_FAILED');
          },
        )),
      if (_wrongCode) Padding(padding: const EdgeInsets.all(12), child: Text(_l(context,
        'This is not the QR code for this loan and stage.', 'এটি এই ধার ও ধাপের সঠিক কিউআর কোড নয়।'))),
      TextButton(onPressed: () => Navigator.pop(context), child: Text(_l(context, 'Enter PIN instead', 'পিন লিখুন'))),
    ])),
  );
}
class _ReviewInput {final int rating;final String comment;const _ReviewInput(this.rating,this.comment);}
class _ReviewPage extends StatefulWidget {const _ReviewPage();@override State<_ReviewPage> createState()=>_ReviewPageState();}
class _ReviewPageState extends State<_ReviewPage> {int rating=5;final comment=TextEditingController();@override void dispose(){comment.dispose();super.dispose();}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Leave a review','মূল্যায়ন দিন')),actions:const [AppPreferenceActions()]),body:ListView(padding:const EdgeInsets.all(20),children:[
  Text(_l(context,'Rate your experience. Reviews are visible to signed-in students; do not include personal information.','অভিজ্ঞতার মূল্যায়ন করুন। লগইন করা শিক্ষার্থীরা মূল্যায়ন দেখতে পাবেন; ব্যক্তিগত তথ্য লিখবেন না।')),
  Wrap(children:[for(int i=1;i<=5;i++)IconButton(tooltip:_number(context,i),onPressed:()=>setState(()=>rating=i),icon:Icon(i<=rating?Icons.star:Icons.star_border,color:Theme.of(context).colorScheme.primary))]),
  TextField(controller:comment,maxLength:500,maxLines:4,decoration:InputDecoration(labelText:_l(context,'Optional comment','ঐচ্ছিক মন্তব্য'))),FilledButton(onPressed:()=>Navigator.pop(context,_ReviewInput(rating,comment.text.trim())),child:Text(_l(context,'Submit review','মূল্যায়ন জমা দিন'))),
]));}
class _RatingsPage extends StatelessWidget {
  final String userId;
  const _RatingsPage({required this.userId});
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(_l(context,'Lending ratings','ধার কার্যক্রমের মূল্যায়ন')),actions:const [AppPreferenceActions()]),
    body:CataloguePages(query:LendingStore.reviews.where('reviewedId',isEqualTo:userId),
      scope:'lending-ratings-$userId',loading:_loading,builder:(c,docs){
        if(docs.isEmpty)return _empty(c);
        final average=docs.fold<int>(0,(total,d)=>total+(d.data()['rating'] as int))/docs.length;
        return ListView.builder(padding:const EdgeInsets.all(16),itemCount:docs.length+1,itemBuilder:(c,i){
          if(i==0)return Text('${_l(c,'Average of shown ratings','দেখানো রিভিউয়ের গড়')}: ${_number(c,double.parse(average.toStringAsFixed(1)))} / ${_number(c,5)}',style:Theme.of(c).textTheme.titleLarge);
          final doc=docs[i-1];
          return Card(child:ListTile(leading:Icon(Icons.star,color:Theme.of(c).colorScheme.primary),title:Text('${_number(c,doc.data()['rating'] as int)} / ${_number(c,5)}'),subtitle:Text(doc.data()['comment'] as String)));
        });
      }));
}
class _LoanChatPage extends StatefulWidget {final String id;const _LoanChatPage({required this.id});@override State<_LoanChatPage> createState()=>_LoanChatPageState();}
class _LoanChatPageState extends State<_LoanChatPage>{final message=TextEditingController();final sendGuard=MessageSendGuard();late final String? _routeUid;StreamSubscription<User?>? _authChanges;bool busy=false;@override void initState(){super.initState();_routeUid=FirebaseAuth.instance.currentUser?.uid;_authChanges=FirebaseAuth.instance.authStateChanges().listen((_){if(mounted)setState((){});});}@override void dispose(){_authChanges?.cancel();message.dispose();super.dispose();}
  CollectionReference<Map<String,dynamic>> get messages=>LendingStore.loans.doc(widget.id).collection('messages');
  late final _messageStream=messages.orderBy('createdAt',descending:true).limit(100).snapshots(includeMetadataChanges:true);
  Future<void> _send() async {
    final text = message.text.trim(), uid = FirebaseAuth.instance.currentUser?.uid;
    if (text.isEmpty || text.length > 2000 || busy || uid == null || uid != _routeUid || !sendGuard.tryStart()) return;
    setState(() => busy = true);
    try {
      await PendingOperation.run<void>(project: FirebaseFirestore.instance.app.options.projectId,
        uid: uid, scope: ['loan-chat', widget.id], newId: () => messages.doc().id,
        submit: (id) async {
          final ref = messages.doc(id);
          final matched = await OnlineMutation.runResult<bool>(uid, (tx) async {
            final loan = await tx.get(LendingStore.loans.doc(widget.id));
            if (!loan.exists || FirebaseAuth.instance.currentUser?.uid != uid) throw StateError('Loan unavailable');
            final already = (await tx.get(ref)).data();
            if (already != null) {
              return PendingOperation.matchesExisting(already, {'senderId': uid}, {'text': text});
            }
            tx.set(ref, {'senderId':uid,'text':text,'createdAt':LendingStore.now});
            ChatWriteQuota.attach(tx,FirebaseFirestore.instance,uid,'loan',widget.id,ref.id);
            return true;
          });
          if (!matched) throw const PreviousOperationCommitted();
        });
      if (mounted && FirebaseAuth.instance.currentUser?.uid == uid && message.text.trim() == text) message.clear();
    } on PreviousOperationCommitted {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == uid) _notice(context,'The previous message was sent. Review it before sending again.','আগের বার্তা পাঠানো হয়েছিল। দেখে আবার পাঠান।');
    } catch (_) {
      if (mounted) _notice(context,'Unable to send message.','বার্তা পাঠানো যায়নি।');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> _markLoanRead(LendingDoc record) async {
    final uid=_routeUid;final stamp=record.data()['createdAt'];
    if(uid==null||stamp is! Timestamp||busy||FirebaseAuth.instance.currentUser?.uid!=uid)return;
    setState(()=>busy=true);
    try{await OnlineMutation.run(uid,(tx)async{
      final ref=LendingStore.loans.doc(widget.id).collection('read_state').doc(uid);
      final old=(await tx.get(ref)).data()?['readAt'];
      if(old is! Timestamp||old.compareTo(stamp)<0){tx.set(ref,{'messageId':record.id,'readAt':stamp});}
    });if(mounted&&FirebaseAuth.instance.currentUser?.uid==uid)_notice(context,'Read status confirmed.','পঠিত অবস্থা নিশ্চিত হয়েছে।');}
    catch(_){if(mounted)_notice(context,'Unable to confirm read status.','পঠিত অবস্থা নিশ্চিত করা যায়নি।');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_l(context,'Loan messages','ধার সম্পর্কিত বার্তা')),actions:[SafetyActions(kind:'loan',target:widget.id),const AppPreferenceActions()]),body:(_routeUid==null||FirebaseAuth.instance.currentUser?.uid!=_routeUid)?Center(child:Text(_l(context,'Access unavailable','প্রবেশাধিকার নেই'))):SafeArea(child:Column(children:[Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_messageStream,builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _loading();if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return Center(child:Text(_l(c,'Waiting for messages…','বার্তার অপেক্ষায়…')));final docs=s.data!.docs;if(docs.isEmpty)return _empty(c);return Column(children:[TextButton.icon(onPressed:busy?null:()=>_markLoanRead(docs.first),icon:const Icon(Icons.done_all),label:Text(_l(c,'Mark loaded messages read','লোড হওয়া বার্তা পঠিত করুন'))),Expanded(child:PagedMessageHistory(uid:_routeUid,messages:messages,head:docs,buildMessage:(c,record){final d=record.data();final mine=d['senderId']==_routeUid;return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Text('${d['text']}'))));}))]);})),Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:message,maxLength:2000,maxLines:2,enabled:!busy,decoration:InputDecoration(labelText:_l(context,'Write a message','বার্তা লিখুন'),counterText:''))),IconButton(tooltip:_l(context,'Send','পাঠান'),onPressed:busy?null:_send,icon:const Icon(Icons.send))]))])));
}

/// Open a matched lending listing without changing the existing flow.
class LendingItemDetails extends StatelessWidget {
  final String id;
  const LendingItemDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_ItemPage(id:id);
}

class LendingTransactionDetails extends StatelessWidget {
  final String id;
  const LendingTransactionDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_LoanPage(id:id);
}

class LendingConversationDetails extends StatelessWidget {
  final String id;
  const LendingConversationDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_LoanChatPage(id:id);
}

/// Role-specific entry using the original lending forms and transaction pages.
class LendingSpaceScreen extends StatelessWidget {
  const LendingSpaceScreen({super.key, required this.lending, this.initialTab = 0});
  final bool lending;
  final int initialTab;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(lending ? _l(context,'Lend','ধার দিন') : _l(context,'Borrow','ধার নিন'))),
    body: LendingMarketplace(lending: lending, initialTab: initialTab),
  );
}

/// Direct, role-specific routes; use exactly the original write and read logic.
class LendingCreatePage extends StatelessWidget {
  const LendingCreatePage({super.key, required this.wanted});
  final bool wanted;
  @override Widget build(BuildContext context) => _PostPage(wanted: wanted);
}
class LendingPersonalActivity extends StatelessWidget {
  const LendingPersonalActivity({super.key, required this.lending, this.history=false, this.statusGroup});
  final bool lending, history;
  final String? statusGroup;
  @override Widget build(BuildContext context) => _ActivityPage(lending:lending, initialHistory:history, statusGroup:statusGroup,lockRole:true);
}
