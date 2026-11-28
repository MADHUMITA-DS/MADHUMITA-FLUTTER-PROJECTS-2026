import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/session_request.dart';
import '../utils/helpers.dart';
import 'auth_exception.dart';
import 'chat_service.dart';
import 'database_store.dart';
import 'notification_service.dart';
import 'user_service.dart';
import 'volunteer_service.dart';

class RequestService {
  final DatabaseStore _store;
  final NotificationService notifications;
  final ChatService chatService;
  final UserService userService;
  final VolunteerService volunteerService;

  RequestService(
    this._store, {
    required this.notifications,
    required this.chatService,
    required this.userService,
    required this.volunteerService,
  });

  SessionRequest? get(String requestId) => _store.requests[requestId];

  List<SessionRequest> requestsByVolunteer(String volunteerId, {String? status}) {
    final list = _store.requests.values
        .where((r) => r.volunteerId == volunteerId)
        .toList();
    return _filterAndSort(list, status);
  }

  List<SessionRequest> requestsByRequester(String requesterId, {String? status}) {
    final list = _store.requests.values
        .where((r) => r.requesterId == requesterId)
        .toList();
    return _filterAndSort(list, status);
  }

  List<SessionRequest> _filterAndSort(List<SessionRequest> list, String? status) {
    var result = list;
    if (status != null && status.isNotEmpty) {
      result = result.where((r) => r.status == status).toList();
    }
    result = List.of(result)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<SessionRequest> create({
    required AppUser requester,
    required String volunteerId,
    required String purpose,
    required String requiredSkill,
    required DateTime date,
    required String startTime,
    required String endTime,
    required String location,
    required String message,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final volunteer = volunteerService.get(volunteerId);
    if (volunteer == null) {
      throw const AuthException('Volunteer not found.');
    }
    final now = DateTime.now();
    final request = SessionRequest(
      requestId: _store.newId(),
      requesterId: requester.uid,
      volunteerId: volunteerId,
      requesterName: requester.name,
      volunteerName: volunteer.name,
      purpose: purpose.trim(),
      requiredSkill: requiredSkill.trim(),
      date: date,
      startTime: startTime,
      endTime: endTime,
      location: location.trim(),
      message: message.trim(),
      status: 'pending',
      createdAt: now,
    );
    _store.requests[request.requestId] = request;
    _store.requestIndex[request.requestId] = volunteerId;
    _store.refresh();

    notifications.add(
      userId: volunteerId,
      title: 'New session request',
      body: '${requester.name} requested a $requiredSkill session on ${Helpers.formatDate(date)}.',
      type: 'request',
    );
    return request;
  }

  Future<SessionRequest> accept(String requestId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final request = _store.requests[requestId];
    if (request == null) {
      throw const AuthException('Request not found.');
    }
    if (!request.isPending) {
      throw const AuthException('This request is already processed.');
    }
    final updated = request.copyWith(
      status: 'accepted',
      updatedAt: DateTime.now(),
    );
    _store.requests[requestId] = updated;

    final requester = userService.getUser(request.requesterId);
    final volunteerUser = userService.getUser(request.volunteerId);
    if (requester != null && volunteerUser != null) {
      chatService.getOrCreate(
        requester: requester,
        volunteer: volunteerUser,
        request: updated,
      );
    }
    _store.refresh();

    notifications.add(
      userId: request.requesterId,
      title: 'Session accepted',
      body: '${request.volunteerName} accepted your request. Chat is now available.',
      type: 'status',
    );
    return updated;
  }

  Future<SessionRequest> reject(String requestId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final request = _store.requests[requestId];
    if (request == null) {
      throw const AuthException('Request not found.');
    }
    if (!request.isPending) {
      throw const AuthException('This request is already processed.');
    }
    final updated = request.copyWith(
      status: 'rejected',
      updatedAt: DateTime.now(),
    );
    _store.requests[requestId] = updated;
    _store.refresh();

    notifications.add(
      userId: request.requesterId,
      title: 'Session request rejected',
      body: '${request.volunteerName} declined your session request.',
      type: 'status',
    );
    return updated;
  }

  Future<SessionRequest> markCompleted(String requestId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final request = _store.requests[requestId];
    if (request == null) {
      throw const AuthException('Request not found.');
    }
    final updated = request.copyWith(
      status: 'completed',
      updatedAt: DateTime.now(),
    );
    _store.requests[requestId] = updated;
    _store.refresh();

    notifications.add(
      userId: request.requesterId,
      title: 'Session completed',
      body: 'Your session with ${request.volunteerName} was marked complete.',
      type: 'status',
    );
    return updated;
  }

  Chat? chatForRequest(String requestId) => chatService.chatByRequest(requestId);
}