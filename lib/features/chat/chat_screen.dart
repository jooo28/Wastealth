import '../../core/release/pending_operation.dart';
import '../../core/release/chat_read_conflict.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/chat_write_quota.dart';
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../safety/safety_screen.dart';
import '../../core/widgets/message_send_guard.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';
import 'dart:async';
import '../../core/notifications/notification_event_service.dart';
import '../../core/localization/app_language.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/release/write_shapes.dart';
import '../../core/localization/localized_text.dart';

class ChatScreen extends StatefulWidget {
  final String sellerName;
  final String itemTitle;
  final int itemPrice;

  final String? conversationId;
  final String? listingId;
  final String? otherUserId;

  const ChatScreen({
    super.key,
    required this.sellerName,
    required this.itemTitle,
    required this.itemPrice,
    this.conversationId,
    this.listingId,
    this.otherUserId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9C514B);
  static Color get _dangerLight => AppAppearance.color(0xFFF1D9D3);

  final TextEditingController messageController =
      TextEditingController();

  final ScrollController scrollController =
      ScrollController();

  late final AnimationController _animationController;
  late final AnimationController _floatController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _floatAnimation;

  bool _isSending = false;
  final _sendGuard = MessageSendGuard();
  late final String? _chatUid;
  StreamSubscription<User?>? _chatAuth;
  int _messageLimit = 100;
  String? _messageStreamId, _lastDisplayedMessage;
  int? _streamLimit;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _messageStream;
  bool _loadingEarlier = false;

  Stream<QuerySnapshot<Map<String, dynamic>>> _messagesFor(String id) {
    if (_messageStream == null || _messageStreamId != id || _streamLimit != _messageLimit) {
      if (_messageStreamId != id) {
        _messageLimit = 100;
        _lastDisplayedMessage = null;
      }
      _messageStreamId = id;
      _streamLimit = _messageLimit;
      _messageStream = FirebaseFirestore.instance.collection('conversations').doc(id)
          .collection('messages').orderBy('createdAt').limitToLast(_messageLimit)
          .snapshots(includeMetadataChanges: true);
    }
    return _messageStream!;
  }
  bool _isPreparing = false;
  // A new conversation has no parent document until its first message.
  // Do not query the protected messages subcollection before that point.
  bool _conversationReady = false;

  String? _resolvedConversationId;
  String? _resolvedOtherUserId;
  String _resolvedOtherUserName = '';
  String _resolvedItemTitle = '';
  int _resolvedItemPrice = 0;

  @override
  void initState() {
    super.initState();

    _chatUid = FirebaseAuth.instance.currentUser?.uid;
    _chatAuth = FirebaseAuth.instance.authStateChanges().listen((_) {
      if (mounted) setState(() {});
    });
    _resolvedConversationId = _clean(widget.conversationId);
    _resolvedOtherUserId = _clean(widget.otherUserId);
    _resolvedOtherUserName = widget.sellerName.trim();
    _resolvedItemTitle = widget.itemTitle.trim();
    _resolvedItemPrice = widget.itemPrice;

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(
        0,
        0.82,
        curve: Curves.easeOutCubic,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatAnimation = Tween<double>(
      begin: -2,
      end: 2,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
    _floatController.repeat(reverse: true);

    _prepareConversation();
  }

  @override
  void dispose() {
    _chatAuth?.cancel();
    messageController.dispose();
    scrollController.dispose();
    _animationController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  String? _clean(String? value) {
    final String cleaned = value?.trim() ?? '';

    if (cleaned.isEmpty) {
      return null;
    }

    return cleaned;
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

  Future<void> _prepareConversation() async {
    if (_isPreparing) return;

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    final String? existingConversationId =
        _resolvedConversationId;

    if (existingConversationId != null) {
      await _checkConversationReady(existingConversationId);
      if (_conversationReady) {
        await _loadConversationInformation(existingConversationId);
      }
      return;
    }

    final String? listingId = _clean(widget.listingId);
    final String? otherUserId = _resolvedOtherUserId;

    if (listingId == null || otherUserId == null) {
      return;
    }

    if (otherUserId == user.uid) {
      return;
    }

    if (mounted) {
      setState(() {
        _isPreparing = true;
      });
    }

    try {
      final String conversationId = _buildConversationId(
        listingId: listingId,
        firstUserId: user.uid,
        secondUserId: otherUserId,
      );

      _resolvedConversationId = conversationId;
      await _checkConversationReady(conversationId);
      if (_conversationReady) {
        await _loadConversationInformation(conversationId);
      }
    } catch (_) {
      // The conversation can still be created
      // when the first message is sent.
    } finally {
      if (mounted) {
        setState(() {
          _isPreparing = false;
        });
      }
    }
  }

  Future<void> _checkConversationReady(String conversationId) async {
    bool exists = false;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('conversations')
          .doc(conversationId)
          .get();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      exists = snapshot.exists &&
          uid != null &&
          _stringList(snapshot.data()?['participantIds']).contains(uid);
    } on FirebaseException catch (e) {
      // Firestore may deny reading a nonexistent document when rules
      // require membership in resource.data.participantIds.
      if (e.code != 'permission-denied') rethrow;
    }
    if (mounted) {
      setState(() => _conversationReady = exists);
    }
  }

  String _buildConversationId({
    required String listingId,
    required String firstUserId,
    required String secondUserId,
  }) {
    final List<String> userIds = [
      firstUserId,
      secondUserId,
    ]..sort();

    return '${listingId}_${userIds[0]}_${userIds[1]}';
  }

  Future<void> _loadConversationInformation(
    String conversationId,
  ) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('conversations')
              .doc(conversationId)
              .get();

      final Map<String, dynamic>? data = snapshot.data();

      if (data == null || !mounted || FirebaseAuth.instance.currentUser?.uid != _chatUid) {
        return;
      }

      final User? currentUser =
          FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        return;
      }

      final List<String> participantIds =
          _stringList(data['participantIds']);

      if (!participantIds.contains(currentUser.uid)) {
        return;
      }

      final String buyerId =
          (data['buyerId'] ?? '').toString().trim();

      final String sellerId =
          (data['sellerId'] ?? '').toString().trim();

      String otherUserId = '';

      if (currentUser.uid == buyerId) {
        otherUserId = sellerId;
      } else if (currentUser.uid == sellerId) {
        otherUserId = buyerId;
      }

      String otherUserName = _resolvedOtherUserName;

      if (otherUserId.isNotEmpty) {
        try {
          final DocumentSnapshot<Map<String, dynamic>>
              userSnapshot =
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(otherUserId)
                  .get();

          final String firestoreName =
              (userSnapshot.data()?['fullName'] ?? '')
                  .toString()
                  .trim();

          if (firestoreName.isNotEmpty) {
            otherUserName = firestoreName;
          }
        } catch (_) {
          // Keep denormalized conversation name.
        }
      }

      final String itemTitle =
          (data['itemTitle'] ?? '').toString().trim();

      final num? rawPrice = data['itemPrice'] is num
          ? data['itemPrice'] as num
          : num.tryParse(
              (data['itemPrice'] ?? '').toString(),
            );

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != _chatUid) return;

      setState(() {
        if (otherUserId.isNotEmpty) {
          _resolvedOtherUserId = otherUserId;
        }

        if (otherUserName.isNotEmpty) {
          _resolvedOtherUserName = otherUserName;
        }

        if (itemTitle.isNotEmpty) {
          _resolvedItemTitle = itemTitle;
        }

        if (rawPrice != null) {
          _resolvedItemPrice = rawPrice.round();
        }
      });
    } catch (_) {
      // Keep constructor information.
    }
  }

