import '../../core/release/pending_operation.dart';
import '../../core/release/paged_message_history.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/chat_write_quota.dart';
import 'dart:async';
import '../safety/safety_screen.dart';
import '../../core/widgets/message_send_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';

String communicationText(BuildContext c, String en, String bn) =>
    Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

String communicationKind(BuildContext c, String kind) => switch (kind) {
  'swap' => communicationText(c, 'Swap', 'বিনিময়'),
  'campus' => communicationText(c, 'Campus exchange', 'ক্যাম্পাস আদান-প্রদান'),
  'sos' => communicationText(c, 'Campus SOS', 'ক্যাম্পাস সহায়তা'),
  'loan' => communicationText(c, 'Lending', 'ধার'),
  'giveaway' => communicationText(c, 'Giveaway', 'উপহার'),
  'kit' => communicationText(c, 'Starter kit', 'স্টার্টার কিট'),
  'lost' || 'found' => communicationText(c, 'Lost & found', 'হারানো ও পাওয়া'),
  _ => kind,
};

class ContextChat extends StatefulWidget {
  final String kind, sourceId, ownerId, peerId;
  const ContextChat({super.key, required this.kind, required this.sourceId,
    required this.ownerId, required this.peerId});
  static CollectionReference<Map<String,dynamic>> get threads =>
      FirebaseFirestore.instance.collection('campus_conversations');
  @override State<ContextChat> createState() => _ContextChatState();
}

