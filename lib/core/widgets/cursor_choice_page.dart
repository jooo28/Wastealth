import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'cursor_page_feed.dart';
import 'app_preference_actions.dart';

/// Account-scoped selector; only a confirmed page can produce a choice.
/// Callers still validate ownership, status and UID in the final transaction.
class CursorChoice {
  const CursorChoice(this.id,this.title);
  final String id,title;
}
class CursorChoicePage extends StatelessWidget {
  const CursorChoicePage({super.key,required this.uid,required this.query,
    required this.include,required this.label,required this.titleEn,required this.titleBn,
    this.details});
  final String uid,titleEn,titleBn;
  final Query<Map<String,dynamic>> query;
  final bool Function(FeedDocument) include;
  final String Function(FeedDocument) label;
  final void Function(BuildContext,FeedDocument)? details;
  String _t(BuildContext c,String en,String bn)=>Localizations.localeOf(c).languageCode=='bn'?bn:en;
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(_t(context,titleEn,titleBn)),actions:const[AppPreferenceActions()]),
    body:CursorPageFeed(key:ValueKey(uid),uid:uid,query:query,include:include,
      emptyEn:'No matching records on this page.',emptyBn:'এই পাতায় কোনো মিল নেই।',
      buildRow:(c,doc,confirmed)=>Card(child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(label(doc)),
        Wrap(spacing:8,children:[
          if(details!=null) TextButton(onPressed:confirmed?(){if(FirebaseAuth.instance.currentUser?.uid==uid)details!(c,doc);}:null,child:Text(_t(c,'View profile','প্রোফাইল দেখুন'))),
          FilledButton(onPressed:confirmed?(){if(FirebaseAuth.instance.currentUser?.uid==uid)Navigator.pop(c,CursorChoice(doc.id,label(doc)));}:null,child:Text(_t(c,'Select','নির্বাচন'))),
        ]),
      ]))),
    ),
  );
}