  Future<void> _markConversationAsRead(Map<String, dynamic> displayed) async {
    final uid = _chatUid;
    final conversationId = _resolvedConversationId;
    if (uid == null || conversationId == null ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }
    final ref = FirebaseFirestore.instance.collection('conversations').doc(conversationId);
    try {
      await OnlineMutation.run(uid, (tx) async {
        final data = (await tx.get(ref)).data();
        if (data == null || !ChatReadConflict.matchesDisplayed(data, displayed)) return;
        final String field;
        if (data['buyerId'] == uid) {
          field = 'buyerUnreadCount';
        } else if (data['sellerId'] == uid) {
          field = 'sellerUnreadCount';
        } else {
          return;
        }
        if (data[field] != 0) {
          tx.update(ref, {field: 0, 'updatedAt': FieldValue.serverTimestamp()});
        }
      });
    } catch (_) {
      // Offline or changed records remain unread until a confirmed message is displayed.
    }
  }

  Future<Map<String, dynamic>?> _loadListing() async {
    final String? listingId = _clean(widget.listingId);

    if (listingId == null) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await FirebaseFirestore.instance
            .collection('listings')
            .doc(listingId)
            .get(const GetOptions(source: Source.server));

    return snapshot.data();
  }

  Future<Map<String, dynamic>> _currentUserData(
    User user,
  ) async {
    String name = user.displayName?.trim() ?? '';
    String email = user.email?.trim() ?? '';

    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      final Map<String, dynamic>? data = snapshot.data();

      if (data != null) {
        final String firestoreName =
            (data['fullName'] ?? '').toString().trim();

        final String firestoreEmail =
            (data['email'] ?? '').toString().trim();

        if (firestoreName.isNotEmpty) {
          name = firestoreName;
        }

        if (firestoreEmail.isNotEmpty) {
          email = firestoreEmail;
        }
      }
    } catch (_) {
      // Firebase Auth information is enough as fallback.
    }