class _ContextChatState extends State<ContextChat> {
  final _text = TextEditingController();
  bool _sending = false;
  final _sendGuard = MessageSendGuard();
  late final String? _routeUid;
  StreamSubscription<User?>? _authChanges;
  bool _marking = false;
  DocumentReference<Map<String,dynamic>> get _thread => ContextChat.threads.doc('${widget.kind}_${widget.sourceId}');
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  String get _source => switch(widget.kind) {'swap'=>'swap_offers','campus'=>'campus_posts',_=>'campus_sos'};
  late final _sourceStream = FirebaseFirestore.instance.collection(_source).doc(widget.sourceId).snapshots();
  late final _threadStream = _thread.snapshots();
  late final _messageStream = _thread.collection('messages').orderBy('createdAt',descending:true).limit(100).snapshots(includeMetadataChanges:true);
  late final _peerStream = FirebaseFirestore.instance.collection('public_profiles').doc(_uid == widget.ownerId ? widget.peerId : widget.ownerId).snapshots();
  @override void initState() { super.initState(); _routeUid = _uid; _authChanges = FirebaseAuth.instance.authStateChanges().listen((_) { if (mounted) setState(() {}); }); }
  @override void dispose() { _authChanges?.cancel(); _text.dispose(); super.dispose(); }
  void _error() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(communicationText(context,
      'Unable to complete. Check your connection and verification.', 'কাজটি হয়নি। সংযোগ ও যাচাই পরীক্ষা করুন।'))));
  }
  Future<void> _send() async {
    final text = _text.text.trim(), uid = _uid;
    if (_sending || uid == null || uid != _routeUid || text.isEmpty || text.length > 2000 || !_sendGuard.tryStart()) return;
    setState(() => _sending = true);
    try {
      final collection = _thread.collection('messages');
      await PendingOperation.run<void>(project: FirebaseFirestore.instance.app.options.projectId,
        uid: uid, scope: ['context-chat', _thread.id], newId: () => collection.doc().id,
        submit: (id) async {
      final msg = collection.doc(id);
      // Transactions fail offline instead of queuing a private message batch.
      final matched = await OnlineMutation.runResult<bool>(uid, (tx) async {
      final source = await tx.get(FirebaseFirestore.instance.collection(_source).doc(widget.sourceId));
      if (!source.exists || _uid != uid) throw StateError('Conversation unavailable');
      final thread = await tx.get(_thread);
      if (thread.exists) {
        final already = (await tx.get(msg)).data();
        if (already != null) {
          return PendingOperation.matchesExisting(already, {'senderId':uid}, {'text':text});
        }
      }
      tx.set(_thread, {'kind':widget.kind,'sourceId':widget.sourceId,
        'participantIds':[widget.ownerId,widget.peerId],'lastMessageId':msg.id,
        'lastMessage':text,'lastSenderId':uid,'lastMessageAt':FieldValue.serverTimestamp()});
      tx.set(msg, {'senderId':uid,'text':text,'createdAt':FieldValue.serverTimestamp()});
      ChatWriteQuota.attach(tx,FirebaseFirestore.instance,uid,'context',_thread.id,msg.id);
      return true;
      });
      if (!matched) throw const PreviousOperationCommitted();
      });
      if (mounted && _uid == uid && _text.text.trim() == text) _text.clear();
    } on PreviousOperationCommitted {
      if (mounted && _uid == uid) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(communicationText(context,'The previous message was sent. Review it before sending again.','আগের বার্তা পাঠানো হয়েছিল। দেখে আবার পাঠান।'))));
    } catch (_) { _error(); } finally { if (mounted) setState(() => _sending = false); }
  }
  Future<void> _markRead(Timestamp at) async {
    final uid = _uid;
    if (uid == null || uid != _routeUid || _marking) return;
    setState(() => _marking = true);
    try {
      await OnlineMutation.run(uid,(tx) async {
        final ref = _thread.collection('read_state').doc(uid);
        final snap = await tx.get(ref);
        final old = snap.data()?['readAt'];
        if (old is! Timestamp || old.compareTo(at) < 0) tx.set(ref, {'readAt':at});
      });
    } catch (_) { _error(); } finally { if (mounted) setState(() => _marking = false); }
  }
  @override Widget build(BuildContext context) {
    final uid = _uid;
    final allowed = uid != null && uid == _routeUid && [widget.ownerId,widget.peerId].contains(uid);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(appBar: AppBar(title: Text(communicationKind(context,widget.kind)),actions: [SafetyActions(kind: 'context_chat', target: _thread.id, peer: uid == widget.ownerId ? widget.peerId : widget.ownerId), const AppPreferenceActions()]),
      body: !allowed ? Center(child:Text(communicationText(context,'Access unavailable','প্রবেশাধিকার নেই'))) : SafeArea(child: LayoutBuilder(builder:(c,limits)=>Column(children: [
        if(!keyboardOpen)ConstrainedBox(constraints:BoxConstraints(maxHeight:limits.maxHeight*.36),child:SingleChildScrollView(primary:false,child:Column(mainAxisSize:MainAxisSize.min,children:[
        StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_sourceStream,builder:(c,s){
          final d=s.data?.data();
          final title=d?['title'];
          return Column(children:[
            ListTile(leading:const Icon(Icons.link),title:Text(title is String?title:communicationKind(c,widget.kind)),subtitle:Text('${communicationText(c,'Transaction','লেনদেন')}: ${widget.sourceId}')),
            if(widget.kind=='swap'&&d!=null) for(final field in ['ownerItem','proposerItem']) if(d[field] is String) _SwapContextItem(key:ValueKey(d[field]),id:d[field] as String),
          ]);
        }),
        StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_peerStream,builder:(c,s){final name=s.data?.data()?['fullName'];return Text(name is String&&name.isNotEmpty?name:communicationText(c,'Other participant','অন্য অংশগ্রহণকারী'),style:Theme.of(c).textTheme.titleSmall);}),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(communicationText(context,'Never send identity documents, PINs or passwords in chat.','চ্যাটে পরিচয়পত্র, পিন বা পাসওয়ার্ড পাঠাবেন না।'))),
        ]))),
        Expanded(child:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_threadStream,builder:(c,parent){
          // A canonical direct get is authorized by the transaction even before the first message.
          if(parent.hasError)return Center(child:Text(communicationText(c,'Conversation unavailable','কথোপকথন পাওয়া যাচ্ছে না')));
          if(!parent.hasData)return const Center(child:CircularProgressIndicator());
          if (!parent.data!.exists) return Center(child:Text(communicationText(c,'Start a conversation if you are an approved participant.','অনুমোদিত অংশগ্রহণকারী হলে কথোপকথন শুরু করুন।')));
          return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_messageStream,builder:(c,s){
            if(s.hasError)return Center(child:Text(communicationText(c,'Messages unavailable','বার্তা পাওয়া যাচ্ছে না')));
            if(!s.hasData)return const Center(child:CircularProgressIndicator());
            if(s.data!.metadata.isFromCache || s.data!.metadata.hasPendingWrites || _uid != uid) return Center(child:Text(communicationText(c,'Waiting for messages…','বার্তার অপেক্ষায়…')));
            final docs=s.data!.docs;
            final at=docs.isEmpty?null:docs.first.data()['createdAt'];
            return Column(children:[if(at is Timestamp && !s.data!.metadata.hasPendingWrites) TextButton.icon(onPressed:_marking?null:()=>_markRead(at),icon:const Icon(Icons.done_all),label:Text(communicationText(c,'Mark shown messages as read','দেখানো বার্তা পড়া হয়েছে'))),
              Expanded(child:PagedMessageHistory(uid:_routeUid!,messages:_thread.collection('messages'),head:docs,buildMessage:(c,record){final d=record.data();return Align(alignment:d['senderId']==uid?Alignment.centerRight:Alignment.centerLeft,child:ConstrainedBox(constraints:BoxConstraints(maxWidth:MediaQuery.sizeOf(c).width*.78),child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Text('${d['text']}')))));}))]);
          });
        })),
        Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:_text,maxLength:2000,maxLines:keyboardOpen&&limits.maxHeight<240?1:3,minLines:1,enabled:!_sending,decoration:InputDecoration(labelText:communicationText(context,'Write a message','বার্তা লিখুন')))),IconButton(onPressed:_sending?null:_send,tooltip:communicationText(context,'Send','পাঠান'),icon:const Icon(Icons.send))]))
      ]))));
  }
}

class ContextChatButton extends StatelessWidget {
  final String kind, sourceId, ownerId, peerId;
  const ContextChatButton({super.key, required this.kind, required this.sourceId, required this.ownerId, required this.peerId});
  @override Widget build(BuildContext context) => OutlinedButton.icon(
    icon:const Icon(Icons.chat_bubble_outline),label:Text(communicationText(context,'Transaction chat','লেনদেনের চ্যাট')),
    onPressed:()=>Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>ContextChat(kind:kind,sourceId:sourceId,ownerId:ownerId,peerId:peerId))));
}

class _SwapContextItem extends StatefulWidget {
  final String id;
  const _SwapContextItem({super.key,required this.id});
  @override State<_SwapContextItem> createState()=>_SwapContextItemState();
}
class _SwapContextItemState extends State<_SwapContextItem>{
  late final _stream=FirebaseFirestore.instance.collection('swap_items').doc(widget.id).snapshots();
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_stream,builder:(c,s){final title=s.data?.data()?['title'];return Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(title is String?title:communicationText(c,'Swap item','বিনিময়ের পণ্য'),maxLines:1,overflow:TextOverflow.ellipsis));});
}
