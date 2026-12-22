import '../../core/release/pending_operation.dart';
import '../campus_tools/local_text_draft.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/cursor_page_feed.dart';
import '../../core/widgets/cursor_choice_page.dart';
import '../../core/widgets/item_photo.dart';
import '../safety/safety_screen.dart';
import '../communication/context_chat.dart';
import '../inventory/shared_inventory.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../lending/lending_store.dart';
import '../profile/public_profile_screen.dart';
import '../verification/student_verification.dart';
import 'swap_store.dart';

String _t(BuildContext c,String en,String bn)=>Localizations.localeOf(c).languageCode=='bn'?bn:en;
String _ascii(String s)=>s.replaceAllMapped(RegExp('[০-৯]'),(m)=>'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString());
Future<T?> _open<T>(BuildContext c,Widget page)=>Navigator.of(c).push<T>(MaterialPageRoute(builder:(_)=>page));
String _status(BuildContext c,String s)=>switch(s){'open'=>_t(c,'Available','বিনিময়ের জন্য প্রস্তুত'),'reserved'=>_t(c,'Reserved','সংরক্ষিত'),'swapped'=>_t(c,'Exchanged','বিনিময় হয়েছে'),'withdrawn'=>_t(c,'Withdrawn','সরানো হয়েছে'),'pending'=>_t(c,'Negotiating','আলোচনা চলছে'),'accepted'=>_t(c,'Accepted','গৃহীত'),'completed'=>_t(c,'Completed','সম্পন্ন'),'cancelled'=>_t(c,'Cancelled','বাতিল'),'rejected'=>_t(c,'Rejected','প্রত্যাখ্যাত'),_=>s};
Widget _error(BuildContext c)=>Padding(padding:const EdgeInsets.all(16),child:Text(_t(c,'Unable to load. Check connection and student verification.','লোড করা যায়নি। সংযোগ ও শিক্ষার্থী যাচাই পরীক্ষা করুন।')));
Widget _wait()=>const Center(child:CircularProgressIndicator());
void _notice(BuildContext c,bool ok)=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(ok?_t(c,'Updated successfully.','সফলভাবে হালনাগাদ হয়েছে।'):_t(c,'Action failed. The offer may have changed, or verification, PIN or connection may be invalid.','কাজটি সম্পন্ন হয়নি। অফার বদলে যেতে পারে অথবা যাচাই, পিন বা সংযোগে সমস্যা থাকতে পারে।'))));
Widget _field(BuildContext c,TextEditingController controller,String en,String bn,int max,{bool number=false,bool enabled=true})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:controller,enabled:enabled,maxLength:max,keyboardType:number?TextInputType.number:TextInputType.text,decoration:InputDecoration(labelText:_t(c,en,bn)),validator:(v){if(v==null||v.trim().isEmpty)return _t(c,'Required','প্রয়োজনীয়');if(number){final n=int.tryParse(_ascii(v.trim()));if(n==null||n<0||n>1000000)return _t(c,'Enter 0–1,000,000','০–১০,০০,০০০ লিখুন');}return null;}));

