import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/constants.dart';
import '../../models/user_model.dart';
import '../../models/goal_model.dart';
import '../../models/roadmap_model.dart';
import '../../models/task_model.dart';
import '../../models/document_model.dart';
import '../../models/message_model.dart';
import '../../models/progress_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== USER OPERATIONS ====================

  Future<void> createUserDocument({
    required String userId,
    required String email,
    required String name,
    String? photoUrl,
    String? profession,
    int availableTimePerDay = 60,
  }) async {
    final userData = UserModel(
      id: userId,
      email: email,
      name: name,
      photoUrl: photoUrl,
      profession: profession,
      availableTimePerDay: availableTimePerDay,
      createdAt: DateTime.now(),
      preferences: {},
    );

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .set(userData.toJson());
  }

  Future<UserModel?> getUserDocument(String userId) async {
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .get();

    if (!doc.exists) return null;
    return UserModel.fromJson(doc.data()!, doc.id);
  }

  Stream<UserModel?> getUserStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromJson(doc.data()!, doc.id);
    });
  }

  Future<void> updateUserDocument(String userId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set(updates, SetOptions(merge: true));
    } catch (e) {
      print('Error updating user document: $e');
      rethrow;
    }
  }

  Future<void> deleteUserData(String userId) async {
    final batch = _firestore.batch();

    // Delete user document
    batch.delete(_firestore.collection(AppConstants.usersCollection).doc(userId));

    // Delete user's goals
    final goals = await _firestore
        .collection(AppConstants.goalsCollection)
        .where('userId', isEqualTo: userId)
        .get();
    for (final doc in goals.docs) {
      batch.delete(doc.reference);
    }

    // Delete user's tasks
    final tasks = await _firestore
        .collection(AppConstants.tasksCollection)
        .where('userId', isEqualTo: userId)
        .get();
    for (final doc in tasks.docs) {
      batch.delete(doc.reference);
    }

    // Delete user's documents
    final documents = await _firestore
        .collection(AppConstants.documentsCollection)
        .where('userId', isEqualTo: userId)
        .get();
    for (final doc in documents.docs) {
      batch.delete(doc.reference);
    }

    // Delete user's conversations
    final conversations = await _firestore
        .collection(AppConstants.conversationsCollection)
        .where('userId', isEqualTo: userId)
        .get();
    for (final doc in conversations.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // ==================== GOAL OPERATIONS ====================

  Future<String> createGoal(GoalModel goal) async {
    final docRef = await _firestore
        .collection(AppConstants.goalsCollection)
        .add(goal.toJson());
    return docRef.id;
  }

  Future<GoalModel?> getGoal(String goalId) async {
    final doc = await _firestore
        .collection(AppConstants.goalsCollection)
        .doc(goalId)
        .get();

    if (!doc.exists) return null;
    return GoalModel.fromJson(doc.data()!, doc.id);
  }

  Stream<List<GoalModel>> getGoalsStream(String userId) {
    return _firestore
        .collection(AppConstants.goalsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GoalModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  Future<List<GoalModel>> getGoals(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.goalsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => GoalModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Future<void> updateGoal(String goalId, Map<String, dynamic> updates) async {
    updates['updatedAt'] = Timestamp.now();
    await _firestore
        .collection(AppConstants.goalsCollection)
        .doc(goalId)
        .update(updates);
  }

  Future<void> deleteGoal(String goalId) async {
    // Also delete associated roadmap
    final roadmaps = await _firestore
        .collection(AppConstants.roadmapsCollection)
        .where('goalId', isEqualTo: goalId)
        .get();

    final batch = _firestore.batch();
    batch.delete(_firestore.collection(AppConstants.goalsCollection).doc(goalId));
    for (final doc in roadmaps.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ==================== ROADMAP OPERATIONS ====================

  Future<String> createRoadmap(RoadmapModel roadmap) async {
    final docRef = await _firestore
        .collection(AppConstants.roadmapsCollection)
        .add(roadmap.toJson());
    return docRef.id;
  }

  Future<RoadmapModel?> getRoadmap(String goalId) async {
    final snapshot = await _firestore
        .collection(AppConstants.roadmapsCollection)
        .where('goalId', isEqualTo: goalId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return RoadmapModel.fromJson(snapshot.docs.first.data(), snapshot.docs.first.id);
  }

  Future<RoadmapModel?> getRoadmapById(String roadmapId) async {
    final doc = await _firestore
        .collection(AppConstants.roadmapsCollection)
        .doc(roadmapId)
        .get();

    if (!doc.exists) return null;
    return RoadmapModel.fromJson(doc.data()!, doc.id);
  }

  Stream<RoadmapModel?> getRoadmapStream(String goalId) {
    return _firestore
        .collection(AppConstants.roadmapsCollection)
        .where('goalId', isEqualTo: goalId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return RoadmapModel.fromJson(snapshot.docs.first.data(), snapshot.docs.first.id);
    });
  }

  Future<void> updateRoadmap(String roadmapId, Map<String, dynamic> updates) async {
    updates['updatedAt'] = Timestamp.now();
    await _firestore
        .collection(AppConstants.roadmapsCollection)
        .doc(roadmapId)
        .update(updates);
  }

  // ==================== TASK OPERATIONS ====================

  Future<String> createTask(TaskModel task) async {
    final docRef = await _firestore
        .collection(AppConstants.tasksCollection)
        .add(task.toJson());
    return docRef.id;
  }

  Future<TaskModel?> getTask(String taskId) async {
    final doc = await _firestore
        .collection(AppConstants.tasksCollection)
        .doc(taskId)
        .get();

    if (!doc.exists) return null;
    return TaskModel.fromJson(doc.data()!, doc.id);
  }

  Stream<List<TaskModel>> getTasksStream(String userId) {
    return _firestore
        .collection(AppConstants.tasksCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  Future<List<TaskModel>> getTasks(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.tasksCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => TaskModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Future<List<TaskModel>> getTodayTasks(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _firestore
        .collection(AppConstants.tasksCollection)
        .where('userId', isEqualTo: userId)
        .where('dueDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('dueDate', isLessThan: Timestamp.fromDate(endOfDay))
        .get();

    return snapshot.docs
        .map((doc) => TaskModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Stream<List<TaskModel>> getTodayTasksStream(String userId) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _firestore
        .collection(AppConstants.tasksCollection)
        .where('userId', isEqualTo: userId)
        .where('dueDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('dueDate', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  Future<void> updateTask(String taskId, Map<String, dynamic> updates) async {
    updates['updatedAt'] = Timestamp.now();
    await _firestore
        .collection(AppConstants.tasksCollection)
        .doc(taskId)
        .update(updates);
  }

  Future<void> markTaskComplete(String taskId, bool completed) async {
    await _firestore.collection(AppConstants.tasksCollection).doc(taskId).update({
      'status': completed ? 'completed' : 'todo',
      'completedAt': completed ? Timestamp.now() : null,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<void> deleteTask(String taskId) async {
    await _firestore.collection(AppConstants.tasksCollection).doc(taskId).delete();
  }

  // ==================== DOCUMENT OPERATIONS ====================

  Future<String> createDocument(DocumentModel document) async {
    final docRef = await _firestore
        .collection(AppConstants.documentsCollection)
        .add(document.toJson());
    return docRef.id;
  }

  Future<DocumentModel?> getDocument(String documentId) async {
    final doc = await _firestore
        .collection(AppConstants.documentsCollection)
        .doc(documentId)
        .get();

    if (!doc.exists) return null;
    return DocumentModel.fromJson(doc.data()!, doc.id);
  }

  Stream<List<DocumentModel>> getDocumentsStream(String userId) {
    return _firestore
        .collection(AppConstants.documentsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DocumentModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  Future<List<DocumentModel>> getDocuments(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.documentsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('uploadedAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => DocumentModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Future<void> updateDocument(String documentId, Map<String, dynamic> updates) async {
    updates['updatedAt'] = Timestamp.now();
    await _firestore
        .collection(AppConstants.documentsCollection)
        .doc(documentId)
        .update(updates);
  }

  Future<void> deleteDocument(String documentId) async {
    await _firestore.collection(AppConstants.documentsCollection).doc(documentId).delete();
  }

  // ==================== CONVERSATION OPERATIONS ====================

  Future<String> createConversation(String userId) async {
    final conversation = ConversationModel(
      id: '',
      userId: userId,
      createdAt: DateTime.now(),
      lastMessageAt: DateTime.now(),
    );

    final docRef = await _firestore
        .collection(AppConstants.conversationsCollection)
        .add(conversation.toJson());
    return docRef.id;
  }

  Future<ConversationModel?> getOrCreateConversation(String userId) async {
    // Try to get existing conversation
    final snapshot = await _firestore
        .collection(AppConstants.conversationsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('lastMessageAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return ConversationModel.fromJson(
          snapshot.docs.first.data(), snapshot.docs.first.id);
    }

    // Create new conversation
    final conversationId = await createConversation(userId);
    return ConversationModel(
      id: conversationId,
      userId: userId,
      createdAt: DateTime.now(),
      lastMessageAt: DateTime.now(),
    );
  }

  Future<void> saveMessage(MessageModel message) async {
    await _firestore
        .collection(AppConstants.conversationsCollection)
        .doc(message.conversationId)
        .collection(AppConstants.messagesCollection)
        .add(message.toJson());

    // Update conversation last message time
    await _firestore
        .collection(AppConstants.conversationsCollection)
        .doc(message.conversationId)
        .update({
      'lastMessageAt': Timestamp.now(),
      'messageCount': FieldValue.increment(1),
    });
  }

  Stream<List<MessageModel>> getMessagesStream(String conversationId) {
    return _firestore
        .collection(AppConstants.conversationsCollection)
        .doc(conversationId)
        .collection(AppConstants.messagesCollection)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  Future<List<MessageModel>> getMessages(String conversationId, {int limit = 50}) async {
    final snapshot = await _firestore
        .collection(AppConstants.conversationsCollection)
        .doc(conversationId)
        .collection(AppConstants.messagesCollection)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => MessageModel.fromJson(doc.data(), doc.id))
        .toList()
        .reversed
        .toList();
  }

  Future<void> deleteConversation(String conversationId) async {
    try {
      // Delete all messages in the conversation
      final messagesSnapshot = await _firestore
          .collection(AppConstants.conversationsCollection)
          .doc(conversationId)
          .collection(AppConstants.messagesCollection)
          .get();

      final batch = _firestore.batch();

      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the conversation document
      batch.delete(_firestore
          .collection(AppConstants.conversationsCollection)
          .doc(conversationId));

      await batch.commit();
    } catch (e) {
      print('Error deleting conversation: $e');
      rethrow;
    }
  }

  Future<void> clearConversationMessages(String conversationId) async {
    try {
      // Delete all messages in the conversation but keep the conversation
      final messagesSnapshot = await _firestore
          .collection(AppConstants.conversationsCollection)
          .doc(conversationId)
          .collection(AppConstants.messagesCollection)
          .get();

      final batch = _firestore.batch();

      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Reset message count
      batch.update(
        _firestore.collection(AppConstants.conversationsCollection).doc(conversationId),
        {'messageCount': 0, 'lastMessageAt': Timestamp.now()},
      );

      await batch.commit();
    } catch (e) {
      print('Error clearing conversation messages: $e');
      rethrow;
    }
  }

  // ==================== PROGRESS OPERATIONS ====================

  Future<void> saveProgressRecord(ProgressModel progress) async {
    // Use date as document ID for easy lookup
    final dateKey = '${progress.date.year}-${progress.date.month.toString().padLeft(2, '0')}-${progress.date.day.toString().padLeft(2, '0')}';

    await _firestore
        .collection(AppConstants.progressCollection)
        .doc('${progress.userId}_$dateKey')
        .set(progress.toJson(), SetOptions(merge: true));
  }

  Future<ProgressModel?> getProgressForDate(String userId, DateTime date) async {
    final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final doc = await _firestore
        .collection(AppConstants.progressCollection)
        .doc('${userId}_$dateKey')
        .get();

    if (!doc.exists) return null;
    return ProgressModel.fromJson(doc.data()!, doc.id);
  }

  Future<List<ProgressModel>> getProgressData(
      String userId, DateTime startDate, DateTime endDate) async {
    final snapshot = await _firestore
        .collection(AppConstants.progressCollection)
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('date', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => ProgressModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Stream<List<ProgressModel>> getProgressStream(
      String userId, DateTime startDate, DateTime endDate) {
    return _firestore
        .collection(AppConstants.progressCollection)
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProgressModel.fromJson(doc.data(), doc.id))
            .toList());
  }
}