    if (name.isEmpty) {
      name = 'Wastealth User';
    }

    return {
      'name': name,
      'email': email,
    };
  }

  // Firestore rules deliberately deny reading a conversation that does not
  // exist yet (there is no participantIds field to authorize the read).
  // Treat that specific denial as an absent conversation; the subsequent
  // atomic batch is still fully checked by Firestore create/message rules.
  Future<Map<String, dynamic>?> _readConversationForSend(String id) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('conversations').doc(id).get(const GetOptions(source: Source.server));
      return snapshot.data();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  Future<void> _sendMessage() async {
    if (_isSending) {
      return;
    }

    final String text = messageController.text.trim();

    if (text.isEmpty || text.length > 2000) {
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != _chatUid) {
      _showMessage(
        'Please log in to send messages.',
      );
      return;
    }

    if (!_sendGuard.tryStart()) {
      _showMessage(AppLanguage.isBangla ? 'আবার পাঠানোর আগে একটু অপেক্ষা করুন।' : 'Wait briefly before sending again.');
      return;
    }

    String? conversationId = _resolvedConversationId;
    String? listingId = _clean(widget.listingId);
    String? otherUserId = _resolvedOtherUserId;

    Map<String, dynamic>? existingConversationData;

    setState(() {
      _isSending = true;
    });

    try {
      if (conversationId != null) {
        existingConversationData =
            await _readConversationForSend(conversationId);

        if (existingConversationData != null) {
          listingId =
              (existingConversationData['listingId'] ??
                      listingId ??
                      '')
                  .toString()
                  .trim();

          final String buyerId =
              (existingConversationData['buyerId'] ?? '')
                  .toString()
                  .trim();

          final String sellerId =
              (existingConversationData['sellerId'] ?? '')
                  .toString()
                  .trim();

          if (user.uid == buyerId) {
            otherUserId = sellerId;
          } else if (user.uid == sellerId) {
            otherUserId = buyerId;
          } else {
            throw Exception(
              'You are not a participant in this conversation.',
            );
          }
        }
      }

      if (listingId == null || listingId.isEmpty) {
        throw Exception(
          'This chat is not connected to a marketplace listing.',
        );
      }

      Map<String, dynamic>? listingData;

      if (existingConversationData == null) {
        listingData = await _loadListing();

        if (listingData == null) {
          throw Exception(
            'The marketplace listing could not be found.',
          );
        }

        final String sellerId =
            (listingData['sellerId'] ?? '')
                .toString()
                .trim();

        if (sellerId.isEmpty) {
          throw Exception(
            'Seller information is unavailable.',
          );
        }

        if (sellerId == user.uid) {
          throw Exception(
            'You cannot start a chat with yourself.',
          );
        }

        otherUserId = sellerId;

        conversationId = _buildConversationId(
          listingId: listingId,
          firstUserId: user.uid,
          secondUserId: sellerId,
        );

        _resolvedConversationId = conversationId;
        _resolvedOtherUserId = sellerId;
      }

      if (conversationId == null ||
          otherUserId == null ||
          otherUserId.isEmpty) {
        throw Exception(
          'Unable to identify the conversation participants.',
        );
      }

      final Map<String, dynamic> senderData =
          await _currentUserData(user);

      String otherUserName = _resolvedOtherUserName;

      try {
        final DocumentSnapshot<Map<String, dynamic>>
            otherUserSnapshot =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(otherUserId)
                .get();

        final String firestoreName =
            (otherUserSnapshot.data()?['fullName'] ?? '')
                .toString()
                .trim();

        if (firestoreName.isNotEmpty) {
          otherUserName = firestoreName;
        }
      } catch (_) {
        // Existing denormalized name is sufficient.
      }

      String itemTitle = _resolvedItemTitle;
      int itemPrice = _resolvedItemPrice;
      String category = '';
      List<String> imageUrls = <String>[];

      if (listingData != null) {
        final String listingTitle =
            (listingData['title'] ?? '')
                .toString()
                .trim();

        if (listingTitle.isNotEmpty) {
          itemTitle = listingTitle;
        }

        final num? rawPrice = listingData['price'] is num
            ? listingData['price'] as num
            : num.tryParse(
                (listingData['price'] ?? '').toString(),
              );

        if (rawPrice != null) {
          itemPrice = rawPrice.round();
        }

        category =
            (listingData['category'] ?? '')
                .toString()
                .trim();

        imageUrls = _stringList(
          listingData['imageUrls'],
        );
      } else if (existingConversationData != null) {
        category =
            (existingConversationData['category'] ?? '')
                .toString()
                .trim();

        imageUrls = _stringList(
          existingConversationData['imageUrls'],
        );
      }

      final DocumentReference<Map<String, dynamic>>
          conversationReference =
          FirebaseFirestore.instance
              .collection('conversations')
              .doc(conversationId);

      final messageCollection = conversationReference.collection('messages');

      final Map<String, dynamic>? currentConversation =
          await _readConversationForSend(conversationId);

      String buyerId = user.uid;
      String sellerId = otherUserId;
      String buyerName = senderData['name'].toString();
      String sellerName = otherUserName;

      if (currentConversation != null) {
        buyerId =
            (currentConversation['buyerId'] ?? '')
                .toString()
                .trim();

        sellerId =
            (currentConversation['sellerId'] ?? '')
                .toString()
                .trim();

        buyerName =
            (currentConversation['buyerName'] ?? '')
                .toString()
                .trim();

        sellerName =
            (currentConversation['sellerName'] ?? '')
                .toString()
                .trim();

        if (buyerId.isEmpty || sellerId.isEmpty) {
          throw Exception(
            'Conversation participant information is incomplete.',
          );
        }

        if (user.uid != buyerId &&
            user.uid != sellerId) {
          throw Exception(
            'You are not a participant in this conversation.',
          );
        }
      }

      final bool senderIsBuyer = user.uid == buyerId;

      // Atomic increments prevent concurrent sends from overwriting
      // one another's unread counts.
      final Object buyerUnreadCount = senderIsBuyer
          ? 0
          : FieldValue.increment(1);

      final Object sellerUnreadCount = senderIsBuyer
          ? FieldValue.increment(1)
          : 0;

      final db = FirebaseFirestore.instance;
      final receipt = await PendingOperation.run<(bool, String)>(
        project: db.app.options.projectId, uid: user.uid,
        scope: ['market-chat', conversationReference.id],
        newId: () => messageCollection.doc().id,
        submit: (id) async {
      final messageReference = messageCollection.doc(id);
      final outcome = await db.runTransaction<int>((tx) async {
        await tx.get(db.collection('users').doc(user.uid));
        OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
        final messageFields = WriteShapes.conversationMessageFields(
          text: text,
          senderId: user.uid,
          buyerUnreadCount: buyerUnreadCount,
          sellerUnreadCount: sellerUnreadCount,
          timestamp: FieldValue.serverTimestamp(),
        );
        if (currentConversation != null) {
          final fresh = await OnlineMutation.read(tx, conversationReference);
          OnlineMutation.expectFields(fresh, currentConversation,
              ['buyerId', 'sellerId', 'listingId']);
          final already = (await tx.get(messageReference)).data();
          if (already != null) {
            return PendingOperation.matchesExisting(already, {'senderId': user.uid, 'conversationId': conversationReference.id, 'messageId': id}, {'text': text}) ? 0 : 2;
          }
          // Do not overwrite conversation metadata from a stale cached view.
          tx.update(conversationReference, messageFields);
        } else {
          // Current rules forbid reading a missing marketplace conversation.
          // A simultaneous first create is rejected by immutable createdAt/identity
          // rules; the same ID can be reviewed and retried on reconnect.
          // Denormalized display fields are clamped to the limits enforced by
          // the conversation create rule (legacy listings may exceed them).
          tx.set(conversationReference, WriteShapes.conversationCreate(
            conversationId: conversationReference.id,
            listingId: listingId ?? '',
            buyerId: buyerId,
            buyerName: buyerName,
            sellerId: sellerId,
            sellerName: sellerName,
            itemTitle: itemTitle,
            itemPrice: itemPrice,
            category: category,
            imageUrls: imageUrls,
            timestamp: FieldValue.serverTimestamp(),
            messageFields: messageFields,
          ));
        }

      tx.set(
        messageReference,
        WriteShapes.messageCreate(
          messageId: messageReference.id,
          conversationId: conversationReference.id,
          senderId: user.uid,
          receiverId: otherUserId!,
          text: text,
          timestamp: FieldValue.serverTimestamp(),
        ),
      );

      ChatWriteQuota.attach(tx, db, user.uid, 'market', conversationReference.id, messageReference.id);
      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      return 1;
      });
      if (outcome == 2) throw const PreviousOperationCommitted();
      return (outcome == 1, id);
        },
      );
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      if (mounted) {
        setState(() => _conversationReady = true);
      }
      if (receipt.$1) {
        unawaited(NotificationEventService.send(
          kind: 'chat', documentId: '$conversationId/${receipt.$2}',
        ));
      } else if (mounted) {
        _showMessage(AppLanguage.isBangla ? 'আগের বার্তা সার্ভারে নিশ্চিত হয়েছে।' : 'Previous message confirmed on the server.');
      }

      if (!mounted) return;

      if (messageController.text.trim() == text) {
        messageController.clear();
      }

      setState(() {
        _resolvedConversationId = conversationId;
        _resolvedOtherUserId = otherUserId;

        if (otherUserName.isNotEmpty) {
          _resolvedOtherUserName = otherUserName;
        }

        if (itemTitle.isNotEmpty) {
          _resolvedItemTitle = itemTitle;
        }

        _resolvedItemPrice = itemPrice;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    } on PreviousOperationCommitted {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == user.uid) {
        _showMessage(AppLanguage.isBangla ? 'আগের বার্তা পাঠানো হয়েছিল। দেখে আবার পাঠান।' : 'The previous message was sent. Review it before sending again.');
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to send this message.',
        );
      } else {
        _showMessage(
          (AppLanguage.isBangla ? 'Unable to send the message.' : (e.message ?? 'Unable to send the message.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      final String message = e.toString().replaceFirst(
            'Exception: ',
            '',
          );

      _showMessage(message);
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    if (!scrollController.hasClients) {
      return;
    }

    scrollController.animateTo(
      scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) {
      return '';
    }

    final TimeOfDay time =
        TimeOfDay.fromDateTime(timestamp.toDate());

    final int hour =
        time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final String minute =
        time.minute.toString().padLeft(2, '0');

    final String period =
        time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) {
      return '';
    }

    final DateTime date = timestamp.toDate();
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

    final int difference =
        today.difference(messageDay).inDays;

    if (difference == 0) {
      return 'Today';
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

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.30).clamp(0.0, 1.0);

    final Animation<double> fade = CurvedAnimation(
      parent: _animationController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    final Animation<Offset> slide =
        Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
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

  void _showMoreOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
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
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 22),
                AnimatedBuilder(
                  animation: _floatAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(
                        0,
                        _floatAnimation.value * 0.45,
                      ),
                      child: child,
                    );
                  },
                  child: Container(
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
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _resolvedOtherUserName.isEmpty
                      ? 'Marketplace conversation'
                      : _resolvedOtherUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  (AppLanguage.isBangla ? 'কথোপকথন নিয়ন্ত্রণ' : 'Conversation controls'),
                  style: TextStyle(
                    fontSize: 9.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 18),
                _optionTile(
                  icon: Icons.person_outline_rounded,
                  title: 'User profile',
                  subtitle:
                      'Profile shortcut is not connected here yet',
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _showMessage(
                      'Public profile connection will be added separately.',
                    );
                  },
                ),
                _optionTile(
                  icon: Icons.notifications_off_outlined,
                  title: 'Mute conversation',
                  subtitle:
                      'Not available in the current MVP',
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _showMessage(
                      'Mute controls are not included in the text-chat MVP.',
                    );
                  },
                ),
                _optionTile(
                  icon: Icons.report_outlined,
                  title: 'Report conversation',
                  subtitle:
                      'Moderation tools will be added separately',
                  danger: true,
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _showMessage(
                      'Reporting will be added as a separate moderation feature.',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAttachmentOptions() {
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
                    borderRadius: BorderRadius.circular(20),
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
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepOlive.withValues(
                            alpha: 0.06,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.textsms_outlined,
                      color: _olive,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  (AppLanguage.isBangla ? 'টেক্সট চ্যাট' : 'Text chat'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 7),
                 Text(
                  'Photo, camera and location sharing are not included in the current MVP. You can send text messages in real time.',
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
                    (AppLanguage.isBangla ? 'রিয়েল-টাইম টেক্সট মেসেজ চালু আছে' : 'Realtime text messaging is active'),
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: _olive,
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

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? user =
        FirebaseAuth.instance.currentUser;
    if (user?.uid != _chatUid) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(AppLanguage.isBangla
          ? 'অ্যাকাউন্ট বদলেছে। চ্যাটটি আবার খুলুন।' : 'Account changed. Reopen this chat.')));
    }

    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              children: [
                _staggeredSection(
                  start: 0.02,
                  child: _buildHeader(),
                ),
                _staggeredSection(
                  start: 0.11,
                  child: _buildItemCard(),
                ),
                Expanded(
                  child: user == null
                      ? _buildSignedOutState()
                      : _buildMessages(user),
                ),
                _staggeredSection(
                  start: 0.22,
                  child: _buildMessageInput(
                    user != null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final String displayName =
        _resolvedOtherUserName.trim().isEmpty
            ? UiTranslations.translate('Marketplace User')
            : _resolvedOtherUserName;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        14,
        11,
        14,
        7,
      ),
      child: Row(
        children: [
          _PressableScale(
            onTap: () {
              Navigator.pop(context);
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepOlive.withValues(
                      alpha: 0.045,
                    ),
                    blurRadius: 13,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: _deepOlive,
              ),
            ),
          ),
          const SizedBox(width: 11),
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  0,
                  _floatAnimation.value * 0.35,
                ),
                child: child,
              );
            },
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: _softOlive,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: _olive,
                size: 21,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text.raw(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 250),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: _isPreparing
                            ? _warmGold
                            : _olive,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _isPreparing
                            ? 'Preparing conversation...'
                            : 'Marketplace chat',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: _mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_resolvedOtherUserId != null && _resolvedOtherUserId!.isNotEmpty)
            SafetyActions(kind: _resolvedConversationId == null ? 'student' : 'chat', target: _resolvedConversationId ?? _resolvedOtherUserId!, peer: _resolvedOtherUserId),
          _PressableScale(
            onTap: _showMoreOptions,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                color: _deepOlive,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard() {
    final String title =
        _resolvedItemTitle.trim().isEmpty
            ? 'Marketplace Material'
            : _resolvedItemTitle;

    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.24,
          ),
          child: child,
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          17,
          8,
          17,
          8,
        ),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: _deepOlive,
          borderRadius: BorderRadius.circular(23),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.14,
              ),
              blurRadius: 23,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -16,
              bottom: -30,
              child: Icon(
                Icons.recycling_rounded,
                size: 96,
                color: _surface.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
            Positioned(
              right: 55,
              top: -35,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _warmGold.withValues(
                    alpha: 0.055,
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 53,
                  height: 53,
                  decoration: BoxDecoration(
                    color: _surface.withValues(
                      alpha: 0.09,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: _surface.withValues(
                        alpha: 0.06,
                      ),
                    ),
                  ),
                  child: Icon(
                    Icons.recycling_rounded,
                    color: _softOlive,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        (AppLanguage.isBangla ? 'আলোচনার উপকরণ' : 'DISCUSSING MATERIAL'),
                        style: TextStyle(
                          fontSize: 7,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                          color: _warmGold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _surface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (AppLanguage.isBangla ? 'এই তালিকার উপকরণ নিয়েই আলোচনা করুন' : 'Keep the exchange focused on this listing'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8.5,
                          color: AppAppearance.color(0xFFD6D2C5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _surface.withValues(
                      alpha: 0.09,
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _surface.withValues(
                        alpha: 0.06,
                      ),
                    ),
                  ),
                  child: Text(
                    '৳$_resolvedItemPrice',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _surface,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages(User user) {
    final String? conversationId =
        _resolvedConversationId;

    if (_isPreparing) {
      return _buildLoadingState();
    }

    if (conversationId == null || !_conversationReady) {
      return _buildEmptyChatState();
    }

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _messagesFor(conversationId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildChatError(
            'Unable to load data. Please try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.data?.metadata.isFromCache == true ||
            FirebaseAuth.instance.currentUser?.uid != user.uid || user.uid != _chatUid) {
          return Center(child: Text(AppLanguage.isBangla
              ? 'বার্তার অপেক্ষায়…' : 'Waiting for messages…'));
        }

        final List<
                QueryDocumentSnapshot<
                    Map<String, dynamic>>>
            documents = snapshot.data?.docs ?? [];

        if (documents.isEmpty) {
          return _buildEmptyChatState();
        }

        final newest = documents.last.id;
        if (_loadingEarlier || _lastDisplayedMessage != newest) {
          final earlier = _loadingEarlier;
          _loadingEarlier = false;
          _lastDisplayedMessage = newest;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !scrollController.hasClients || FirebaseAuth.instance.currentUser?.uid != _chatUid) return;
            scrollController.jumpTo(earlier ? 0 : scrollController.position.maxScrollExtent);
          });
        }
        if (snapshot.data?.metadata.hasPendingWrites == false) {
          final displayed = documents.last.data();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && (ModalRoute.of(context)?.isCurrent ?? false) &&
                FirebaseAuth.instance.currentUser?.uid == _chatUid) {
              unawaited(_markConversationAsRead(displayed));
            }
          });
        }

        return Column(children: [
          if (documents.length >= _messageLimit)
            TextButton.icon(onPressed: () => setState(() {
              _loadingEarlier = true;
              _messageLimit += 100;
            }), icon: const Icon(Icons.history), label: Text(AppLanguage.isBangla ? 'আগের বার্তা দেখুন' : 'Load earlier messages')),
          Expanded(child: ListView.builder(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            17,
            9,
            17,
            16,
          ),
          itemCount: documents.length,
          itemBuilder: (context, index) {
            final Map<String, dynamic> data =
                documents[index].data();

            final String text =
                (data['text'] ?? '').toString();

            final String senderId =
                (data['senderId'] ?? '').toString();

            final Timestamp? timestamp =
                data['createdAt'] is Timestamp
                    ? data['createdAt'] as Timestamp
                    : null;

            final bool isMe = senderId == user.uid;

            final String currentDate =
                _formatDate(timestamp);

            String previousDate = '';

            if (index > 0) {
              final dynamic previousTimestamp =
                  documents[index - 1]
                      .data()['createdAt'];

              if (previousTimestamp is Timestamp) {
                previousDate =
                    _formatDate(previousTimestamp);
              }
            }

            final bool showDate =
                currentDate.isNotEmpty &&
                    currentDate != previousDate;

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: 1,
              ),
              duration: Duration(
                milliseconds:
                    260 + ((index % 6) * 35),
              ),
              curve: Curves.easeOutCubic,
              builder: (
                context,
                value,
                child,
              ) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      8 * (1 - value),
                    ),
                    child: child,
                  ),
                );
              },
              child: Column(
                children: [
                  if (showDate)
                    _buildDateDivider(currentDate),
                  _buildMessageBubble(
                    text: text,
                    isMe: isMe,
                    time: _formatTime(timestamp),
                  ),
                ],
              ),
            );
          },
        )),
        ]);
      },
    );
  }

  Widget _buildMessageBubble({
    required String text,
    required bool isMe,
    required String time,
  }) {
    return Align(
      alignment: isMe
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.of(context).size.width * 0.76,
        ),
        margin: const EdgeInsets.only(
          bottom: 10,
        ),
        padding: const EdgeInsets.fromLTRB(
          14,
          10,
          14,
          8,
        ),
        decoration: BoxDecoration(
          color: isMe ? _olive : _surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(
              isMe ? 20 : 6,
            ),
            bottomRight: Radius.circular(
              isMe ? 6 : 20,
            ),
          ),
          border: isMe
              ? null
              : Border.all(
                  color: _border,
                ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: isMe ? 0.075 : 0.035,
              ),
              blurRadius: isMe ? 12 : 9,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text.raw(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: isMe
                    ? _surface
                    : _deepOlive,
              ),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 7.8,
                      color: isMe
                          ? _surface.withValues(
                              alpha: 0.70,
                            )
                          : _mutedText,
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.done_all_rounded,
                      size: 12,
                      color: _surface.withValues(
                        alpha: 0.72,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateDivider(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
      ),
      child: Row(
        children: [
           Expanded(
            child: Divider(
              endIndent: 10,
              color: _border,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: _paleOlive,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w600,
                color: _mutedText,
              ),
            ),
          ),
           Expanded(
            child: Divider(
              indent: 10,
              color: _border,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(
    bool isLoggedIn,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        13,
        10,
        13,
        11,
      ),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(
          top: BorderSide(
            color: _border,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(
              alpha: 0.045,
            ),
            blurRadius: 17,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.end,
          children: [
            _PressableScale(
              onTap: isLoggedIn
                  ? _showAttachmentOptions
                  : () {},
              child: Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: isLoggedIn
                      ? _paleOlive
                      : _sand.withValues(
                          alpha: 0.45,
                        ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _border,
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: 21,
                  color: isLoggedIn
                      ? _olive
                      : _mutedText,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: messageController,
                enabled:
                    isLoggedIn && !_isSending,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization:
                    TextCapitalization.sentences,
                onSubmitted: (_) {
                  if (isLoggedIn && !_isSending) {
                    _sendMessage();
                  }
                },
                style: TextStyle(
                  fontSize: 12.5,
                  color: _deepOlive,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: UiTranslations.translate(isLoggedIn
                      ? 'Write a message...'
                      : 'Login to message'),
                  hintStyle: TextStyle(
                    fontSize: 11.5,
                    color: _mutedText,
                  ),
                  filled: true,
                  fillColor: _background,
                  contentPadding:
                      const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(22),
                    borderSide: BorderSide(
                      color: _border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(22),
                    borderSide: BorderSide(
                      color: _olive,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _floatAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    0,
                    isLoggedIn
                        ? _floatAnimation.value * 0.35
                        : 0,
                  ),
                  child: child,
                );
              },
              child: _PressableScale(
                onTap: !isLoggedIn || _isSending
                    ? () {}
                    : _sendMessage,
                pressedScale: 0.92,
                child: AnimatedContainer(
                  duration:
                      const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: !isLoggedIn
                        ? _softOlive
                        : _olive,
                    shape: BoxShape.circle,
                    boxShadow: isLoggedIn
                        ? [
                            BoxShadow(
                              color: _olive.withValues(
                                alpha: 0.20,
                              ),
                              blurRadius: 14,
                              offset:
                                  const Offset(0, 5),
                            ),
                          ]
                        : const [],
                  ),
                  child: Center(
                    child: _isSending
                        ?  SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<
                                      Color>(
                                _surface,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.send_rounded,
                            size: 19,
                            color: _surface,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: AnimatedBuilder(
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
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(18),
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
                blurRadius: 17,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: CircularProgressIndicator(
            color: _olive,
            strokeWidth: 2.4,
          ),
        ),
      ),
    );
  }

  Widget _buildSignedOutState() {
    return _buildCenterState(
      icon: Icons.lock_outline_rounded,
      title: 'Login required',
      message:
          'Please log in to view and send marketplace messages.',
    );
  }

  Widget _buildEmptyChatState() {
    return _buildCenterState(
      icon: Icons.forum_outlined,
      title: 'Start the conversation',
      message:
          'Ask about material quality, quantity, price, pickup or delivery.',
    );
  }

  Widget _buildChatError(String error) {
    final String lower = error.toLowerCase();

    final bool permissionError =
        lower.contains('permission-denied') ||
            lower.contains(
              'permission_denied',
            );

    return _buildCenterState(
      icon: Icons.error_outline_rounded,
      title: permissionError
          ? 'Unable to access messages'
          : 'Unable to load messages',
      message: permissionError
          ? 'Your account does not currently have permission to read this conversation.'
          : 'Please check your internet connection and try again.',
      danger: true,
    );
  }

  Widget _buildCenterState({
    required IconData icon,
    required String title,
    required String message,
    bool danger = false,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                  width: 86,
                  height: 86,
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
                    size: 37,
                    color: danger
                        ? _danger
                        : _olive,
                  ),
                ),
              ),
              const SizedBox(height: 18),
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
                ? _dangerLight.withValues(
                    alpha: 0.58,
                  )
                : _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: danger
                  ? _danger.withValues(
                      alpha: 0.12,
                    )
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
                  borderRadius: BorderRadius.circular(13),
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
                        fontSize: 8.8,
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
                    ? _danger.withValues(
                        alpha: 0.65,
                      )
                    : _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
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