class SwapEntry extends StatelessWidget {
  const SwapEntry({super.key});
  @override Widget build(BuildContext context)=>ActionChip(avatar:const Icon(Icons.swap_horiz,size:18),label:Text(_t(context,'Swap Marketplace','পণ্য বিনিময়')),onPressed:()=>_open<void>(context,const SwapMarketplace()));
}
class SwapMarketplace extends StatefulWidget {
  final bool initialMine;
  const SwapMarketplace({super.key,this.initialMine=false});
  @override State<SwapMarketplace> createState()=>_SwapMarketplaceState();
}
class _SwapMarketplaceState extends State<SwapMarketplace>{
  late bool mine=widget.initialMine;
  String search='';
  @override Widget build(BuildContext context){
    final uid=FirebaseAuth.instance.currentUser?.uid;
    if(uid==null)return Scaffold(appBar:AppBar(title:Text(_t(context,'Swap Marketplace','পণ্য বিনিময়'))),body:_error(context));
    return Scaffold(appBar:AppBar(title:Text(_t(context,'Swap Marketplace','পণ্য বিনিময়')),actions:const[AppPreferenceActions()]),body:AdaptiveFeed(header:[
      Padding(padding:const EdgeInsets.all(12),child:Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(_t(context,'Exchange more. Spend less.','বিনিময় করুন, খরচ কমান।'),style:Theme.of(context).textTheme.titleLarge),
        Text(_t(context,'Exchange your own items, with optional agreed cash paid in person. No in-app payment or escrow.','নিজের পণ্য বিনিময় করুন। সম্মত অতিরিক্ত টাকা সরাসরি পরিশোধ করুন। অ্যাপ টাকা গ্রহণ বা জমা রাখে না।')),
        Wrap(spacing:8,children:[FilledButton.icon(onPressed:()=>_open<void>(context,const _Publish()),icon:const Icon(Icons.add),label:Text(_t(context,'Post item','পণ্য পোস্ট'))),OutlinedButton.icon(onPressed:()=>_open<void>(context,const _History()),icon:const Icon(Icons.history),label:Text(_t(context,'My offers','আমার অফার')))])
      ])))),
      SwitchListTile(value:mine,onChanged:(v)=>setState((){mine=v;}),title:Text(_t(context,'My swap listings','আমার বিনিময়ের পোস্ট'))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:TextField(onChanged:(v)=>setState(()=>search=v.trim().toLowerCase()),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:_t(context,'Search items','পণ্য খুঁজুন')))),
      ],content:CursorPageFeed(
        key: ValueKey('$uid:$mine'), uid: uid,
        query: mine?SwapStore.items.where('ownerId',isEqualTo:uid):SwapStore.items.where('status',isEqualTo:'open'),
        include: (d)=>'${d.data()['title']} ${d.data()['wanted']} ${d.data()['description']}'.toLowerCase().contains(search),
        emptyEn:'No matching items.',emptyBn:'মিল পাওয়া যায়নি।',emptyIcon:Icons.swap_horiz_rounded,
        buildRow:(c,d,confirmed)=>Card(child:ListTile(leading:_photo(d.data()),title:Text('${d.data()['title']}'),subtitle:Text('${_status(c,d.data()['status'] as String)} • ${d.data()['wanted']}'),trailing:const Icon(Icons.chevron_right),onTap:confirmed?()=>_open<void>(c,_Item(id:d.id)):null)),
      )));

  }
}
Widget _photo(Map<String,dynamic> d,{double size=52})=>ItemPhoto(url:d['imageUrl'],size:size,placeholder:Icons.swap_horiz,fit:size>100?BoxFit.contain:BoxFit.cover);
class _Publish extends StatefulWidget{
  const _Publish();
  @override State<_Publish> createState()=>_PublishState();
}
class _PublishState extends State<_Publish>{
  final form=GlobalKey<FormState>();
  final _draft=GlobalKey<LocalTextDraftCardState>();
  final title=TextEditingController(),description=TextEditingController(),wanted=TextEditingController(),condition=TextEditingController(),location=TextEditingController(),value=TextEditingController(text:'0');
  XFile? photo;bool busy=false;
  @override void dispose(){for(final c in [title,description,wanted,condition,location,value]){c.dispose();}super.dispose();}
  Future<void> submit()async{
    if(busy||!form.currentState!.validate())return;
    final account=FirebaseAuth.instance.currentUser?.uid;if(account==null)return;setState(()=>busy=true);
    try{if(!await StudentGate.authorize(context)||!mounted)return;
      final inventoryId=await SharedInventory.pick(context,'swap_items');
      if(inventoryId==null||!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;
      final data=<String,dynamic>{'title':title.text.trim(),'description':description.text.trim(),'wanted':wanted.text.trim(),'condition':condition.text.trim(),'location':location.text.trim(),'estimatedValue':int.parse(_ascii(value.text.trim()))};
      final selected=photo;data['imageUrl']=selected==null?'':await LendingStore.uploadPhoto(selected,account);
      if(!mounted||FirebaseAuth.instance.currentUser?.uid!=account)return;await SwapStore.publish(data,inventoryId);if(mounted){await _draft.currentState?.clearAfterPublish();}if(mounted){_notice(context,true);Navigator.pop(context);}
    } on PreviousOperationCommitted {if(mounted&&FirebaseAuth.instance.currentUser?.uid==account)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'An earlier post was confirmed. Review your swap items before posting again.','আগের পোস্ট নিশ্চিত হয়েছে। আবার পোস্টের আগে নিজের বিনিময়ের পণ্য দেখুন।'))));}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Post swap item','বিনিময়ের পণ্য পোস্ট')),actions:const[AppPreferenceActions()]),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[
    Text(_t(context,'Post only an item you own. Do not list the same item for sale, lending or giveaway elsewhere.','শুধু নিজের পণ্য পোস্ট করুন। একই পণ্য অন্য কোথাও বিক্রি, ধার বা উপহার হিসেবে পোস্ট করবেন না।')),
    LocalTextDraftCard(key:_draft,kind:'swap',title:title,description:description,busy:busy),
    WorkspaceForm(busy:busy,sections:[(('Item information','পণ্যের তথ্য'),Icons.description_outlined,[
    _field(context,title,'Item name','পণ্যের নাম',120,enabled:!busy),_field(context,description,'Description','বিবরণ',1500,enabled:!busy),
    ]), (('Exchange terms','বিনিময়ের শর্ত'),Icons.swap_horiz_rounded,[_field(context,wanted,'What do you want in exchange?','বিনিময়ে কী চান?',300,enabled:!busy),_field(context,condition,'Condition','অবস্থা',100,enabled:!busy),_field(context,location,'Public pickup point','জনসমাগমপূর্ণ সংগ্রহের স্থান',120,enabled:!busy),_field(context,value,'Estimated value (৳, optional zero)','আনুমানিক মূল্য (৳, না জানলে ০)',7,number:true,enabled:!busy),
    ]), (('Photo and publish','ছবি ও প্রকাশ'),Icons.photo_outlined,[
    WorkspaceReview(fields:[(('Item name','পণ্যের নাম'),title),(('Description','বিবরণ'),description),(('Wanted item','কাঙ্ক্ষিত পণ্য'),wanted),(('Condition','অবস্থা'),condition),(('Pickup point','সংগ্রহের স্থান'),location),(('Estimated value','আনুমানিক মূল্য'),value)]),
    OutlinedButton.icon(onPressed:busy?null:()async{try{final p=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:75,maxWidth:1200,maxHeight:1200);if(mounted&&p!=null)setState(()=>photo=p);}catch(_){if(context.mounted)_notice(context,false);}},icon:const Icon(Icons.photo),label:Text(photo==null?_t(context,'Optional item photo','ঐচ্ছিক পণ্যের ছবি'):_t(context,'Photo selected','ছবি নির্বাচন হয়েছে'))),
    if(photo!=null)SelectedItemPhoto(photo:photo!,onRemove:busy?null:()=>setState(()=>photo=null)),
    Text(_t(context,'Public item photo only. Never upload identity documents.','শুধু প্রকাশযোগ্য পণ্যের ছবি। পরিচয়পত্র আপলোড করবেন না।')),
    Text(_t(context,'Never upload identity documents as item photos.','পণ্যের ছবি হিসেবে পরিচয়পত্র আপলোড করবেন না।')),
    FilledButton(onPressed:busy?null:submit,child:Text(busy?_t(context,'Working…','কাজ চলছে…'):_t(context,'Publish','প্রকাশ করুন')))
    ])]),
  ])));
}
class _Item extends StatefulWidget{
  final String id;const _Item({required this.id});
  @override State<_Item> createState()=>_ItemState();
}
class _ItemState extends State<_Item>{
  bool busy=false;
  Future<void> withdraw()async{setState(()=>busy=true);try{await SwapStore.withdraw(widget.id);if(mounted)_notice(context,true);}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Swap item','বিনিময়ের পণ্য')),actions:[SafetyActions(kind:'swap_item',target:widget.id),const AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:SwapStore.items.doc(widget.id).snapshots(),builder:(c,s){
    if(s.hasError)return _error(c);if(!s.hasData)return _wait();final d=s.data!.data();if(d==null)return _error(c);
    final owner=d['ownerId']==SwapStore.uid;
    return ListView(padding:const EdgeInsets.all(16),children:[Center(child:_photo(d,size:200)),Text('${d['title']}',style:Theme.of(c).textTheme.headlineSmall),Text(_status(c,d['status'] as String)),Text('${d['description']}'),const Divider(),Text('${_t(c,'Wanted','বিনিময়ে প্রয়োজন')}: ${d['wanted']}'),Text('${_t(c,'Condition','অবস্থা')}: ${d['condition']}'),Text('${_t(c,'Pickup','সংগ্রহের স্থান')}: ${d['location']}'),Text('${_t(c,'Estimated value','আনুমানিক মূল্য')}: ৳${d['estimatedValue']}'),
      OutlinedButton.icon(onPressed:()=>_open<void>(c,PublicProfileScreen(userId:d['ownerId'] as String)),icon:const Icon(Icons.person_outline),label:Text(_t(c,'View student','শিক্ষার্থীর প্রোফাইল'))),
      if(d['status']=='open'&&!owner)FilledButton(onPressed:()=>_open<void>(c,_OfferForm(targetId:widget.id,target:d)),child:Text(_t(c,'Make an offer','বিনিময়ের অফার দিন'))),
      if(d['status']=='open'&&owner)OutlinedButton(onPressed:busy?null:withdraw,child:Text(_t(c,'Withdraw listing','পোস্ট সরান'))),
      if(owner)OutlinedButton(onPressed:()=>_open<void>(c,const _History()),child:Text(_t(c,'View offers','অফার দেখুন')))
    ]);
  }));
}
class _OfferForm extends StatefulWidget{
  final String targetId;final Map<String,dynamic> target;final Map<String,dynamic>? existing;
  const _OfferForm({required this.targetId,required this.target,this.existing});
  @override State<_OfferForm> createState()=>_OfferFormState();
}
class _OfferFormState extends State<_OfferForm>{
  final form=GlobalKey<FormState>();final cash=TextEditingController(),note=TextEditingController();
  String? own,ownTitle;String payer='none';bool busy=false;
  late final String? _account;
  @override void initState(){super.initState();_account=FirebaseAuth.instance.currentUser?.uid;cash.text='${widget.existing?['cash']??0}';payer=widget.existing?['payer'] as String? ?? 'none';note.text='${widget.existing?['note']??''}';}
  @override void dispose(){cash.dispose();note.dispose();super.dispose();}
  Future<void> submit()async{
    if(busy||_account==null||FirebaseAuth.instance.currentUser?.uid!=_account||!form.currentState!.validate())return;
    final amount=int.parse(_ascii(cash.text.trim()));if((amount==0&&payer!='none')||(amount>0&&payer=='none')||(widget.existing==null&&own==null)){_notice(context,false);return;}
    setState(()=>busy=true);try{if(!await StudentGate.authorize(context)||!mounted||FirebaseAuth.instance.currentUser?.uid!=_account)return;
      if(widget.existing==null){await SwapStore.propose(widget.targetId,own!,widget.target['ownerId'] as String,amount,payer,note.text.trim());}
      else{await SwapStore.counter(widget.targetId,widget.existing!,amount,payer,note.text.trim());}
      if(mounted){_notice(context,true);Navigator.pop(context);}
    } on PreviousOperationCommitted {if(mounted&&FirebaseAuth.instance.currentUser?.uid==_account)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t(context,'A previous offer was confirmed. Review swap history before proposing again.','আগের অফার নিশ্চিত হয়েছে। আবার অফার দেওয়ার আগে বিনিময় হিস্ট্রি দেখুন।'))));}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){final isOwner=widget.existing?['ownerId']==_account;return Scaffold(appBar:AppBar(title:Text(widget.existing==null?_t(context,'New swap offer','নতুন বিনিময়ের অফার'):_t(context,'Counter offer','পাল্টা অফার')),actions:const[AppPreferenceActions()]),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[
    if(widget.existing==null)...[Text('${_t(context,'You want','আপনি চান')}: ${widget.target['title']}'),Text(_t(context,'Select one of your available swap items','নিজের একটি বিনিময়যোগ্য পণ্য নির্বাচন করুন')),
      OutlinedButton.icon(onPressed:busy?null:()async{
        final account=_account;
        if(account==null||FirebaseAuth.instance.currentUser?.uid!=account)return;
        final chosen=await _open<CursorChoice>(context,CursorChoicePage(uid:account,
          query:SwapStore.items.where('ownerId',isEqualTo:account),include:(d)=>d.data()['status']=='open',
          label:(d)=>'${d.data()['title']}',titleEn:'Available swap items',titleBn:'বিনিময়যোগ্য পণ্য'));
        if(mounted&&chosen!=null&&FirebaseAuth.instance.currentUser?.uid==account){setState((){own=chosen.id;ownTitle=chosen.title;});}
      },icon:const Icon(Icons.inventory_2_outlined),label:Text(ownTitle??_t(context,'Choose item','পণ্য নির্বাচন')))],
    _field(context,cash,'Additional cash (৳)','অতিরিক্ত টাকা (৳)',7,number:true),
    Text(_t(context,'Who pays the additional cash?','অতিরিক্ত টাকা কে দেবেন?')),
    DropdownButton<String>(isExpanded:true,value:payer,items:[DropdownMenuItem(value:'none',child:Text(_t(context,'No cash','টাকা লাগবে না'))),DropdownMenuItem(value:'owner',child:Text(isOwner?_t(context,'I pay','আমি দেব'):_t(context,'Other student pays','অন্য শিক্ষার্থী দেবেন'))),DropdownMenuItem(value:'proposer',child:Text(isOwner?_t(context,'Other student pays','অন্য শিক্ষার্থী দেবেন'):_t(context,'I pay','আমি দেব')))],onChanged:busy?null:(v)=>setState(()=>payer=v!)),
    TextField(controller:note,maxLength:500,decoration:InputDecoration(labelText:_t(context,'Offer note (optional)','অফারের বার্তা (ঐচ্ছিক)'))),
    Text(_t(context,'Cash is paid in person after inspecting both items. Wastealth does not hold or verify funds.','দুইটি পণ্য দেখে সরাসরি টাকা পরিশোধ করুন। Wastealth টাকা জমা রাখে না বা পরিশোধ যাচাই করে না।')),
    FilledButton(onPressed:busy?null:submit,child:Text(_t(context,'Send offer','অফার পাঠান')))
  ])));}
}
class _History extends StatefulWidget{
  final bool initialReceived; final String? statusGroup; const _History({this.initialReceived=true,this.statusGroup});@override State<_History> createState()=>_HistoryState();
}
class _HistoryState extends State<_History>{
  late bool received=widget.initialReceived;
  bool _included(QueryDocumentSnapshot<Map<String,dynamic>> doc) {
    final status=doc.data()['status'];
    return switch(widget.statusGroup){'active'=>status=='accepted','history'=>['completed','cancelled','rejected'].contains(status),_=>true};
  }
  @override Widget build(BuildContext context) {
    final uid=FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(appBar:AppBar(title:Text(_t(context,'Swap history & offers','বিনিময়ের ইতিহাস ও অফার')),actions:const[AppPreferenceActions()]),body:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:SegmentedButton<bool>(segments:[ButtonSegment(value:true,label:Text(_t(context,'Received','প্রাপ্ত'))),ButtonSegment(value:false,label:Text(_t(context,'Sent','প্রেরিত')))],selected:{received},onSelectionChanged:(v)=>setState(()=>received=v.first))),
      Expanded(child:uid==null?_error(context):CursorPageFeed(
        key:ValueKey('$uid:$received:${widget.statusGroup}'),uid:uid,
        query:SwapStore.offers.where(received?'ownerId':'proposerId',isEqualTo:uid),include:_included,
        emptyEn:'No offers here',emptyBn:'এখানে কোনো প্রস্তাব নেই',emptyIcon:Icons.swap_horiz_rounded,
        buildRow:(c,d,confirmed)=>Card(child:ListTile(title:Text(_status(c,d.data()['status'] as String)),subtitle:Text('${_t(c,'Cash','টাকা')}: ৳${d.data()['cash']} • ${_t(c,'Revision','সংস্করণ')} ${d.data()['revision']}'),trailing:const Icon(Icons.chevron_right),onTap:confirmed?()=>_open<void>(c,_Agreement(id:d.id)):null)),
      )),
    ]));
  }
}
class _Agreement extends StatefulWidget{
  final String id;const _Agreement({required this.id});@override State<_Agreement> createState()=>_AgreementState();
}
class _AgreementState extends State<_Agreement>{
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _detailStream=SwapStore.offers.doc(widget.id).snapshots(includeMetadataChanges:true);
  void _retryDetails()=>setState(()=>_detailStream=SwapStore.offers.doc(widget.id).snapshots(includeMetadataChanges:true));
  bool busy=false;
  final pin=TextEditingController();final comment=TextEditingController();int stars=5;
  @override void dispose(){pin.dispose();comment.dispose();super.dispose();}
  Future<void> act(Future<void> Function() fn,{bool verify=true})async{if(busy)return;setState(()=>busy=true);try{if(verify&&(!await StudentGate.authorize(context)||!mounted))return;await fn();if(mounted)_notice(context,true);}catch(_){if(mounted)_notice(context,false);}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> receive(Map<String,dynamic> d,String code)async{
    if(!RegExp(r'^[0-9]{16}$').hasMatch(code)){_notice(context,false);return;}
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(_t(c,'Confirm actual exchange?','বাস্তব বিনিময় নিশ্চিত করবেন?')),content:Text(_t(c,'Confirm only after receiving the agreed item and settling any agreed cash in person. This cannot be undone.','সম্মত পণ্য গ্রহণ এবং অতিরিক্ত টাকা সরাসরি পরিশোধ বা গ্রহণ করার পরই নিশ্চিত করুন। এটি ফিরিয়ে নেওয়া যাবে না।')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(_t(c,'Cancel','বাতিল'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(_t(c,'Confirm','নিশ্চিত করুন')))]));
    if(mounted&&ok==true)await act(()=>SwapStore.confirm(widget.id,d,code));
  }
  Widget item(BuildContext c,String id,String label)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:SwapStore.items.doc(id).snapshots(),builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _wait();final d=s.data!.data();if(d==null)return _error(c);return Card(child:ListTile(leading:_photo(d),title:Text(label),subtitle:Text('${d['title']} • ${d['condition']}'),onTap:()=>_open<void>(c,_Item(id:id))));});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Swap agreement','বিনিময়ের চুক্তি')),actions:[SafetyActions(kind:'swap',target:widget.id),const AppPreferenceActions()]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_detailStream,builder:(c,s){
    if(s.hasError)return FeedLoadError(onRetry:_retryDetails);if(!s.hasData||s.connectionState!=ConnectionState.active)return const FeedSkeleton();final d=s.data!.data();if(d==null)return _error(c);
    final uid=FirebaseAuth.instance.currentUser?.uid;
    if(uid==null||(d['ownerId']!=uid&&d['proposerId']!=uid))return _error(c);
    if(s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return CachedTransactionView(title:_t(c,'Swap agreement','বিনিময়ের চুক্তি'),pending:s.data!.metadata.hasPendingWrites,onRetry:_retryDetails);
    final role=SwapStore.role(d),other=role=='owner'?'proposer':'owner',status=d['status'],turn=d['turnUid']==SwapStore.uid;
    final confirmed=d['${role}Confirmed']==true,otherConfirmed=d['${other}Confirmed']==true;
    return ListView(padding:const EdgeInsets.all(16),children:[WorkspaceProgress(status:status as String,statusLabel:_status(c,status),steps:const [
      ('pending',('Negotiation','আলোচনা')),('accepted',('Agreement and exchange','সম্মতি ও বিনিময়')),('completed',('Both receipts confirmed','উভয়ের গ্রহণ নিশ্চিত')),
      ],next:switch(status){'pending'=>turn?_t(c,'Next: review and respond to the offer.','পরবর্তী কাজ: অফার দেখে উত্তর দিন।'):_t(c,'Next: wait for the other student.','পরবর্তী কাজ: অন্য শিক্ষার্থীর সিদ্ধান্তের অপেক্ষা করুন।'),'accepted'=>confirmed?_t(c,'Next: wait for the other receipt confirmation.','পরবর্তী কাজ: অন্য পক্ষের গ্রহণ নিশ্চয়নের অপেক্ষা করুন।'):_t(c,'Next: confirm only after physically receiving the other item.','পরবর্তী কাজ: অন্য পণ্য হাতে পাওয়ার পরই নিশ্চিত করুন।'),_=>null}),item(c,d['${role}Item'] as String,_t(c,'You give','আপনি দেবেন')),item(c,d['${other}Item'] as String,_t(c,'You receive','আপনি পাবেন')),
      Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${_t(c,'Additional cash','অতিরিক্ত টাকা')}: ৳${d['cash']}',style:Theme.of(c).textTheme.titleLarge),Text(d['payer']=='none'?_t(c,'No cash','টাকা লাগবে না'):d['payer']==role?_t(c,'You pay in person','আপনি সরাসরি দেবেন'):_t(c,'Other student pays in person','অন্য শিক্ষার্থী সরাসরি দেবেন')),Text('${_t(c,'Revision','সংস্করণ')}: ${d['revision']}'),Text('${d['note']}')]))),
      OutlinedButton.icon(onPressed:()=>_open<void>(c,PublicProfileScreen(userId:d['${other}Id'] as String)),icon:const Icon(Icons.person_outline),label:Text(_t(c,'Other student profile','অন্য শিক্ষার্থীর প্রোফাইল'))),
      ContextChatButton(kind:'swap',sourceId:widget.id,ownerId:d['ownerId'] as String,peerId:d['proposerId'] as String),
      if(status=='pending')...[Text(turn?_t(c,'Your turn to respond.','এখন আপনার সিদ্ধান্তের পালা।'):_t(c,'Waiting for the other student.','অন্য শিক্ষার্থীর সিদ্ধান্তের অপেক্ষা।')),
        if(turn)...[FilledButton(onPressed:busy?null:()=>act(()=>SwapStore.transition(widget.id,d,'accepted')),child:Text(_t(c,'Accept and reserve both items','গ্রহণ ও দুইটি পণ্য সংরক্ষণ'))),OutlinedButton(onPressed:busy?null:()=>_open<void>(c,_OfferForm(targetId:widget.id,target:d,existing:d)),child:Text(_t(c,'Counter offer','পাল্টা অফার'))),OutlinedButton(onPressed:busy?null:()=>act(()=>SwapStore.transition(widget.id,d,'rejected'),verify:false),child:Text(_t(c,'Reject','প্রত্যাখ্যান')))],
        TextButton(onPressed:busy?null:()=>act(()=>SwapStore.transition(widget.id,d,'cancelled'),verify:false),child:Text(_t(c,'Cancel offer','অফার বাতিল')))],
      if(status=='accepted')...[Text(_t(c,'Only share your code when handing over your own item. Confirm the other code only after receiving the other item.','নিজের পণ্য হস্তান্তরের সময়ই নিজের কোড দিন। অন্য পণ্য হাতে পাওয়ার পরই অন্যের কোড নিশ্চিত করুন।')),
        Text('${_t(c,'Your receipt','আপনার গ্রহণ')}: ${confirmed?_t(c,'Confirmed','নিশ্চিত'):_t(c,'Pending','বাকি')}'),Text('${_t(c,'Other receipt','অন্য পক্ষের গ্রহণ')}: ${otherConfirmed?_t(c,'Confirmed','নিশ্চিত'):_t(c,'Pending','বাকি')}'),
        if(!otherConfirmed)StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:SwapStore.code(widget.id,role).snapshots(),builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _wait();final code=s.data!.data()?['pin'];if(code is! String)return OutlinedButton(onPressed:busy?null:()=>act(()=>SwapStore.issue(widget.id,d)),child:Text(_t(c,'Generate my handover code','আমার হস্তান্তর কোড তৈরি')));return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[QrImageView(data:'wastealth:swap:${widget.id}:$role:$code',size:180,backgroundColor:Colors.white),SelectableText(code),Text(_t(c,'Share only with the other participant.','শুধু অন্য অংশগ্রহণকারীকে দিন।'))])));}),
        if(!confirmed)...[Text(_t(c,'Up to 5 PIN attempts per 15-minute window.','১৫ মিনিটের নির্ধারিত সময়ে সর্বোচ্চ ৫ বার পিন চেষ্টা।')),TextField(controller:pin,maxLength:16,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:_t(c,'Other student’s 16-digit PIN','অন্য শিক্ষার্থীর ১৬ সংখ্যার পিন'))),FilledButton(onPressed:busy?null:()=>receive(d,_ascii(pin.text.trim())),child:Text(_t(c,'Confirm receipt with PIN','পিন দিয়ে গ্রহণ নিশ্চিত'))),OutlinedButton.icon(onPressed:busy?null:()async{final code=await _open<String>(context,_Scanner(id:widget.id,issuerRole:other));if(mounted&&code!=null)await receive(d,code);},icon:const Icon(Icons.qr_code_scanner),label:Text(_t(c,'Scan handover QR','হস্তান্তর কিউআর স্ক্যান')))],
        if(!confirmed&&!otherConfirmed)TextButton(onPressed:busy?null:()=>act(()=>SwapStore.transition(widget.id,d,'cancelled'),verify:false),child:Text(_t(c,'Cancel before either receipt','উভয়ের গ্রহণের আগে বাতিল'))),
        if(confirmed||otherConfirmed)Text(_t(c,'Cancellation is locked after a receipt. Keep evidence and contact the project administrator if there is a dispute.','এক পক্ষ গ্রহণ নিশ্চিত করার পরে বাতিল বন্ধ। বিরোধ হলে প্রমাণ রাখুন এবং প্রকল্প পরিচালকের সঙ্গে যোগাযোগ করুন।'))],
      if(status=='completed')StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:SwapStore.offers.doc(widget.id).collection('reviews').limit(2).snapshots(),builder:(c,s){if(s.hasError)return _error(c);if(!s.hasData)return _wait();final reviews=s.data!.docs;return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_t(c,'Swap reviews','বিনিময়ের মূল্যায়ন'),style:Theme.of(c).textTheme.titleLarge),for(final r in reviews)ListTile(title:Text('${r.data()['rating']}/5'),subtitle:Text('${r.data()['comment']}')),if(!reviews.any((r)=>r.id==SwapStore.uid))...[DropdownButton<int>(value:stars,items:List.generate(5,(i)=>DropdownMenuItem(value:i+1,child:Text('${i+1}/5'))),onChanged:(v)=>setState(()=>stars=v!)),TextField(controller:comment,maxLength:500,decoration:InputDecoration(labelText:_t(c,'Review comment','মূল্যায়নের মন্তব্য'))),FilledButton(onPressed:busy?null:()=>act(()=>SwapStore.review(widget.id,stars,comment.text.trim()),verify:false),child:Text(_t(c,'Submit review','মূল্যায়ন জমা দিন')))]]);})
    ]);
  }));
}
class _Scanner extends StatefulWidget{
  final String id,issuerRole;const _Scanner({required this.id,required this.issuerRole});@override State<_Scanner> createState()=>_ScannerState();
}
class _ScannerState extends State<_Scanner>{bool done=false;@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_t(context,'Scan swap QR','বিনিময়ের কিউআর স্ক্যান'))),body:MobileScanner(onDetect:(capture){if(done||!mounted)return;for(final b in capture.barcodes){final raw=b.rawValue??'',prefix='wastealth:swap:${widget.id}:${widget.issuerRole}:';if(raw.startsWith(prefix)){final code=raw.substring(prefix.length);if(RegExp(r'^[0-9]{16}$').hasMatch(code)){done=true;Navigator.pop(context,code);return;}}}}));}

class SwapTransactionDetails extends StatelessWidget {
  final String id;
  const SwapTransactionDetails({super.key,required this.id});
  @override Widget build(BuildContext context)=>_Agreement(id:id);
}

class SwapCreatePage extends StatelessWidget {
  const SwapCreatePage({super.key});
  @override Widget build(BuildContext context)=>const _Publish();
}
class SwapPersonalOffers extends StatelessWidget {
  const SwapPersonalOffers({super.key,this.received=true,this.statusGroup});
  final bool received;
  final String? statusGroup;
  @override Widget build(BuildContext context)=>_History(initialReceived:received,statusGroup:statusGroup);
}

/// Reuses the canonical detail screen from campus-wide discovery.
class SwapItemDetails extends StatelessWidget {
  const SwapItemDetails({super.key, required this.id});
  final String id;
  @override Widget build(BuildContext context) => _Item(id:id);
}
