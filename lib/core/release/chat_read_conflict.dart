/// A read acknowledgement must not consume a message that arrived after
/// the UI snapshot. Firestore timestamps are compared without truncation.
class ChatReadConflict {
  static bool matchesDisplayed(Map<String, dynamic> conversation,
      Map<String, dynamic> message) {
    final stamp = message['createdAt'];
    final sender = message['senderId'];
    final text = message['text'];
    return stamp != null && sender is String && sender.isNotEmpty &&
        text is String && conversation['lastMessageAt'] == stamp &&
        conversation['lastMessageSenderId'] == sender &&
        conversation['lastMessage'] == text;
  }
}
