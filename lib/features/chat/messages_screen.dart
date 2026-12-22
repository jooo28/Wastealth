// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/release/online_mutation.dart';
import '../../core/widgets/paged_query_panel.dart';
import '../communication/activity_hub.dart';
import '../communication/unified_inbox.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import 'chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _text => AppAppearance.color(0xFF34372E);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9C514B);
  static Color get _dangerLight => AppAppearance.color(0xFFF1D9D3);

  final TextEditingController searchController = TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  late final Animation<double> _pageFade;
  late final Animation<Offset> _pageSlide;
  late final Animation<double> _floatAnimation;

  String searchQuery = '';
  String conversationFilter = 'all';
  final Map<String, int> _hiddenChatTimes = {};
  String? _hiddenChatUid;

  Future<void> _loadHiddenChats(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getStringList('hidden_chats_$uid') ?? <String>[];
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;
    setState(() {
      _hiddenChatUid = uid;
      _hiddenChatTimes.clear();
      for (final item in keys) {
        final separator = item.lastIndexOf('|');
        if (separator < 1) continue;
        final stamp = int.tryParse(item.substring(separator + 1));
        if (stamp != null) _hiddenChatTimes[item.substring(0, separator)] = stamp;
      }
    });
  }

  Future<void> _hideChat(_Conversation chat, String uid) async {
    final timestamp = _dateFromValue(chat.lastMessageAt).millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;
    if (_hiddenChatUid != uid) { _hiddenChatTimes.clear(); _hiddenChatUid = uid; }
    _hiddenChatTimes[chat.conversationId] = timestamp;
    await prefs.setStringList('hidden_chats_$uid',
        _hiddenChatTimes.entries.map((e) => '${e.key}|${e.value}').toList());
    if (mounted) setState(() {});
    _showMessage(AppLanguage.isBangla ? 'চ্যাটটি আপনার তালিকা থেকে সরানো হয়েছে।' : 'Chat removed from your list.');
  }

  bool _chatIsVisible(_Conversation chat) {
    if (_hiddenChatUid != FirebaseAuth.instance.currentUser?.uid) return true;
    final hiddenAt = _hiddenChatTimes[chat.conversationId];
    return hiddenAt == null ||
        _dateFromValue(chat.lastMessageAt).millisecondsSinceEpoch > hiddenAt;
  }


  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _pageFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(
        0,
        0.78,
        curve: Curves.easeOutCubic,
      ),
    );

    _pageSlide = Tween<Offset>(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatAnimation = Tween<double>(
      begin: -2.2,
      end: 2.2,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) _loadHiddenChats(uid);
    _entranceController.forward();
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepOlive,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  List<String> _stringList(dynamic value) {
    if (value is! List) {
      return <String>[];
    }

    return value
        .map(
          (item) => item?.toString().trim() ?? '',
        )
        .where((item) => item.isNotEmpty)
        .toList();
  }

  int _asInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  int _priceAsInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.round();
    }

    final num? parsed = num.tryParse(
      value?.toString() ?? '',
    );

    return parsed?.round() ?? 0;
  }

  DateTime _dateFromValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _formatConversationTime(dynamic value) {
    if (value is! Timestamp) {
      return '';
    }

    final DateTime date = value.toDate();
    final DateTime now = DateTime.now();

    final DateTime today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime messageDay = DateTime(
      date.year,
      date.month,
      date.day,
    );

    final int difference = today.difference(messageDay).inDays;

    if (difference == 0) {
      final TimeOfDay time = TimeOfDay.fromDateTime(date);

      final int hour =
          time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

      final String minute =
          time.minute.toString().padLeft(2, '0');

      final String period =
          time.period == DayPeriod.am ? 'AM' : 'PM';

      return '$hour:$minute $period';
    }

    if (difference == 1) {
      return 'Yesterday';
    }

    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    if (date.year == now.year) {
      return '${date.day} ${months[date.month - 1]}';
    }

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  List<_Conversation> _prepareConversations(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    String currentUserId,
  ) {
    final List<_Conversation> conversations = <_Conversation>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in snapshot.docs) {
      final Map<String, dynamic> data = document.data();

      final List<String> participantIds = _stringList(
        data['participantIds'],
      );

      if (!participantIds.contains(currentUserId)) {
        continue;
      }

      final String buyerId =
          (data['buyerId'] ?? '').toString().trim();

      final String sellerId =
          (data['sellerId'] ?? '').toString().trim();

      final bool currentUserIsBuyer =
          currentUserId == buyerId;

      final bool currentUserIsSeller =
          currentUserId == sellerId;

      if (!currentUserIsBuyer && !currentUserIsSeller) {
        continue;
      }

      final String otherUserId =
          currentUserIsBuyer ? sellerId : buyerId;

      String otherUserName = currentUserIsBuyer
          ? (data['sellerName'] ?? '').toString().trim()
          : (data['buyerName'] ?? '').toString().trim();

      if (otherUserName.isEmpty) {
        otherUserName =
            currentUserIsBuyer ? 'Seller' : 'Buyer';
      }

      final int unreadCount = currentUserIsBuyer
          ? _asInt(data['buyerUnreadCount'])
          : _asInt(data['sellerUnreadCount']);

      conversations.add(
        _Conversation(
          conversationId: document.id,
          listingId:
              (data['listingId'] ?? '').toString().trim(),
          otherUserId: otherUserId,
          otherUserName: otherUserName,
          itemTitle:
              (data['itemTitle'] ?? '').toString().trim(),
          lastMessage:
              (data['lastMessage'] ?? '').toString().trim(),
          itemPrice: _priceAsInt(
            data['itemPrice'],
          ),
          unreadCount: unreadCount,
          category:
              (data['category'] ?? '').toString().trim(),
          imageUrls: _stringList(
            data['imageUrls'],
          ),
          lastMessageAt: data['lastMessageAt'],
          lastMessageSenderId:
              (data['lastMessageSenderId'] ?? '')
                  .toString()
                  .trim(),
        ),
      );
    }

    conversations.sort(
      (a, b) {
        final DateTime aDate =
            _dateFromValue(a.lastMessageAt);

        final DateTime bDate =
            _dateFromValue(b.lastMessageAt);

        return bDate.compareTo(aDate);
      },
    );

    return conversations;
  }

  List<_Conversation> _filterConversations(
    List<_Conversation> conversations,
  ) {
    final String query =
        searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return conversations;
    }

    return conversations.where(
      (conversation) {
        return conversation.otherUserName
                .toLowerCase()
                .contains(query) ||
            conversation.itemTitle
                .toLowerCase()
                .contains(query) ||
            conversation.category
                .toLowerCase()
                .contains(query) ||
            conversation.lastMessage
                .toLowerCase()
                .contains(query);
      },
    ).toList();
  }

  Future<void> _markAsUnread(
    _Conversation conversation,
    String currentUserId,
  ) async {
    try {
      final reference = FirebaseFirestore.instance
          .collection('conversations')
          .doc(conversation.conversationId);
      await OnlineMutation.run(currentUserId, (transaction) async {
        final snapshot = await transaction.get(reference);
        final data = snapshot.data();
        if (data == null) return;
        if (data['lastMessageAt'] != conversation.lastMessageAt) {
          throw StateError('Conversation changed. Refresh first.');
        }
        final buyerId = (data['buyerId'] ?? '').toString().trim();
        final sellerId = (data['sellerId'] ?? '').toString().trim();
        final String field;
        if (currentUserId == buyerId) {
          field = 'buyerUnreadCount';
        } else if (currentUserId == sellerId) {
          field = 'sellerUnreadCount';
        } else {
          return;
        }
        if (_asInt(data[field]) == 0) {
          transaction.update(reference, {field: 1});
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLanguage.isBangla
            ? 'চ্যাট অপঠিত করা যায়নি। আবার চেষ্টা করুন।'
            : 'Could not mark chat as unread. Please try again.')),
      );
    }
  }

  Route<void> _chatRoute(
    _Conversation conversation,
  ) {
    return PageRouteBuilder<void>(
      transitionDuration:
          const Duration(milliseconds: 430),
      reverseTransitionDuration:
          const Duration(milliseconds: 330),
      pageBuilder: (
        context,
        animation,
        secondaryAnimation,
      ) {
        return ChatScreen(
          sellerName: conversation.otherUserName,
          itemTitle: conversation.itemTitle,
          itemPrice: conversation.itemPrice,
          conversationId: conversation.conversationId,
          listingId: conversation.listingId,
          otherUserId: conversation.otherUserId,
        );
      },
      transitionsBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
      ) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final Animation<Offset> slide =
            Tween<Offset>(
          begin: const Offset(0.085, 0),
          end: Offset.zero,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slide,
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _openConversation(
    _Conversation conversation,
    String currentUserId,
  ) async {
    // Read acknowledgement belongs to ChatScreen after rendering the actual message.
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != currentUserId) return;

    await Navigator.push(
      context,
      _chatRoute(conversation),
    );
  }

  void _showConversationOptions(
    _Conversation conversation,
    String currentUserId,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            12,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: _softOlive,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Icon(
                    Icons.forum_outlined,
                    color: _olive,
                    size: 27,
                  ),
                ),
                const SizedBox(height: 13),
                Text.raw(
                  conversation.otherUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  conversation.itemTitle.isEmpty
                      ? 'Marketplace conversation'
                      : conversation.itemTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 18),
                _optionTile(
                  icon: Icons.mark_email_unread_outlined,
                  title: AppLanguage.isBangla
                      ? 'অপঠিত হিসেবে চিহ্নিত করুন'
                      : 'Mark as unread',
                  subtitle: AppLanguage.isBangla
                      ? 'অপঠিত চ্যাটের তালিকায় দেখান'
                      : 'Show in unread conversations',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _markAsUnread(conversation, currentUserId);
                  },
                ),
                _optionTile(
                  icon: Icons.delete_outline_rounded,
                  title: AppLanguage.isBangla ? 'চ্যাট মুছুন' : 'Delete chat',
                  subtitle:
                      AppLanguage.isBangla ? 'শুধু আপনার তালিকা থেকে সরবে' : 'Remove from your list only',
                  danger: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmHideChat(conversation, currentUserId);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmHideChat(_Conversation chat, String uid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.isBangla ? 'চ্যাট মুছে ফেলবেন?' : 'Delete this chat?'),
        content: Text(AppLanguage.isBangla
            ? 'এটি শুধু এই ফোনে আপনার চ্যাট তালিকা থেকে সরবে। অন্য ব্যক্তির চ্যাট অক্ষত থাকবে। নতুন মেসেজ এলে চ্যাটটি আবার দেখা যাবে।'
            : 'This removes the chat from your list on this device only. The other participant keeps their chat. A new message will make it reappear.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLanguage.isBangla ? 'বাতিল' : 'Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLanguage.isBangla ? 'মুছুন' : 'Delete')),
        ],
      ),
    );
    if (confirmed == true) await _hideChat(chat, uid);
  }

  void _showNewConversationInfo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            24,
            12,
            24,
            30,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedBuilder(
                  animation: _floatAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(
                        0,
                        _floatAnimation.value * 0.5,
                      ),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepOlive.withValues(
                            alpha: 0.07,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.storefront_outlined,
                      color: _olive,
                      size: 31,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                Text(
                  (AppLanguage.isBangla ? 'একটি উপকরণ থেকে শুরু করুন' : 'Start from a material'),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  (AppLanguage.isBangla ? 'বিক্রেতার সঙ্গে কথা শুরু করতে কোনো উপকরণের তালিকা খুলে চ্যাটে চাপ দিন।' : 'Open a marketplace listing and tap Chat to start a conversation with its seller.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.55,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _paleOlive,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Text(
                    (AppLanguage.isBangla ? 'প্রতিটি চ্যাট সংশ্লিষ্ট উপকরণের সঙ্গে যুক্ত থাকে' : 'Every chat stays connected to its material'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9,
                      color: _olive,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.30).clamp(0.0, 1.0);

    final Animation<double> fade = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    final Animation<Offset> slide =
        Tween<Offset>(
      begin: const Offset(0, 0.075),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Interval(
          start,
          end,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? user =
        FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _staggeredSection(
              start: 0.02,
              child: _buildTopBar(),
            ),
            if (user != null) Wrap(alignment:WrapAlignment.center,spacing:4,children:[
              OutlinedButton.icon(onPressed:()=>Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>const UnifiedInbox())),icon:const Icon(Icons.forum_outlined),label:Text(AppLanguage.isBangla?'সব কথোপকথন':'All conversations')),
              const CommunicationEntry(view: CommunicationView.inbox),
            ]),
            Expanded(
              child: user == null
                  ? _buildSignedOutState()
                  : _buildConversationStream(user),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        14,
        12,
        14,
        8,
      ),
      child: Row(
        children: [
          _PressableScale(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepOlive.withValues(
                      alpha: 0.05,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 21,
                color: _deepOlive,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  (AppLanguage.isBangla ? 'মার্কেটপ্লেস চ্যাট' : 'STUDENT CHAT'),
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  (AppLanguage.isBangla ? 'মেসেজ' : 'Messages'),
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  0,
                  _floatAnimation.value * 0.55,
                ),
                child: child,
              );
            },
            child: _PressableScale(
              onTap: _showNewConversationInfo,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _deepOlive.withValues(
                        alpha: 0.05,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.edit_square,
                  size: 20,
                  color: _olive,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationStream(User user) {
    return PagedQueryPanel(
      uid:user.uid,scope:'sale-conversations',
      query:FirebaseFirestore.instance.collection('conversations').where('participantIds',arrayContains:user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(
            'Unable to load data. Please try again.',
          );
        }

        if (snapshot.connectionState ==
                ConnectionState.waiting &&
            !snapshot.hasData) {
          return _buildLoading();
        }

        final QuerySnapshot<Map<String, dynamic>>? data =
            snapshot.data;

        final List<_Conversation> allConversations =
            data == null
                ? <_Conversation>[]
                : _prepareConversations(
                    data,
                    user.uid,
                  );

        final List<_Conversation> conversations = allConversations.where(_chatIsVisible).toList();

        final List<_Conversation> visibleConversations =
            _filterConversations(conversations).where((conversation) =>
              conversationFilter != 'unread' || conversation.unreadCount > 0
            ).toList();

        final int totalUnread =
            conversations.fold<int>(
          0,
          (total, conversation) =>
              total + conversation.unreadCount,
        );

        return FadeTransition(
          opacity: _pageFade,
          child: SlideTransition(
            position: _pageSlide,
            child: Column(
              children: [
                _staggeredSection(
                  start: 0.08,
                  child: _buildHero(
                    conversations.length,
                    totalUnread,
                  ),
                ),
                const SizedBox(height: 15),
                _staggeredSection(
                  start: 0.16,
                  child: _buildSearchBar(),
                ),
                const SizedBox(height: 14),
                _staggeredSection(
                  start: 0.23,
                  child: _buildResultsHeader(
                    visibleConversations.length,
                    searchQuery.isNotEmpty,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: visibleConversations.isEmpty
                      ? _buildEmptyState(
                          conversations.isEmpty,
                        )
                      : ListView.separated(
                          physics:
                              const BouncingScrollPhysics(),
                          padding:
                              const EdgeInsets.fromLTRB(
                            18,
                            4,
                            18,
                            36,
                          ),
                          itemCount:
                              visibleConversations.length,
                          separatorBuilder:
                              (context, index) =>
                                  const SizedBox(
                            height: 11,
                          ),
                          itemBuilder: (context, index) {
                            return _buildAnimatedCard(
                              visibleConversations[index],
                              user.uid,
                              index,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color get _heroPanel => AppAppearance.heroSurface(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroInk => AppAppearance.heroInk(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroMuted => AppAppearance.heroMuted(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroAccent => AppAppearance.heroAccent(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroShadow => AppAppearance.heroShadow(dark: Theme.of(context).brightness == Brightness.dark);

  Widget _buildHero(
    int conversationCount,
    int totalUnread,
  ) {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.28,
          ),
          child: child,
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          18,
          10,
          18,
          0,
        ),
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          color: _heroPanel,
          borderRadius: BorderRadius.circular(29),
          boxShadow: [
            BoxShadow(
              color: _heroShadow,
              blurRadius: 28,
              offset: const Offset(0, 11),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -32,
              bottom: -50,
              child: Icon(
                Icons.forum_outlined,
                size: 154,
                color: _heroInk.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
            Positioned(
              right: 45,
              top: -40,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _heroAccent.withValues(
                    alpha: 0.06,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _heroInk.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius.circular(30),
                        border: Border.all(
                          color: _heroInk.withValues(
                            alpha: 0.07,
                          ),
                        ),
                      ),
                      child: Text(
                        (AppLanguage.isBangla ? 'পুনর্ব্যবহারের সংযোগ' : 'CIRCULAR CONNECTIONS'),
                        style: TextStyle(
                          fontSize: 7,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                          color: _heroAccent,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: _heroInk.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius.circular(14),
                        border: Border.all(
                          color: _heroInk.withValues(
                            alpha: 0.07,
                          ),
                        ),
                      ),
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 19,
                        color: _heroInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                 Text(
                  'Talk materials.\nMake exchanges happen.',
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.07,
                    fontWeight: FontWeight.w800,
                    color: _heroInk,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  (AppLanguage.isBangla ? 'প্রতিটি কথোপকথন সংশ্লিষ্ট উপকরণের সঙ্গে যুক্ত রাখুন।' : 'Keep each conversation connected to its listing.'),
                  style: TextStyle(
                    fontSize: 9.8,
                    height: 1.5,
                    color: _heroMuted,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _heroStat(
                      _localizedNumber(conversationCount),
                      AppLanguage.isBangla ? 'চ্যাট' : 'Chats',
                      onTap: () => setState(() => conversationFilter = conversationFilter == 'chats' ? 'all' : 'chats'),
                      selected: conversationFilter == 'chats',
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 18,
                      ),
                      color: _heroInk.withValues(
                        alpha: 0.13,
                      ),
                    ),
                    _heroStat(
                      _localizedNumber(totalUnread),
                      AppLanguage.isBangla ? 'অপঠিত' : 'Unread',
                      onTap: () => setState(() => conversationFilter = conversationFilter == 'unread' ? 'all' : 'unread'),
                      selected: conversationFilter == 'unread',
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration:
                          const Duration(milliseconds: 250),
                      child: totalUnread == 0
                          ? Row(
                              key: ValueKey<String>(
                                'caught-up',
                              ),
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: _heroMuted,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  (AppLanguage.isBangla ? 'সব দেখা হয়েছে' : 'Caught up'),
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight:
                                        FontWeight.w700,
                                    color: _heroMuted,
                                  ),
                                ),
                              ],
                            )
                          : Container(
                              key: const ValueKey<String>(
                                'unread',
                              ),
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _heroAccent.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius:
                                    BorderRadius.circular(
                                  30,
                                ),
                              ),
                              child: Text(
                                AppLanguage.isBangla ? '${_localizedNumber(totalUnread)}টি নতুন' : '$totalUnread new',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight:
                                      FontWeight.w800,
                                  color: _heroAccent,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _localizedNumber(int n) => AppLanguage.isBangla
      ? n.toString().replaceAllMapped(RegExp(r'[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m.group(0)!)])
      : n.toString();

  Widget _heroStat(
    String value,
    String label, {
    VoidCallback? onTap,
    bool selected = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? _heroInk.withValues(alpha: 0.19) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? _heroAccent : Colors.transparent),
        ),
        child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _heroInk,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            color: _heroMuted,
          ),
        ),
      ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: searchQuery.isEmpty
                ? _border
                : _olive.withValues(alpha: 0.45),
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.04,
              ),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: TextField(
          controller: searchController,
          onChanged: (value) {
            setState(() {
              searchQuery = value;
            });
          },
          style: TextStyle(
            fontSize: 12,
            color: _text,
          ),
          decoration: InputDecoration(
            hintText:
                UiTranslations.translate('Search people, materials or messages'),
            hintStyle: TextStyle(
              fontSize: 11,
              color: _mutedText,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20,
              color: _olive,
            ),
            suffixIcon: searchQuery.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      searchController.clear();

                      setState(() {
                        searchQuery = '';
                      });
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: _mutedText,
                    ),
                  ),
            filled: true,
            fillColor: Colors.transparent,
            contentPadding:
                const EdgeInsets.symmetric(
              vertical: 15,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildResultsHeader(
    int count,
    bool searching,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _paleOlive,
              shape: BoxShape.circle,
              border: Border.all(
                color: _border,
              ),
            ),
            child: Icon(
              searching
                  ? Icons.search_rounded
                  : Icons.schedule_rounded,
              size: 14,
              color: _olive,
            ),
          ),
          const SizedBox(width: 9),
          Text(
            searching
                ? '$count result${count == 1 ? '' : 's'}'
                : 'Recent conversations',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: _deepOlive,
            ),
          ),
          const Spacer(),
          if (searching)
            _PressableScale(
              onTap: () {
                searchController.clear();

                setState(() {
                  searchQuery = '';
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _paleOlive,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: _border,
                  ),
                ),
                child: Text(
                  (AppLanguage.isBangla ? 'মুছুন' : 'Clear'),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnimatedCard(
    _Conversation conversation,
    String currentUserId,
    int index,
  ) {
    final double start =
        (0.28 + (index * 0.045)).clamp(0.0, 0.72);

    final double end =
        (start + 0.25).clamp(0.0, 1.0);

    final Animation<double> animation =
        CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.035, 0.09),
          end: Offset.zero,
        ).animate(animation),
        child: _buildConversationCard(
          conversation,
          currentUserId,
          index,
        ),
      ),
    );
  }

  Widget _buildConversationCard(
    _Conversation conversation,
    String currentUserId,
    int index,
  ) {
    final bool hasUnread =
        conversation.unreadCount > 0;

    final String displayCategory =
        conversation.category.isEmpty
            ? 'Material'
            : conversation.category;

    final String displayTitle =
        conversation.itemTitle.isEmpty
            ? UiTranslations.translate('Marketplace item')
            : conversation.itemTitle;

    final String displayMessage =
        conversation.lastMessage.isEmpty
            ? UiTranslations.translate('Start the conversation')
            : conversation.lastMessage;

    final String displayTime =
        _formatConversationTime(
      conversation.lastMessageAt,
    );

    final String? imageUrl =
        conversation.imageUrls.isEmpty
            ? null
            : conversation.imageUrls.first;

    final Widget card = _PressableScale(
      onTap: () {
        _openConversation(
          conversation,
          currentUserId,
        );
      },
      onLongPress: () {
        _showConversationOptions(
          conversation,
          currentUserId,
        );
      },
      pressedScale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 230),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hasUnread
              ? _paleOlive.withValues(alpha: 0.92)
              : _surface,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(
            color: hasUnread
                ? _olive.withValues(alpha: 0.25)
                : _border,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: hasUnread ? 0.07 : 0.035,
              ),
              blurRadius: hasUnread ? 20 : 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _buildMaterialImage(
                  imageUrl,
                  displayCategory,
                ),
                if (hasUnread)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: _warmGold,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _surface,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text.raw(
                          conversation.otherUserName,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: hasUnread
                                ? FontWeight.w800
                                : FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                      ),
                      if (displayTime.isNotEmpty) ...[
                        const SizedBox(width: 7),
                        Text(
                          displayTime,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: hasUnread
                                ? _olive
                                : _mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 90,
                        ),
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _sand.withValues(
                            alpha: 0.65,
                          ),
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Text(
                          displayCategory,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            color: AppAppearance.color(0xFF806A3E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text.raw(
                          displayTitle,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            color: _mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      if (conversation.lastMessageSenderId ==
                          currentUserId) ...[
                         Icon(
                          Icons.done_all_rounded,
                          size: 13,
                          color: _olive,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text.raw(
                          displayMessage,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: hasUnread
                                ? _text
                                : _mutedText,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 220),
                          constraints:
                              const BoxConstraints(
                            minWidth: 22,
                            minHeight: 22,
                          ),
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 6,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _olive,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            conversation.unreadCount > 99
                                ? '99+'
                                : '${conversation.unreadCount}',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: _surface,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: AppLanguage.isBangla ? 'চ্যাটের বিকল্প' : 'Chat options',
              icon: Icon(Icons.more_vert_rounded, color: _mutedText),
              onPressed: () => _showConversationOptions(conversation, currentUserId),
            ),
          ],
        ),
      ),
    );

    if (index > 2) {
      return card;
    }

    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value *
                (0.10 + (index * 0.04)),
          ),
          child: child,
        );
      },
      child: card,
    );
  }

  Widget _buildMaterialImage(
    String? imageUrl,
    String category,
  ) {
    return Container(
      width: 69,
      height: 76,
      decoration: BoxDecoration(
        color: _softOlive,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl == null
          ? _materialFallback(category)
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (
                context,
                error,
                stackTrace,
              ) {
                return _materialFallback(
                  category,
                );
              },
            ),
    );
  }

  Widget _materialFallback(String category) {
    final String value = category.toLowerCase();

    IconData icon = Icons.recycling_rounded;

    if (value.contains('plastic')) {
      icon = Icons.local_drink_outlined;
    } else if (value.contains('paper')) {
      icon = Icons.description_outlined;
    } else if (value.contains('metal')) {
      icon = Icons.settings_outlined;
    } else if (value.contains('glass')) {
      icon = Icons.wine_bar_outlined;
    } else if (value.contains('textile')) {
      icon = Icons.checkroom_outlined;
    } else if (value.contains('organic')) {
      icon = Icons.eco_outlined;
    } else if (value.contains('e-waste') ||
        value.contains('electronic')) {
      icon = Icons.devices_outlined;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          right: -10,
          bottom: -12,
          child: Icon(
            Icons.eco_outlined,
            size: 53,
            color: _olive.withValues(
              alpha: 0.06,
            ),
          ),
        ),
        Icon(
          icon,
          size: 28,
          color: _olive,
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        18,
        18,
        18,
        30,
      ),
      children: [
        AnimatedBuilder(
          animation: _floatAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(
                0,
                _floatAnimation.value * 0.25,
              ),
              child: child,
            );
          },
          child: Container(
            height: 205,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(29),
            ),
          ),
        ),
        const SizedBox(height: 17),
        ...List.generate(
          4,
          (index) => Container(
            height: 102,
            margin: const EdgeInsets.only(
              bottom: 11,
            ),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius:
                  BorderRadius.circular(23),
              border: Border.all(
                color: _border,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSignedOutState() {
    return _centerState(
      icon: Icons.lock_outline_rounded,
      title: 'Login required',
      message:
          'Please log in to view your marketplace conversations.',
    );
  }

  Widget _buildErrorState(String error) {
    final String lowerError =
        error.toLowerCase();

    final bool permissionError =
        lowerError.contains('permission-denied') ||
            lowerError.contains(
              'permission_denied',
            );

    return _centerState(
      icon: Icons.error_outline_rounded,
      title: permissionError
          ? (AppLanguage.isBangla ? 'কথোপকথন দেখা যাচ্ছে না' : 'Unable to access conversations')
          : (AppLanguage.isBangla ? 'কথোপকথন লোড করা যাচ্ছে না' : 'Unable to load conversations'),
      message: permissionError
          ? (AppLanguage.isBangla ? 'এই কথোপকথনগুলো পড়ার অনুমতি বর্তমানে আপনার অ্যাকাউন্টে নেই।' : 'Your account does not currently have permission to read these conversations.')
          : (AppLanguage.isBangla ? 'ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।' : 'Please check your connection and try again.'),
      danger: true,
    );
  }

  Widget _buildEmptyState(
    bool hasNoConversations,
  ) {
    return _centerState(
      icon: hasNoConversations
          ? Icons.forum_outlined
          : Icons.search_off_rounded,
      title: hasNoConversations
          ? (AppLanguage.isBangla ? 'এখনো কোনো কথোপকথন নেই' : 'No conversations yet')
          : (AppLanguage.isBangla ? 'কোনো কথোপকথন পাওয়া যায়নি' : 'No conversations found'),
      message: hasNoConversations
          ? (AppLanguage.isBangla ? 'বিক্রেতার সঙ্গে কথা শুরু করতে মার্কেটপ্লেসের কোনো উপকরণ খুলে চ্যাটে চাপ দিন।' : 'Open a marketplace material and tap Chat to start talking with its seller.')
          : (AppLanguage.isBangla ? 'অন্য ব্যক্তি, উপকরণ, ক্যাটাগরি বা মেসেজ খুঁজে দেখুন।' : 'Try another person, material, category or message.'),
    );
  }

  Widget _centerState({
    required IconData icon,
    required String title,
    required String message,
    bool danger = false,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: FadeTransition(
          opacity: _pageFade,
          child: SlideTransition(
            position: _pageSlide,
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _floatAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(
                        0,
                        _floatAnimation.value * 0.55,
                      ),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: danger
                          ? _dangerLight
                          : _softOlive,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: danger
                            ? _danger.withValues(
                                alpha: 0.12,
                              )
                            : _border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepOlive.withValues(
                            alpha: 0.05,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: 39,
                      color: danger
                          ? _danger
                          : _olive,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.55,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 7,
      ),
      child: _PressableScale(
        onTap: onTap,
        pressedScale: 0.985,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: danger
                ? _dangerLight.withValues(alpha: 0.58)
                : _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: danger
                  ? _danger.withValues(alpha: 0.12)
                  : _border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: danger
                      ? _dangerLight
                      : _softOlive,
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: danger
                      ? _danger
                      : _olive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: danger
                            ? _danger
                            : _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: danger
                    ? _danger.withValues(alpha: 0.65)
                    : _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Conversation {
  final String conversationId;
  final String listingId;
  final String otherUserId;
  final String otherUserName;
  final String itemTitle;
  final String lastMessage;
  final int itemPrice;
  final int unreadCount;
  final String category;
  final List<String> imageUrls;
  final dynamic lastMessageAt;
  final String lastMessageSenderId;

  const _Conversation({
    required this.conversationId,
    required this.listingId,
    required this.otherUserId,
    required this.otherUserName,
    required this.itemTitle,
    required this.lastMessage,
    required this.itemPrice,
    required this.unreadCount,
    required this.category,
    required this.imageUrls,
    required this.lastMessageAt,
    required this.lastMessageSenderId,
  });
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.pressedScale = 0.97,
  });

  @override
  State<_PressableScale> createState() =>
      _PressableScaleState();
}

class _PressableScaleState
    extends State<_PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;

    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        _setPressed(true);
      },
      onTapCancel: () {
        _setPressed(false);
      },
      onTapUp: (_) {
        _setPressed(false);
      },
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed
            ? widget.pressedScale
            : 1,
        duration: const Duration(
          milliseconds: 125,
        ),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}