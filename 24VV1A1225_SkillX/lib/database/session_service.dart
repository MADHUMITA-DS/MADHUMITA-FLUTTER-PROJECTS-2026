/// Lightweight in-memory session snapshot.
///
/// Supabase Auth is the primary session source. This service mirrors a small
/// portion of the authenticated user's identity for legacy/admin screens that
/// predate the Supabase migration. Account credentials are never stored here.
class SessionService {
  static String? currentUserId;
  static String? currentUserName;
  static String? currentUserEmail;
  static String? currentUserRole;

  static void startSession({
    required String userId,
    required String userName,
    required String userEmail,
    required String userRole,
  }) {
    currentUserId = userId;
    currentUserName = userName;
    currentUserEmail = userEmail;
    currentUserRole = userRole;
  }

  static void clearSession() {
    currentUserId = null;
    currentUserName = null;
    currentUserEmail = null;
    currentUserRole = null;
  }

  static bool get isLoggedIn {
    return currentUserId != null;
  }

  static bool get isAdmin {
    return currentUserRole?.toLowerCase() == 'admin';
  }
}