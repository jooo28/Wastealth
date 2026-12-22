/// Document shapes that `firestore.rules` validates field by field.
///
/// The app and the rules must be released together. Keeping these payloads in
/// one place lets `test/write_shapes_rules_test.dart` compare them with the
/// key lists in `firestore.rules`, so a change to one without the other fails
/// in CI instead of in production.
///
/// [timestamp] is `FieldValue.serverTimestamp()` in the app; the rules require
/// server time for every timestamp in these documents.
class WriteShapes {
  WriteShapes._();

  // Limits shared with firestore.rules (validListingCreate,
  // validConversationCreate and the message create rule).
  static const maxSellerName = 120;
  static const maxTitle = 150;
  static const maxCategory = 60;
  static const maxDescription = 2000;
  static const maxLocation = 200;
  static const maxImages = 5;
  static const maxMessage = 2000;

  static String clamp(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);

  /// A new marketplace listing. No seller email or phone number: listings are
  /// readable by every signed-in account. Buyers contact sellers in the chat.
  static Map<String, dynamic> listingCreate({
    required String listingId,
    required String sellerId,
    required String sellerName,
    required String title,
    required String category,
    required String description,
    required num quantity,
    required String unit,
    required num price,
    required String condition,
    required String location,
    required bool negotiable,
    required bool pickupAvailable,
    required bool deliveryAvailable,
    required List<String> imageUrls,
    required Object timestamp,
  }) =>
      {
        'listingId': listingId,
        'sellerId': sellerId,
        'sellerName': clamp(sellerName, maxSellerName),
        'title': title,
        'category': category,
        'description': description,
        'quantity': quantity,
        'initialQuantity': quantity,
        'availableQuantity': quantity,
        'unit': unit,
        'price': price,
        'priceType': 'unit',
        'condition': condition,
        'location': location,
        'negotiable': negotiable,
        'pickupAvailable': pickupAvailable,
        'deliveryAvailable': deliveryAvailable,
        'imageUrls': imageUrls,
        'status': 'active',
        'createdAt': timestamp,
        'updatedAt': timestamp,
      };

  /// Fields written on every market chat message to the conversation:
  /// on create (merged into [conversationCreate]) and on each reply.
  static Map<String, dynamic> conversationMessageFields({
    required String text,
    required String senderId,
    required Object buyerUnreadCount,
    required Object sellerUnreadCount,
    required Object timestamp,
  }) =>
      {
        'lastMessage': text,
        'lastMessageSenderId': senderId,
        'lastMessageAt': timestamp,
        'buyerUnreadCount': buyerUnreadCount,
        'sellerUnreadCount': sellerUnreadCount,
        'updatedAt': timestamp,
      };

  /// The first message of a buyer about a listing creates the conversation.
  /// Its ID must be `<listingId>_<sorted buyer/seller uids>`.
  static Map<String, dynamic> conversationCreate({
    required String conversationId,
    required String listingId,
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    required String itemTitle,
    required Object? itemPrice,
    required String category,
    required List<String> imageUrls,
    required Object timestamp,
    required Map<String, dynamic> messageFields,
  }) =>
      {
        'conversationId': conversationId,
        'listingId': listingId,
        'participantIds': [buyerId, sellerId],
        'buyerId': buyerId,
        'buyerName': clamp(buyerName, maxSellerName),
        'sellerId': sellerId,
        'sellerName': clamp(sellerName, maxSellerName),
        'itemTitle': clamp(itemTitle, maxTitle),
        'itemPrice': itemPrice,
        'category': clamp(category, maxCategory),
        'imageUrls': imageUrls.take(maxImages).toList(),
        'createdAt': timestamp,
        ...messageFields,
      };

  static String conversationId(String listingId, String a, String b) {
    final pair = [a, b]..sort();
    return '${listingId}_${pair[0]}_${pair[1]}';
  }

  /// Messages are immutable once written.
  static Map<String, dynamic> messageCreate({
    required String messageId,
    required String conversationId,
    required String senderId,
    required String receiverId,
    required String text,
    required Object timestamp,
  }) =>
      {
        'messageId': messageId,
        'conversationId': conversationId,
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'type': 'text',
        'createdAt': timestamp,
      };
}
