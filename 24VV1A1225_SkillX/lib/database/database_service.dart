import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';
import 'session_service.dart';

class DatabaseService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  DatabaseService();

  DatabaseService._internal();

  static final DatabaseService instance = DatabaseService._internal();

  // ============================================================
  // ADMIN ACCESS
  // ============================================================

  void _requireAdminAccess() {
    if (!SessionService.isAdmin) {
      throw Exception(
        'Administrator access is required.',
      );
    }
  }

  // ============================================================
  // USERS
  // ============================================================
  // ============================================================
  // ADMIN ACCOUNT
  // ============================================================
  //
  // A minimal offline record used by the legacy admin screens.
  //
  // SECURITY:
  // No password is stored locally. Authentication is handled entirely by
  // Supabase Auth. The local record exists only so offline diagnostics can
  // identify the administrator while the database viewer is open.
  // ============================================================

  Future<void> ensureAdminAccount() async {
    final db = await _databaseHelper.database;

    const adminEmail = 'admin@skillx.com';

    final now = DateTime.now().toIso8601String();

    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [adminEmail],
      limit: 1,
    );

    if (existing.isEmpty) {
      final adminId = await db.insert(
        'users',
        {
          'full_name': 'SkillX Admin',
          'email': adminEmail,
          'password_hash': '',
          'role': 'admin',
          'account_status': 'active',
          'created_at': now,
          'updated_at': now,
        },
      );

      await createDefaultSettings(adminId);
      return;
    }

    final adminId = existing.first['user_id'] as int;

    await db.update(
      'users',
      {
        'full_name': 'SkillX Admin',
        'account_status': 'active',
        'updated_at': now,
      },
      where: 'user_id = ?',
      whereArgs: [adminId],
    );

    await createDefaultSettings(adminId);
  }


  Future<int> createUser({
    required String fullName,
    required String email,
    required String passwordHash,
  }) async {
    final db = await _databaseHelper.database;
    final now = DateTime.now().toIso8601String();

    return await db.insert(
      'users',
      {
        'full_name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'password_hash': passwordHash,
        'role': 'student',
        'account_status': 'active',
        'created_at': now,
        'updated_at': now,
      },
    );
  }

  Future<Map<String, dynamic>?> getUserByEmail(
    String email,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<Map<String, dynamic>?> getUserById(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'users',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<bool> emailExists(String email) async {
    final user = await getUserByEmail(email);
    return user != null;
  }

  Future<int> updateUserName({
    required int userId,
    required String fullName,
  }) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'users',
      {
        'full_name': fullName.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // ============================================================
  // ADMIN - USERS
  // ============================================================

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    _requireAdminAccess();

    final db = await _databaseHelper.database;

    return await db.query(
      'users',
      orderBy: 'created_at DESC',
    );
  }

  // ============================================================
  // PROFILES
  // ============================================================

  Future<int> createProfile({
    required int userId,
    String? bio,
    String? college,
    String? department,
    String? yearOfStudy,
    String? profileImage,
  }) async {
    final db = await _databaseHelper.database;

    return await db.insert(
      'profiles',
      {
        'user_id': userId,
        'bio': bio,
        'college': college,
        'department': department,
        'year_of_study': yearOfStudy,
        'profile_image': profileImage,
      },
    );
  }

  Future<Map<String, dynamic>?> getProfileByUserId(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'profiles',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<int> updateProfile({
    required int userId,
    String? bio,
    String? college,
    String? department,
    String? yearOfStudy,
    String? profileImage,
  }) async {
    final db = await _databaseHelper.database;

    final existing = await getProfileByUserId(userId);

    final values = {
      'bio': bio,
      'college': college,
      'department': department,
      'year_of_study': yearOfStudy,
      'profile_image': profileImage,
    };

    if (existing == null) {
      return await db.insert(
        'profiles',
        {
          'user_id': userId,
          ...values,
        },
      );
    }

    return await db.update(
      'profiles',
      values,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // ============================================================
  // SKILLS
  // ============================================================

  Future<List<Map<String, dynamic>>> getAllSkills() async {
    final db = await _databaseHelper.database;

    return await db.query(
      'skills',
      orderBy: 'skill_name ASC',
    );
  }

  Future<List<Map<String, dynamic>>> getSkillsByCategory(
    String category,
  ) async {
    final db = await _databaseHelper.database;

    return await db.query(
      'skills',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'skill_name ASC',
    );
  }

  Future<Map<String, dynamic>?> getSkillById(
    int skillId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'skills',
      where: 'skill_id = ?',
      whereArgs: [skillId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<Map<String, dynamic>?> getSkillByName(
    String skillName,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'skills',
      where: 'skill_name = ?',
      whereArgs: [skillName.trim()],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  // ============================================================
  // ADMIN - SKILLS
  // ============================================================

  // getAllSkills() is already available above.
  // Skills are shared platform data and can be viewed by admin.

  // ============================================================
  // USER SKILLS
  // ============================================================

  Future<int> addUserSkill({
    required int userId,
    required int skillId,
    required String skillType,
  }) async {
    final normalizedType = skillType.trim().toLowerCase();

    if (normalizedType != 'teaching' &&
        normalizedType != 'learning') {
      throw ArgumentError(
        'Skill type must be teaching or learning.',
      );
    }

    final db = await _databaseHelper.database;

    return await db.insert(
      'user_skills',
      {
        'user_id': userId,
        'skill_id': skillId,
        'skill_type': normalizedType,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Map<String, dynamic>>> getUserSkills(
    int userId,
    String skillType,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        user_skills.user_skill_id,
        user_skills.user_id,
        user_skills.skill_id,
        user_skills.skill_type,
        skills.skill_name,
        skills.category,
        skills.description
      FROM user_skills
      INNER JOIN skills
        ON user_skills.skill_id = skills.skill_id
      WHERE user_skills.user_id = ?
        AND user_skills.skill_type = ?
      ORDER BY skills.skill_name ASC
      ''',
      [userId, skillType.trim().toLowerCase()],
    );
  }

  Future<int> removeUserSkill(
    int userSkillId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.delete(
      'user_skills',
      where: 'user_skill_id = ?',
      whereArgs: [userSkillId],
    );
  }

  // ============================================================
  // DASHBOARD
  // ============================================================

  Future<int> getTeachingSkillsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM user_skills
      WHERE user_id = ?
        AND skill_type = 'teaching'
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getLearningSkillsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM user_skills
      WHERE user_id = ?
        AND skill_type = 'learning'
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getPendingReceivedRequestsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM exchange_requests
      WHERE receiver_id = ?
        AND status = 'pending'
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getPendingSentRequestsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM exchange_requests
      WHERE sender_id = ?
        AND status = 'pending'
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getActiveConnectionsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM connections
      WHERE (user1_id = ? OR user2_id = ?)
        AND status = 'active'
      ''',
      [userId, userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getUnreadNotificationsCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM notifications
      WHERE user_id = ?
        AND is_read = 0
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ============================================================
  // EXCHANGE REQUESTS
  // ============================================================

  Future<int> createExchangeRequest({
    required int senderId,
    required int receiverId,
    required int skillToLearnId,
    required int skillToTeachId,
    String? message,
  }) async {
    if (senderId == receiverId) {
      throw Exception(
        'You cannot send an exchange request to yourself.',
      );
    }

    if (await isEitherUserBlocked(
      user1Id: senderId,
      user2Id: receiverId,
    )) {
      throw Exception(
        'Exchange request cannot be sent because one of the users is blocked.',
      );
    }

    if (await hasPendingExchangeRequest(
      senderId,
      receiverId,
    )) {
      throw Exception(
        'You already have a pending exchange request with this user.',
      );
    }

    final db = await _databaseHelper.database;
    final now = DateTime.now().toIso8601String();

    final sender = await getUserById(senderId);
    final receiver = await getUserById(receiverId);

    if (sender == null ||
        receiver == null ||
        sender['account_status'] != 'active' ||
        receiver['account_status'] != 'active') {
      throw Exception(
        'The selected user account is unavailable.',
      );
    }

    final learnSkill = await getSkillById(skillToLearnId);
    final teachSkill = await getSkillById(skillToTeachId);

    if (learnSkill == null || teachSkill == null) {
      throw Exception(
        'One or more selected skills do not exist.',
      );
    }

    final requestId = await db.insert(
      'exchange_requests',
      {
        'sender_id': senderId,
        'receiver_id': receiverId,
        'skill_to_learn_id': skillToLearnId,
        'skill_to_teach_id': skillToTeachId,
        'message': message?.trim(),
        'status': 'pending',
        'created_at': now,
        'updated_at': now,
      },
    );

    final senderName =
        sender['full_name']?.toString() ?? 'Someone';

    final learnSkillName =
        learnSkill['skill_name']?.toString() ?? 'a skill';

    final teachSkillName =
        teachSkill['skill_name']?.toString() ?? 'a skill';

    await createNotification(
      userId: receiverId,
      notificationType: 'request',
      title: 'New exchange request',
      message:
          '$senderName wants to exchange $teachSkillName for $learnSkillName.',
      referenceId: requestId,
    );

    return requestId;
  }

  Future<bool> hasPendingExchangeRequest(
    int senderId,
    int receiverId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'exchange_requests',
      columns: ['request_id'],
      where:
          'sender_id = ? AND receiver_id = ? AND status = ?',
      whereArgs: [
        senderId,
        receiverId,
        'pending',
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> getReceivedRequests(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        exchange_requests.*,
        sender_user.full_name AS sender_name,
        learn_skill.skill_name AS skill_to_learn_name,
        teach_skill.skill_name AS skill_to_teach_name
      FROM exchange_requests
      INNER JOIN users AS sender_user
        ON exchange_requests.sender_id =
           sender_user.user_id
      INNER JOIN skills AS learn_skill
        ON exchange_requests.skill_to_learn_id =
           learn_skill.skill_id
      INNER JOIN skills AS teach_skill
        ON exchange_requests.skill_to_teach_id =
           teach_skill.skill_id
      WHERE exchange_requests.receiver_id = ?
      ORDER BY exchange_requests.created_at DESC
      ''',
      [userId],
    );
  }

  Future<List<Map<String, dynamic>>> getSentRequests(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        exchange_requests.*,
        receiver_user.full_name AS receiver_name,
        learn_skill.skill_name AS skill_to_learn_name,
        teach_skill.skill_name AS skill_to_teach_name
      FROM exchange_requests
      INNER JOIN users AS receiver_user
        ON exchange_requests.receiver_id =
           receiver_user.user_id
      INNER JOIN skills AS learn_skill
        ON exchange_requests.skill_to_learn_id =
           learn_skill.skill_id
      INNER JOIN skills AS teach_skill
        ON exchange_requests.skill_to_teach_id =
           teach_skill.skill_id
      WHERE exchange_requests.sender_id = ?
      ORDER BY exchange_requests.created_at DESC
      ''',
      [userId],
    );
  }

  Future<Map<String, dynamic>?> getExchangeRequestById(
    int requestId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'exchange_requests',
      where: 'request_id = ?',
      whereArgs: [requestId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<int> updateExchangeRequestStatus({
    required int requestId,
    required String status,
  }) async {
    const allowedStatuses = {
      'pending',
      'accepted',
      'rejected',
      'cancelled',
    };

    if (!allowedStatuses.contains(status)) {
      throw ArgumentError(
        'Invalid exchange request status.',
      );
    }

    final db = await _databaseHelper.database;

    final existingResult = await db.query(
      'exchange_requests',
      where: 'request_id = ?',
      whereArgs: [requestId],
      limit: 1,
    );

    if (existingResult.isEmpty) {
      throw Exception(
        'Exchange request does not exist.',
      );
    }

    final request = existingResult.first;

    final senderId = request['sender_id'] as int;
    final receiverId = request['receiver_id'] as int;
    final oldStatus = request['status']?.toString();

    if (oldStatus == status) {
      return 0;
    }

    if (oldStatus != 'pending' && status != 'pending') {
      throw Exception(
        'This exchange request can no longer be changed.',
      );
    }

    final updated = await db.update(
      'exchange_requests',
      {
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'request_id = ?',
      whereArgs: [requestId],
    );

    if (updated > 0) {
      if (status == 'accepted') {
        final receiver = await getUserById(receiverId);
        final receiverName =
            receiver?['full_name']?.toString() ??
                'The other user';

        await createNotification(
          userId: senderId,
          notificationType: 'accepted',
          title: 'Exchange request accepted',
          message:
              '$receiverName accepted your exchange request.',
          referenceId: requestId,
        );
      } else if (status == 'rejected') {
        final receiver = await getUserById(receiverId);
        final receiverName =
            receiver?['full_name']?.toString() ??
                'The other user';

        await createNotification(
          userId: senderId,
          notificationType: 'rejected',
          title: 'Exchange request rejected',
          message:
              '$receiverName rejected your exchange request.',
          referenceId: requestId,
        );
      } else if (status == 'cancelled') {
        final sender = await getUserById(senderId);
        final senderName =
            sender?['full_name']?.toString() ??
                'The other user';

        await createNotification(
          userId: receiverId,
          notificationType: 'exchange',
          title: 'Exchange request cancelled',
          message:
              '$senderName cancelled the exchange request.',
          referenceId: requestId,
        );
      }
    }

    return updated;
  }

  // ============================================================
  // ADMIN - EXCHANGE REQUESTS
  // ============================================================

  Future<List<Map<String, dynamic>>>
      getAllExchangeRequests() async {
    _requireAdminAccess();

    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        exchange_requests.*,

        sender_user.full_name
          AS sender_name,

        receiver_user.full_name
          AS receiver_name,

        learn_skill.skill_name
          AS skill_to_learn_name,

        teach_skill.skill_name
          AS skill_to_teach_name

      FROM exchange_requests

      INNER JOIN users AS sender_user
        ON exchange_requests.sender_id =
           sender_user.user_id

      INNER JOIN users AS receiver_user
        ON exchange_requests.receiver_id =
           receiver_user.user_id

      INNER JOIN skills AS learn_skill
        ON exchange_requests.skill_to_learn_id =
           learn_skill.skill_id

      INNER JOIN skills AS teach_skill
        ON exchange_requests.skill_to_teach_id =
           teach_skill.skill_id

      ORDER BY exchange_requests.created_at DESC
      ''',
    );
  }

  // ============================================================
  // CONNECTIONS
  // ============================================================

  Future<int> createConnection({
    required int requestId,
    required int user1Id,
    required int user2Id,
  }) async {
    if (user1Id == user2Id) {
      throw Exception(
        'A connection requires two different users.',
      );
    }

    if (await isEitherUserBlocked(
      user1Id: user1Id,
      user2Id: user2Id,
    )) {
      throw Exception(
        'A connection cannot be created because one of the users is blocked.',
      );
    }

    final db = await _databaseHelper.database;

    final request = await getExchangeRequestById(requestId);

    if (request == null) {
      throw Exception(
        'Exchange request does not exist.',
      );
    }

    if (request['status']?.toString() != 'accepted') {
      throw Exception(
        'Only accepted exchange requests can create connections.',
      );
    }

    final senderId = request['sender_id'] as int;
    final receiverId = request['receiver_id'] as int;

    if (!(
      (user1Id == senderId && user2Id == receiverId) ||
      (user1Id == receiverId && user2Id == senderId)
    )) {
      throw Exception(
        'Connection users do not match the exchange request.',
      );
    }

    final existing = await db.query(
      'connections',
      columns: ['connection_id'],
      where: 'request_id = ?',
      whereArgs: [requestId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return existing.first['connection_id'] as int;
    }

    final connectionId = await db.insert(
      'connections',
      {
        'request_id': requestId,
        'user1_id': user1Id,
        'user2_id': user2Id,
        'status': 'active',
        'started_at': DateTime.now().toIso8601String(),
      },
    );

    final sender = await getUserById(senderId);
    final senderName =
        sender?['full_name']?.toString() ?? 'Someone';

    await createNotification(
      userId: receiverId,
      notificationType: 'exchange',
      title: 'Exchange started',
      message:
          'Your exchange with $senderName is now active.',
      referenceId: connectionId,
    );

    return connectionId;
  }

  Future<List<Map<String, dynamic>>> getUserConnections(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        connections.*,

        CASE
          WHEN connections.user1_id = ?
          THEN users2.full_name
          ELSE users1.full_name
        END AS partner_name

      FROM connections

      INNER JOIN users AS users1
        ON connections.user1_id =
           users1.user_id

      INNER JOIN users AS users2
        ON connections.user2_id =
           users2.user_id

      WHERE
        (connections.user1_id = ?
        OR connections.user2_id = ?)

      ORDER BY connections.started_at DESC
      ''',
      [userId, userId, userId],
    );
  }

  Future<Map<String, dynamic>?> getConnectionById(
    int connectionId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'connections',
      where: 'connection_id = ?',
      whereArgs: [connectionId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<Map<String, dynamic>?> getConnectionByRequestId(
    int requestId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'connections',
      where: 'request_id = ?',
      whereArgs: [requestId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<Map<String, dynamic>?> getExchangeDetailsByConnectionId(
    int connectionId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT
        connections.connection_id,
        connections.request_id,
        connections.user1_id,
        connections.user2_id,
        connections.status AS connection_status,
        connections.started_at,
        connections.completed_at,

        exchange_requests.sender_id,
        exchange_requests.receiver_id,
        exchange_requests.skill_to_learn_id,
        exchange_requests.skill_to_teach_id,
        exchange_requests.message,
        exchange_requests.status AS request_status,

        learn_skill.skill_name AS skill_to_learn,
        teach_skill.skill_name AS skill_to_teach,

        sender_user.full_name AS sender_name,
        receiver_user.full_name AS receiver_name

      FROM connections

      INNER JOIN exchange_requests
        ON connections.request_id =
           exchange_requests.request_id

      INNER JOIN skills AS learn_skill
        ON exchange_requests.skill_to_learn_id =
           learn_skill.skill_id

      INNER JOIN skills AS teach_skill
        ON exchange_requests.skill_to_teach_id =
           teach_skill.skill_id

      INNER JOIN users AS sender_user
        ON exchange_requests.sender_id =
           sender_user.user_id

      INNER JOIN users AS receiver_user
        ON exchange_requests.receiver_id =
           receiver_user.user_id

      WHERE connections.connection_id = ?

      LIMIT 1
      ''',
      [connectionId],
    );

    if (result.isEmpty) {
      return null;
    }

    final details = Map<String, dynamic>.from(
      result.first,
    );

    final currentUserId = SessionService.currentUserId;

    if (currentUserId != null) {
      final senderId = details['sender_id'];
      final receiverId = details['receiver_id'];

      if (currentUserId == senderId?.toString()) {
        details['partner_name'] =
            details['receiver_name'];
      } else if (currentUserId == receiverId?.toString()) {
        details['partner_name'] =
            details['sender_name'];
      }
    }

    return details;
  }

  Future<int> completeConnection(
    int connectionId,
  ) async {
    final db = await _databaseHelper.database;

    final connection = await getConnectionById(
      connectionId,
    );

    if (connection == null) {
      throw Exception(
        'Connection does not exist.',
      );
    }

    final currentUserId = SessionService.currentUserId;

    if (currentUserId != null) {
      final user1Id = connection['user1_id'];
      final user2Id = connection['user2_id'];

      if (currentUserId != user1Id?.toString() &&
          currentUserId != user2Id?.toString()) {
        throw Exception(
          'You are not part of this exchange.',
        );
      }
    }

    if (connection['status']?.toString() == 'completed') {
      return 0;
    }

    if (connection['status']?.toString() != 'active') {
      throw Exception(
        'Only active exchanges can be completed.',
      );
    }

    final user1Id = connection['user1_id'] as int;
    final user2Id = connection['user2_id'] as int;

    final updated = await db.update(
      'connections',
      {
        'status': 'completed',
        'completed_at':
            DateTime.now().toIso8601String(),
      },
      where: 'connection_id = ?',
      whereArgs: [connectionId],
    );

    if (updated > 0) {
      final current =
          SessionService.currentUserId;

      final int partnerId;
      final int currentUserId;
      final String currentName;

      if (current != null &&
          current == user1Id.toString()) {
        partnerId = user2Id;
        currentUserId = user1Id;
      } else {
        partnerId = user1Id;
        currentUserId = user2Id;
      }

      final currentUser =
          await getUserById(currentUserId);

      currentName =
          currentUser?['full_name']?.toString() ??
              'Your exchange partner';

      await createNotification(
        userId: partnerId,
        notificationType: 'exchange',
        title: 'Exchange completed',
        message:
            '$currentName marked the exchange as completed.',
        referenceId: connectionId,
      );
    }

    return updated;
  }

  // ============================================================
  // MESSAGES
  // ============================================================

  Future<int> sendMessage({
    required int connectionId,
    required int senderId,
    required String messageText,
  }) async {
    final text = messageText.trim();

    if (text.isEmpty) {
      return 0;
    }

    final db = await _databaseHelper.database;

    final connection = await getConnectionById(
      connectionId,
    );

    if (connection == null) {
      throw Exception(
        'Connection does not exist.',
      );
    }

    final user1Id = connection['user1_id'] as int;
    final user2Id = connection['user2_id'] as int;

    if (senderId != user1Id &&
        senderId != user2Id) {
      throw Exception(
        'You are not part of this connection.',
      );
    }

    if (connection['status']?.toString() == 'completed') {
      throw Exception(
        'This exchange has been completed.',
      );
    }

    final receiverId =
        senderId == user1Id ? user2Id : user1Id;

    if (await isEitherUserBlocked(
      user1Id: senderId,
      user2Id: receiverId,
    )) {
      throw Exception(
        'Messages cannot be sent because one of the users is blocked.',
      );
    }

    final messageId = await db.insert(
      'messages',
      {
        'connection_id': connectionId,
        'sender_id': senderId,
        'message_text': text,
        'sent_at':
            DateTime.now().toIso8601String(),
        'is_read': 0,
      },
    );

    final sender = await getUserById(senderId);
    final senderName =
        sender?['full_name']?.toString() ?? 'Someone';

    await createNotification(
      userId: receiverId,
      notificationType: 'message',
      title: 'New message',
      message:
          '$senderName sent you a message.',
      referenceId: connectionId,
    );

    return messageId;
  }

  Future<List<Map<String, dynamic>>> getMessages(
    int connectionId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.query(
      'messages',
      where: 'connection_id = ?',
      whereArgs: [connectionId],
      orderBy: 'sent_at ASC',
    );
  }

  Future<int> markMessagesAsRead(
    int connectionId,
  ) async {
    final db = await _databaseHelper.database;

    final currentUserId =
        SessionService.currentUserId;

    if (currentUserId == null) {
      return 0;
    }

    // The SQLite layer stores users by integer id. If the session was
    // established through Supabase (UUID), the local layer has nothing
    // to update, which is fine: this is a legacy fallback code path.
    final localUserId = int.tryParse(currentUserId);

    if (localUserId == null) {
      return 0;
    }

    return await db.update(
      'messages',
      {'is_read': 1},
      where: '''
        connection_id = ?
        AND sender_id != ?
        AND is_read = 0
      ''',
      whereArgs: [
        connectionId,
        localUserId,
      ],
    );
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  Future<int> createNotification({
    required int userId,
    required String notificationType,
    required String title,
    required String message,
    int? referenceId,
  }) async {
    final db = await _databaseHelper.database;

    final settings = await db.query(
      'settings',
      columns: ['notifications_enabled'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (settings.isNotEmpty) {
      final enabled =
          (settings.first['notifications_enabled']
                  as num?)
              ?.toInt() ??
              1;

      if (enabled == 0) {
        return 0;
      }
    }

    return await db.insert(
      'notifications',
      {
        'user_id': userId,
        'notification_type':
            notificationType.trim(),
        'title': title.trim(),
        'message': message.trim(),
        'reference_id': referenceId,
        'is_read': 0,
        'created_at':
            DateTime.now().toIso8601String(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> getNotifications(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        notification_id,
        user_id,
        notification_type,
        notification_type AS type,
        title,
        message,
        reference_id,
        is_read,
        created_at
      FROM notifications
      WHERE user_id = ?
      ORDER BY created_at DESC
      ''',
      [userId],
    );
  }

  Future<int> markNotificationAsRead(
    int notificationId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'notifications',
      {'is_read': 1},
      where: 'notification_id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<int> markAllNotificationsAsRead(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'notifications',
      {'is_read': 1},
      where: 'user_id = ? AND is_read = 0',
      whereArgs: [userId],
    );
  }

  Future<int> deleteNotification(
    int notificationId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.delete(
      'notifications',
      where: 'notification_id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<int> clearAllNotifications(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.delete(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // ============================================================
  // REPORTS
  // ============================================================

  Future<int> createReport({
    required int reporterId,
    int? reportedUserId,
    required String reason,
    String? description,
  }) async {
    if (reportedUserId != null &&
        reporterId == reportedUserId) {
      throw Exception(
        'You cannot report yourself.',
      );
    }

    final db = await _databaseHelper.database;

    return await db.insert(
      'reports',
      {
        'reporter_id': reporterId,
        'reported_user_id': reportedUserId,
        'reason': reason.trim(),
        'description': description?.trim(),
        'status': 'pending',
        'created_at':
            DateTime.now().toIso8601String(),
      },
    );
  }

  // ============================================================
  // ADMIN - REPORTS
  // ============================================================

  Future<List<Map<String, dynamic>>> getAllReports() async {
    _requireAdminAccess();

    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        reports.*,

        reporter.full_name
          AS reporter_name,

        reporter.email
          AS reporter_email,

        reported.full_name
          AS reported_user_name,

        reported.email
          AS reported_user_email

      FROM reports

      INNER JOIN users AS reporter
        ON reports.reporter_id =
           reporter.user_id

      LEFT JOIN users AS reported
        ON reports.reported_user_id =
           reported.user_id

      ORDER BY reports.created_at DESC
      ''',
    );
  }

  // ============================================================
  // BLOCKS
  // ============================================================

  Future<void> _ensureBlocksTable() async {
    final db = await _databaseHelper.database;

    await db.execute('''
      CREATE TABLE IF NOT EXISTS blocks (
        block_id INTEGER PRIMARY KEY AUTOINCREMENT,

        blocker_id INTEGER NOT NULL,

        blocked_user_id INTEGER NOT NULL,

        created_at TEXT NOT NULL,

        FOREIGN KEY (blocker_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (blocked_user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        UNIQUE(blocker_id, blocked_user_id)
      )
    ''');
  }

  Future<int> blockUser({
    required int blockerId,
    required int blockedUserId,
  }) async {
    if (blockerId == blockedUserId) {
      throw Exception(
        'You cannot block yourself.',
      );
    }

    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    return await db.insert(
      'blocks',
      {
        'blocker_id': blockerId,
        'blocked_user_id': blockedUserId,
        'created_at':
            DateTime.now().toIso8601String(),
      },
      conflictAlgorithm:
          ConflictAlgorithm.ignore,
    );
  }

  Future<int> unblockUser({
    required int blockerId,
    required int blockedUserId,
  }) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    return await db.delete(
      'blocks',
      where:
          'blocker_id = ? AND blocked_user_id = ?',
      whereArgs: [
        blockerId,
        blockedUserId,
      ],
    );
  }

  Future<bool> isUserBlocked({
    required int blockerId,
    required int blockedUserId,
  }) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    final result = await db.query(
      'blocks',
      columns: ['block_id'],
      where:
          'blocker_id = ? AND blocked_user_id = ?',
      whereArgs: [
        blockerId,
        blockedUserId,
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<bool> isEitherUserBlocked({
    required int user1Id,
    required int user2Id,
  }) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    final result = await db.query(
      'blocks',
      columns: ['block_id'],
      where: '''
        (blocker_id = ? AND blocked_user_id = ?)
        OR
        (blocker_id = ? AND blocked_user_id = ?)
      ''',
      whereArgs: [
        user1Id,
        user2Id,
        user2Id,
        user1Id,
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<List<int>> getBlockedUserIds(
    int blockerId,
  ) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    final result = await db.query(
      'blocks',
      columns: ['blocked_user_id'],
      where: 'blocker_id = ?',
      whereArgs: [blockerId],
      orderBy: 'created_at DESC',
    );

    return result
        .map(
          (row) => row['blocked_user_id'] as int,
        )
        .toList();
  }

  Future<List<Map<String, dynamic>>> getBlockedUsers(
    int blockerId,
  ) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        blocks.block_id,
        blocks.blocked_user_id,
        blocks.created_at,
        users.full_name,
        users.email,
        profiles.profile_image
      FROM blocks
      INNER JOIN users
        ON blocks.blocked_user_id =
           users.user_id
      LEFT JOIN profiles
        ON profiles.user_id =
           users.user_id
      WHERE blocks.blocker_id = ?
      ORDER BY blocks.created_at DESC
      ''',
      [blockerId],
    );
  }

  // ============================================================
  // SETTINGS
  // ============================================================

  Future<int> createDefaultSettings(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final existing = await db.query(
      'settings',
      columns: ['setting_id'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return existing.first['setting_id'] as int;
    }

    return await db.insert(
      'settings',
      {
        'user_id': userId,
        'notifications_enabled': 1,
        'dark_mode_enabled': 0,
      },
    );
  }

  Future<Map<String, dynamic>?> getSettings(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'settings',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  Future<int> updateSettings({
    required int userId,
    required bool notificationsEnabled,
    required bool darkModeEnabled,
  }) async {
    final db = await _databaseHelper.database;

    await createDefaultSettings(userId);

    return await db.update(
      'settings',
      {
        'notifications_enabled':
            notificationsEnabled ? 1 : 0,
        'dark_mode_enabled':
            darkModeEnabled ? 1 : 0,
      },
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // ============================================================
  // EXPLORE / USER MATCHING
  // ============================================================

  Future<List<Map<String, dynamic>>> getUsersWhoTeachSkill(
    int skillId,
    int currentUserId,
  ) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        users.user_id,
        users.full_name,
        users.email,

        profiles.bio,
        profiles.college,
        profiles.department,
        profiles.year_of_study,
        profiles.profile_image,

        skills.skill_id,
        skills.skill_name,
        skills.category

      FROM user_skills

      INNER JOIN users
        ON user_skills.user_id =
           users.user_id

      INNER JOIN skills
        ON user_skills.skill_id =
           skills.skill_id

      LEFT JOIN profiles
        ON profiles.user_id =
           users.user_id

      WHERE user_skills.skill_id = ?
        AND user_skills.skill_type = 'teaching'
        AND users.user_id != ?
        AND users.account_status = 'active'

        AND NOT EXISTS (
          SELECT 1
          FROM blocks
          WHERE
            (
              blocks.blocker_id = ?
              AND blocks.blocked_user_id =
                  users.user_id
            )
            OR
            (
              blocks.blocker_id =
                  users.user_id
              AND blocks.blocked_user_id = ?
            )
        )

      ORDER BY users.full_name ASC
      ''',
      [
        skillId,
        currentUserId,
        currentUserId,
        currentUserId,
      ],
    );
  }

  Future<List<Map<String, dynamic>>> searchUsersBySkill(
    String searchQuery,
    int currentUserId,
  ) async {
    await _ensureBlocksTable();

    final db = await _databaseHelper.database;

    final query = searchQuery.trim();

    if (query.isEmpty) {
      return [];
    }

    return await db.rawQuery(
      '''
      SELECT DISTINCT
        users.user_id,
        users.full_name,
        users.email,

        profiles.bio,
        profiles.college,
        profiles.department,
        profiles.year_of_study,
        profiles.profile_image,

        skills.skill_id,
        skills.skill_name,
        skills.category

      FROM user_skills

      INNER JOIN users
        ON user_skills.user_id =
           users.user_id

      INNER JOIN skills
        ON user_skills.skill_id =
           skills.skill_id

      LEFT JOIN profiles
        ON profiles.user_id =
           users.user_id

      WHERE user_skills.skill_type = 'teaching'
        AND users.user_id != ?
        AND users.account_status = 'active'

        AND (
          users.full_name LIKE ?
          OR skills.skill_name LIKE ?
          OR skills.category LIKE ?
        )

        AND NOT EXISTS (
          SELECT 1
          FROM blocks
          WHERE
            (
              blocks.blocker_id = ?
              AND blocks.blocked_user_id =
                  users.user_id
            )
            OR
            (
              blocks.blocker_id =
                  users.user_id
              AND blocks.blocked_user_id = ?
            )
        )

      ORDER BY users.full_name ASC
      ''',
      [
        currentUserId,
        '%$query%',
        '%$query%',
        '%$query%',
        currentUserId,
        currentUserId,
      ],
    );
  }

  // ============================================================
  // REVIEWS / RATINGS
  // ============================================================

  Future<bool> hasReviewedConnection({
    required int connectionId,
    required int reviewerId,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'reviews',
      columns: ['review_id'],
      where:
          'connection_id = ? AND reviewer_id = ?',
      whereArgs: [
        connectionId,
        reviewerId,
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<int> createReview({
    required int connectionId,
    required int reviewerId,
    required int reviewedUserId,
    required int rating,
    String? reviewText,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError(
        'Rating must be between 1 and 5.',
      );
    }

    if (reviewerId == reviewedUserId) {
      throw Exception(
        'You cannot review yourself.',
      );
    }

    final db = await _databaseHelper.database;

    final connection =
        await getConnectionById(connectionId);

    if (connection == null) {
      throw Exception(
        'Connection does not exist.',
      );
    }

    final user1Id =
        connection['user1_id'] as int;

    final user2Id =
        connection['user2_id'] as int;

    if (reviewerId != user1Id &&
        reviewerId != user2Id) {
      throw Exception(
        'You are not part of this connection.',
      );
    }

    if (reviewedUserId != user1Id &&
        reviewedUserId != user2Id) {
      throw Exception(
        'Invalid reviewed user.',
      );
    }

    if (connection['status']?.toString() !=
        'completed') {
      throw Exception(
        'Only completed exchanges can be reviewed.',
      );
    }

    final alreadyReviewed =
        await hasReviewedConnection(
      connectionId: connectionId,
      reviewerId: reviewerId,
    );

    if (alreadyReviewed) {
      return 0;
    }

    final reviewId = await db.insert(
      'reviews',
      {
        'connection_id': connectionId,
        'reviewer_id': reviewerId,
        'reviewed_user_id': reviewedUserId,
        'rating': rating,
        'review_text': reviewText?.trim(),
        'created_at':
            DateTime.now().toIso8601String(),
      },
    );

    final reviewer =
        await getUserById(reviewerId);

    final reviewerName =
        reviewer?['full_name']?.toString() ??
            'Someone';

    await createNotification(
      userId: reviewedUserId,
      notificationType: 'rating',
      title: 'New rating and review',
      message:
          '$reviewerName rated your exchange $rating/5.',
      referenceId: connectionId,
    );

    return reviewId;
  }

  Future<List<Map<String, dynamic>>> getUserReviews(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    return await db.rawQuery(
      '''
      SELECT
        reviews.*,

        reviewer.full_name AS reviewer_name,

        reviewer_profile.profile_image
          AS reviewer_image

      FROM reviews

      INNER JOIN users AS reviewer
        ON reviews.reviewer_id =
           reviewer.user_id

      LEFT JOIN profiles AS reviewer_profile
        ON reviewer_profile.user_id =
           reviewer.user_id

      WHERE reviews.reviewed_user_id = ?

      ORDER BY reviews.created_at DESC
      ''',
      [userId],
    );
  }

  Future<double> getAverageRating(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT AVG(rating) AS average_rating
      FROM reviews
      WHERE reviewed_user_id = ?
      ''',
      [userId],
    );

    if (result.isEmpty ||
        result.first['average_rating'] == null) {
      return 0.0;
    }

    return (result.first['average_rating'] as num)
        .toDouble();
  }

  Future<int> getReviewCount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM reviews
      WHERE reviewed_user_id = ?
      ''',
      [userId],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ============================================================
  // ACCOUNT DELETION
  // ============================================================

  Future<void> deleteAccount(
    int userId,
  ) async {
    final db = await _databaseHelper.database;

    await db.transaction(
      (txn) async {
        await txn.delete(
          'messages',
          where: '''
            connection_id IN (
              SELECT connection_id
              FROM connections
              WHERE user1_id = ? OR user2_id = ?
            )
          ''',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'reviews',
          where:
              'reviewer_id = ? OR reviewed_user_id = ?',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'connections',
          where:
              'user1_id = ? OR user2_id = ?',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'exchange_requests',
          where:
              'sender_id = ? OR receiver_id = ?',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'notifications',
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        await txn.delete(
          'reports',
          where: '''
            reporter_id = ?
            OR reported_user_id = ?
          ''',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'blocks',
          where: '''
            blocker_id = ?
            OR blocked_user_id = ?
          ''',
          whereArgs: [userId, userId],
        );

        await txn.delete(
          'user_skills',
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        await txn.delete(
          'profiles',
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        await txn.delete(
          'settings',
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        await txn.delete(
          'users',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
      },
    );

    if (SessionService.currentUserId == userId.toString()) {
      SessionService.clearSession();
    }
  }
}