import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../communication/activity_hub.dart';
import '../notifications/notifications_screen.dart';
import '../spaces/campus_spaces.dart';
import 'campus_search.dart';
import 'live_activity_center.dart';
import 'local_workspace_preferences.dart';
import 'sustainability_impact.dart';
import 'local_diagnostics.dart';

/// A single entry point to existing private activity views. No duplicate data
/// store, transaction transitions, or invented counts.
class CampusControlCenter extends StatefulWidget {
  const CampusControlCenter({super.key});
  @override State<CampusControlCenter> createState()=>_CampusControlCenterState();
}
class _CampusControlCenterState extends State<CampusControlCenter> {
  String? _uid;
  String? _recent, _action;
  List<String> _pins=[];
  bool _loading=true, _saving=false;
  String? get _currentUid {try{return FirebaseAuth.instance.currentUser?.uid;}catch(_){return null;}}
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    final uid=_currentUid;
    if(uid==null){if(mounted)setState((){_uid=null;_recent=null;_action=null;_pins=[];_loading=false;});return;}
    if(mounted)setState(()=>_loading=true);
    final prefs=LocalWorkspacePreferences(uid);
    final recent=await prefs.recentSpace();
    final pins=await prefs.pins();
    final valid=campusSpaces.any((s)=>s.id==recent);
    final action=valid?await prefs.recentAction(recent!):null;
    if(!mounted)return;
    if(_currentUid!=uid){setState(()=>_loading=false);return;}
    setState((){_uid=uid;_recent=valid?recent:null;_action=action;_pins=pins.where((id)=>campusSpaces.any((s)=>s.id==id)).toList();_loading=false;});
  }
  Future<void> _pin(String id,bool selected) async {
    final uid=_uid;
    if(uid==null||uid!=_currentUid||_saving)return;
    final next=[..._pins];
    if(selected){if(!next.contains(id))next.add(id);}else{next.remove(id);}
    setState(()=>_saving=true);
    final ok=await LocalWorkspacePreferences(uid).setPins(next);
    if(!mounted)return;
    setState((){_saving=false;if(ok&&uid==_currentUid)_pins=next;});
    if(!ok)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(campusText(context,'Unable to save shortcuts.','শর্টকাট সংরক্ষণ হয়নি।'))));
  }
  Future<void> _openSpace(CampusSpace space,{String? action}) async {
    if(_uid==null||_uid!=_currentUid)return;
    await openCampusSpace(context,space,initialActionId:action);
    if(mounted)await _load();
  }
  Widget _link(BuildContext c, IconData icon, String en,String bn,String sub,String subBn,Widget page)=>CampusAction(icon:icon,title:campusText(c,en,bn),subtitle:campusText(c,sub,subBn),onTap:()=>openCampusPage(c,page));
  @override Widget build(BuildContext context){
    final same=_uid!=null&&_uid==_currentUid;
    final pinned=same?campusSpaces.where((s)=>_pins.contains(s.id)).toList():<CampusSpace>[];
    final recent=same?campusSpaces.where((s)=>s.id==_recent).firstOrNull:null;
    final recentAction=recent==null?null:workspaceDefinition(recent.id).actions.where((a)=>a.id==_action).firstOrNull;
    final t=Theme.of(context);
    return Scaffold(appBar:AppBar(title:Text(campusText(context,'Campus control center','ক্যাম্পাস নিয়ন্ত্রণ কেন্দ্র'),maxLines:2),toolbarHeight:MediaQuery.textScalerOf(context).scale(16)>20?80:56,actions:const[AppPreferenceActions()]),body:ListView(key:const PageStorageKey<String>('campus-control-center-scroll'),padding:const EdgeInsets.all(16),children:[
      CampusIntro(eyebrow:campusText(context,'YOUR CAMPUS DESK','আপনার ক্যাম্পাস ডেস্ক'),title:campusText(context,'Everything within reach.','সবকিছু হাতের নাগালে।'),subtitle:campusText(context,'Search, resume and manage your campus activity.','খুঁজুন, আগের কাজে ফিরুন এবং কার্যক্রম পরিচালনা করুন।'),icon:Icons.dashboard_customize_outlined),
      const SizedBox(height:14),
      _link(context,Icons.search,'Search across campus','ক্যাম্পাসজুড়ে অনুসন্ধান','Find recent public listings and requests','সাম্প্রতিক প্রকাশ্য পোস্ট ও আবেদন খুঁজুন',const CampusUniversalSearch()),
      if(_loading)const LinearProgressIndicator(),
      if(recent!=null)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(campusText(context,'Continue where you left off','আগের কাজে ফিরে যান'),style:t.textTheme.titleMedium),
        ListTile(leading:Icon(recent.icon),title:Text(recent.title(context)),subtitle:Text(campusText(context,'Last opened workspace','শেষ খোলা স্পেস')),onTap:()=>_openSpace(recent)),
        if(recentAction!=null)OutlinedButton.icon(onPressed:()=>_openSpace(recent,action:recentAction.id),icon:const Icon(Icons.history),label:Text(campusText(context,'Reopen: ${recentAction.title.$1}','আবার খুলুন: ${recentAction.title.$2}'))),
        Text(campusText(context,'Reopens a screen, not an unsaved form or transaction.','স্ক্রিনটি আবার খুলবে, অসম্পূর্ণ ফর্ম বা লেনদেন নয়।'),style:t.textTheme.bodySmall),
      ]))),
      const SizedBox(height:12),
      Text(campusText(context,'Pinned workspaces','পিন করা স্পেস'),style:t.textTheme.titleLarge),
      if(pinned.isEmpty)Text(campusText(context,'Choose favourites below.','নিচে পছন্দের স্পেস নির্বাচন করুন।')),
      for(final s in pinned)CampusAction(icon:s.icon,title:s.title(context),subtitle:s.subtitle(context),onTap:()=>_openSpace(s)),
      if(same)ExpansionTile(key:const PageStorageKey<String>('control-center-pin-picker'),title:Text(campusText(context,'Manage pinned spaces','পিন করা স্পেস পরিচালনা')),children:[for(final s in campusSpaces)CheckboxListTile(value:_pins.contains(s.id),onChanged:_saving?null:(v)=>_pin(s.id,v==true),title:Text(s.title(context)),secondary:Icon(s.icon))]),
      const SizedBox(height:16),
      Text(campusText(context,'Your activity','আপনার কার্যক্রম'),style:t.textTheme.titleLarge),
      _link(context,Icons.timeline_rounded,'Live activity summary','লাইভ কার্যক্রমের সারসংক্ষেপ','View loaded transaction counts and status','লোড হওয়া লেনদেনের সংখ্যা ও অবস্থা দেখুন',const LiveActivityCenter()),
      _link(context,Icons.eco_outlined,'Your circular impact','আপনার পুনর্ব্যবহারের অবদান','View your verified contribution summary','যাচাইকৃত অবদানের সারসংক্ষেপ দেখুন',const SustainabilityImpactScreen()),
      _link(context,Icons.monitor_heart_outlined,'Device diagnostics','ডিভাইস পর্যবেক্ষণ','Optional local performance counters','ঐচ্ছিক স্থানীয় পারফরম্যান্স হিসাব',const LocalDiagnosticsScreen()),
      Text(campusText(context,'Open the existing account-specific activity screens.','নিজের অ্যাকাউন্টের বিদ্যমান কার্যক্রমের স্ক্রিন খুলুন।')),
      const SizedBox(height:8),
      for(final pair in const [('buy','purchases'),('sell','orders'),('borrow','requests'),('borrow','active'),('lend','requests'),('lend','active'),('swap','received'),('swap','sent'),('swap','active'),('giveaway','activity'),('lostFound','activity'),('kit','activity'),('sos','activity')]) ...[
        Builder(builder:(c){final space=campusSpaces.firstWhere((s)=>s.id==pair.$1);final action=workspaceDefinition(space.id).actions.firstWhere((a)=>a.id==pair.$2);return CampusAction(icon:action.icon,title:'${space.title(c)} · ${campusText(c,action.title.$1,action.title.$2)}',subtitle:campusText(c,action.subtitle.$1,action.subtitle.$2),onTap:()=>_openSpace(space,action:action.id));}),
      ],
      _link(context,Icons.history,'Campus activity history','ক্যাম্পাস কার্যক্রমের ইতিহাস','Review previous transactions','আগের লেনদেন দেখুন',const CommunicationHub(view:CommunicationView.activity)),
      _link(context,Icons.notifications_outlined,'Notifications','বিজ্ঞপ্তি','Check account updates','অ্যাকাউন্টের হালনাগাদ দেখুন',const NotificationsScreen()),
    ]));
  }
}
