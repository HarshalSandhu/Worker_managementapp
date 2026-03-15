import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../features/chat/domain/conversation_model.dart';
import '../features/chat/domain/message_model.dart';

class ChatService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  static const String _conversationsCollection = 'conversations';
  static const String _messagesCollection = 'messages';

  Stream<List<ConversationModel>> getConversationsStream(String userId) {
    return _firestore
        .collection(_conversationsCollection)
        .where('participantIds', arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ConversationModel.fromFirestore(doc))
            .toList());
  }

  Stream<List<MessageModel>> getMessagesStream(String conversationId) {
    return _firestore
        .collection(_conversationsCollection)
        .doc(conversationId)
        .collection(_messagesCollection)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromFirestore(doc))
            .toList());
  }

  Future<ConversationModel?> getOrCreateConversation({
    required String currentUserId,
    required String currentUserName,
    required String otherUserId,
    required String otherUserName,
  }) async {
    try {
      final existingConversations = await _firestore
          .collection(_conversationsCollection)
          .where('participantIds', arrayContains: currentUserId)
          .get();

      for (final doc in existingConversations.docs) {
        final conversation = ConversationModel.fromFirestore(doc);
        if (conversation.participantIds.contains(otherUserId)) {
          return conversation;
        }
      }

      final conversationRef = _firestore.collection(_conversationsCollection).doc();
      final conversation = ConversationModel(
        id: conversationRef.id,
        participantIds: [currentUserId, otherUserId],
        participantNames: {
          currentUserId: currentUserName,
          otherUserId: otherUserName,
        },
        unreadCount: {currentUserId: 0, otherUserId: 0},
        createdAt: DateTime.now(),
      );

      await conversationRef.set(conversation.toFirestore());
      return conversation;
    } catch (e) {
      debugPrint('Error creating conversation: $e');
      return null;
    }
  }

  Future<ConversationModel?> getConversation(String conversationId) async {
    try {
      final doc = await _firestore
          .collection(_conversationsCollection)
          .doc(conversationId)
          .get();
      
      if (doc.exists) {
        return ConversationModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting conversation: $e');
      return null;
    }
  }

  Future<bool> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
    required String recipientId,
  }) async {
    try {
      final messageRef = _firestore
          .collection(_conversationsCollection)
          .doc(conversationId)
          .collection(_messagesCollection)
          .doc();

      final message = MessageModel(
        id: messageRef.id,
        senderId: senderId,
        senderName: senderName,
        text: text,
        timestamp: DateTime.now(),
        isRead: false,
      );

      await messageRef.set(message.toFirestore());

      await _firestore
          .collection(_conversationsCollection)
          .doc(conversationId)
          .update({
        'lastMessage': text,
        'lastMessageTime': Timestamp.fromDate(DateTime.now()),
        'lastSenderId': senderId,
        'unreadCount.$recipientId': FieldValue.increment(1),
      });

      return true;
    } catch (e) {
      debugPrint('Error sending message: $e');
      return false;
    }
  }

  Future<void> markMessagesAsRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection(_conversationsCollection)
          .doc(conversationId)
          .update({
        'unreadCount.$userId': 0,
      });

      final unreadMessages = await _firestore
          .collection(_conversationsCollection)
          .doc(conversationId)
          .collection(_messagesCollection)
          .where('isRead', isEqualTo: false)
          .where('senderId', isNotEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error marking messages as read: $e');
    }
  }

  Stream<int> getTotalUnreadCount(String userId) {
    return _firestore
        .collection(_conversationsCollection)
        .where('participantIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      int total = 0;
      for (final doc in snapshot.docs) {
        final conversation = ConversationModel.fromFirestore(doc);
        total += conversation.getUnreadCountForUser(userId);
      }
      return total;
    });
  }

  Future<List<ConversationModel>> getConversations(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_conversationsCollection)
          .where('participantIds', arrayContains: userId)
          .orderBy('lastMessageTime', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error getting conversations: $e');
      return [];
    }
  }
}
