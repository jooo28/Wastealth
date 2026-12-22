import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../orders/order_tracking_screen.dart';

/// Server-read and membership check before showing the canonical tracker.
class NotificationOrderDestination extends StatefulWidget {
  const NotificationOrderDestination({super.key,required this.orderId,required this.recipient});
  final String orderId,recipient;
  static bool validId(String value)=>RegExp(r'^[A-Za-z0-9_-]{1,150}$').hasMatch(value);
  @override State<NotificationOrderDestination> createState()=>_NotificationOrderDestinationState();
}
class _NotificationOrderDestinationState extends State<NotificationOrderDestination> {
  late Future<DocumentSnapshot<Map<String,dynamic>>> _future;
  @override void initState(){super.initState();_future=_load();}
  Future<DocumentSnapshot<Map<String,dynamic>>> _load() async {
    if(!NotificationOrderDestination.validId(widget.orderId)||FirebaseAuth.instance.currentUser?.uid!=widget.recipient)throw StateError('Invalid destination');
    return FirebaseFirestore.instance.collection('orders').doc(widget.orderId).get(const GetOptions(source:Source.server)).timeout(const Duration(seconds:12));
  }
  @override Widget build(BuildContext context)=>FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future:_future,builder:(c,s){
    final bn=Localizations.localeOf(c).languageCode=='bn';
    final uid=FirebaseAuth.instance.currentUser?.uid;
    final data=s.data?.data();
    if(uid!=null&&uid==widget.recipient&&data!=null&&(data['buyerId']==uid||data['sellerId']==uid)&&s.connectionState==ConnectionState.done&&!s.hasError){
      final buying=data['buyerId']==uid;
      return OrderTrackingScreen(orderId:widget.orderId,itemTitle:'${data['itemTitle']??''}',quantity:'${data['quantity']??''}',price:'৳${data['totalPrice']??''}',otherUserName:'${data[buying?'sellerName':'buyerName']??''}',status:'${data['status']??''}',orderDate:'',isBuyingOrder:buying);
    }
    return Scaffold(appBar:AppBar(title:Text(bn?'অর্ডার':'Order'),actions:const[AppPreferenceActions()]),body:s.connectionState==ConnectionState.waiting?const Center(child:CircularProgressIndicator()):FeedLoadError(onRetry:()=>setState(()=>_future=_load())));
  });
}
