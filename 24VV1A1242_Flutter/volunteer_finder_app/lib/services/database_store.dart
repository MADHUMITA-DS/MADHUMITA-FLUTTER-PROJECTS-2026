import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/availability.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../models/session_request.dart';
import '../models/volunteer_profile.dart';

const _uuid = Uuid();
const kSessionKey = 'volunteer_finder.session_uid';

class DatabaseStore extends ChangeNotifier {
  DatabaseStore._();

  static final DatabaseStore instance = DatabaseStore._();

  final Map<String, AppUser> users = {};
  final Map<String, String> passwords = {};
  final Map<String, VolunteerProfile> volunteerProfiles = {};
  final Map<String, List<AvailabilityEntry>> availability = {};
  final Map<String, SessionRequest> requests = {};
  final Map<String, String> requestIndex = {};
  final Map<String, Chat> chats = {};
  final Map<String, List<Message>> messages = {};
  final Map<String, List<AppNotification>> notifications = {};

  String? _currentUserId;
  String? get currentUserId => _currentUserId;
  AppUser? get currentUser =>
      _currentUserId == null ? null : users[_currentUserId];

  bool _seeded = false;

  String newId() => _uuid.v4();

  void refresh() {
    notifyListeners();
  }

  Future<void> setCurrentUser(String? uid) async {
    _currentUserId = uid;
    final prefs = await SharedPreferences.getInstance();
    if (uid == null) {
      await prefs.remove(kSessionKey);
    } else {
      await prefs.setString(kSessionKey, uid);
    }
    notifyListeners();
  }

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(kSessionKey);
    if (uid != null && users.containsKey(uid)) {
      _currentUserId = uid;
      notifyListeners();
    }
  }

  void seed() {
    if (_seeded) return;
    _seeded = true;

    final now = DateTime.now();

    AppUser user({
      required String uid,
      required String name,
      required String email,
      required String phone,
      required String location,
      required String role,
      String avatar = '',
    }) {
      final u = AppUser(
        uid: uid,
        name: name,
        email: email,
        phone: phone,
        location: location,
        role: role,
        avatar: avatar,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      );
      users[uid] = u;
      return u;
    }

    void volunteer({
      required String uid,
      required String name,
      required String email,
      required String phone,
      required String location,
      String avatar = '',
      required List<String> skills,
      required String experience,
      required String about,
      required List<String> languages,
      required List<AvailabilityEntry> availabilityEntries,
    }) {
      volunteerProfiles[uid] = VolunteerProfile(
        volunteerId: uid,
        name: name,
        email: email,
        phone: phone,
        location: location,
        avatar: avatar,
        skills: skills,
        experience: experience,
        about: about,
        languages: languages,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      );
      availability[uid] = availabilityEntries;
    }

    TimeOfDay t(int hour, [int minute = 0]) => TimeOfDay(hour: hour, minute: minute);
    AvailabilityEntry a(String uid, String day, TimeOfDay start, TimeOfDay end) =>
        AvailabilityEntry(volunteerId: uid, day: day, startTime: start, endTime: end);

    user(
      uid: 'vol-demo',
      name: 'Sarah Johnson',
      email: 'vol@demo.com',
      phone: '+1 555 0101',
      location: 'New York, NY',
      role: 'volunteer',
      avatar: '👩',
    );
    passwords['vol-demo'] = 'demo1234';
    volunteer(
      uid: 'vol-demo',
      name: 'Sarah Johnson',
      email: 'vol@demo.com',
      phone: '+1 555 0101',
      location: 'New York, NY',
      avatar: '👩',
      skills: const ['Teaching', 'Computer Skills', 'Community Service'],
      experience: '3 years of teaching computer basics to school children.',
      about:
          'I love helping people learn new digital skills. Patient, friendly and flexible with timings.',
      languages: const ['English', 'Hindi'],
      availabilityEntries: [
        a('vol-demo', 'Monday', t(10), t(13)),
        a('vol-demo', 'Wednesday', t(14), t(18)),
        a('vol-demo', 'Saturday', t(9), t(17)),
      ],
    );

    user(
      uid: 'req-demo',
      name: 'Alex Martin',
      email: 'user@demo.com',
      phone: '+1 555 0202',
      location: 'New York, NY',
      role: 'requester',
      avatar: '🧑',
    );
    passwords['req-demo'] = 'demo1234';

    volunteer(
      uid: 'vol-2',
      name: 'Daniel Lee',
      email: 'daniel@example.com',
      phone: '+1 555 0303',
      location: 'Brooklyn, NY',
      avatar: '👨',
      skills: const ['Medical Assistance', 'Elderly Care', 'Transportation'],
      experience: '5 years as a certified first responder and caregiver.',
      about:
          'I support elderly neighbours with medical visits and daily errands whenever possible.',
      languages: const ['English', 'Korean'],
      availabilityEntries: [
        a('vol-2', 'Tuesday', t(9), t(12)),
        a('vol-2', 'Thursday', t(9), t(15)),
        a('vol-2', 'Sunday', t(8), t(11)),
      ],
    );

    volunteer(
      uid: 'vol-3',
      name: 'Priya Sharma',
      email: 'priya@example.com',
      phone: '+1 555 0404',
      location: 'Jersey City, NJ',
      avatar: '👩',
      skills: const ['Teaching', 'Child Care', 'Event Support'],
      experience: '2 years of tutoring and children\'s activity volunteering.',
      about:
          'Creative teacher who makes learning fun. Available for after-school programs and workshops.',
      languages: const ['English', 'Hindi', 'Telugu'],
      availabilityEntries: [
        a('vol-3', 'Monday', t(15), t(19)),
        a('vol-3', 'Wednesday', t(15), t(19)),
        a('vol-3', 'Friday', t(15), t(19)),
      ],
    );

    volunteer(
      uid: 'vol-4',
      name: 'Michael Chen',
      email: 'michael@example.com',
      phone: '+1 555 0505',
      location: 'Queens, NY',
      avatar: '🧔',
      skills: const ['Food Distribution', 'Community Service', 'Event Support'],
      experience: '4 years organizing food drives and community events.',
      about:
          'Passionate about food security. Coordinate weekly distribution drives across the city.',
      languages: const ['English', 'Mandarin'],
      availabilityEntries: [
        a('vol-4', 'Saturday', t(8), t(14)),
        a('vol-4', 'Sunday', t(9), t(13)),
      ],
    );

    var demo = SessionRequest(
      requestId: 'req-demo-2',
      requesterId: 'req-demo',
      volunteerId: 'vol-2',
      requesterName: 'Alex Martin',
      volunteerName: 'Daniel Lee',
      purpose: 'Elderly care assistance',
      requiredSkill: 'Elderly Care',
      date: now.add(const Duration(days: 3)),
      startTime: '10:00 AM',
      endTime: '12:00 PM',
      location: 'Brooklyn, NY',
      message:
          'Hi Daniel,\n\nI would like to request your help for an Elderly care assistance session on 18 Sep 2026 from 10:00 AM to 12:00 PM at Brooklyn, NY.\n\nI would appreciate your support for this session.\n\nPlease let me know if you are available.\n\nThank you.',
      status: 'accepted',
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now.subtract(const Duration(days: 1)),
    );
    requests[demo.requestId] = demo;
    requestIndex[demo.requestId] = demo.volunteerId;

    final chatId = demo.requestId == 'req-demo-2'
        ? _uuid.v4()
        : _uuid.v4();
    chats[chatId] = Chat(
      chatId: chatId,
      requesterId: 'req-demo',
      volunteerId: 'vol-2',
      requestId: demo.requestId,
      createdAt: now.subtract(const Duration(days: 1)),
      lastMessage: 'Thanks for accepting my request!',
      lastMessageAt: now.subtract(const Duration(hours: 5)),
    );
    messages[chatId] = [
      Message(
        messageId: _uuid.v4(),
        chatId: chatId,
        senderId: 'req-demo',
        receiverId: 'vol-2',
        text: 'Hi Daniel! Thanks for accepting my request.',
        timestamp: now.subtract(const Duration(hours: 6)),
      ),
      Message(
        messageId: _uuid.v4(),
        chatId: chatId,
        senderId: 'vol-2',
        receiverId: 'req-demo',
        text: 'Happy to help! See you on the day, Alex.',
        timestamp: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }
}