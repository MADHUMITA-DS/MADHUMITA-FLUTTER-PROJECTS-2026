import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// SKILLX AI — SERVICE & DATA MODELS
///
/// Thin, typed client for the `skillx-ai` Supabase Edge Function.
///
/// SECURITY
///   - No AI provider key and no service-role key ever live in
///     the Flutter app. The app only forwards the user's message
///     and conversation context to the authenticated Edge
///     Function, which performs all AI + database work.
///   - Only the user's own JWT is attached by supabase_flutter.
///
/// The backend decides everything about matching; this client
/// only renders what the backend really returned. No data is
/// invented here.
/// ============================================================

class SkillxAiRecommendation {
  final String userId;
  final String fullName;
  final String? profileImage;
  final String bio;
  final String college;
  final String department;
  final String yearOfStudy;
  final List<String> teachingSkills;
  final List<String> matchedSkills;
  final List<int> matchedSkillIds;
  final int exactMatches;
  final double averageRating;
  final int reviewCount;
  final String reason;

  const SkillxAiRecommendation({
    required this.userId,
    required this.fullName,
    this.profileImage,
    required this.bio,
    required this.college,
    required this.department,
    required this.yearOfStudy,
    required this.teachingSkills,
    required this.matchedSkills,
    required this.matchedSkillIds,
    required this.exactMatches,
    required this.averageRating,
    required this.reviewCount,
    required this.reason,
  });

  bool get hasRating => reviewCount > 0 && averageRating > 0;

  factory SkillxAiRecommendation.fromJson(Map<String, dynamic> json) {
    return SkillxAiRecommendation(
      userId: _string(json, 'user_id'),
      fullName: _string(json, 'full_name') == ''
          ? 'SkillX User'
          : _string(json, 'full_name'),
      profileImage: json['profile_image']?.toString(),
      bio: _string(json, 'bio'),
      college: _string(json, 'college'),
      department: _string(json, 'department'),
      yearOfStudy: _string(json, 'year_of_study'),
      teachingSkills: _stringList(json, 'teaching_skills'),
      matchedSkills: _stringList(json, 'matched_skills'),
      matchedSkillIds: _intList(json, 'matched_skill_ids'),
      exactMatches: _int(json, 'exact_matches'),
      averageRating: _double(json, 'average_rating'),
      reviewCount: _int(json, 'review_count'),
      reason: _string(json, 'reason'),
    );
  }
}

class SkillxAiResponse {
  final String message;
  final String intent;
  final String? goal;
  final List<String> skills;
  final List<String> resolvedSkills;
  final List<String> unmatchedSkills;
  final List<String> relatedSkills;
  final bool departmentFilter;
  final List<SkillxAiRecommendation> recommendations;
  final int total;
  final bool hasMore;

  const SkillxAiResponse({
    required this.message,
    required this.intent,
    this.goal,
    required this.skills,
    required this.resolvedSkills,
    required this.unmatchedSkills,
    required this.relatedSkills,
    required this.departmentFilter,
    required this.recommendations,
    required this.total,
    required this.hasMore,
  });

  factory SkillxAiResponse.fromJson(Map<String, dynamic> json) {
    final rawRecs = json['recommendations'];
    final recs = <SkillxAiRecommendation>[];

    if (rawRecs is List) {
      for (final raw in rawRecs) {
        if (raw is Map) {
          recs.add(
            SkillxAiRecommendation.fromJson(
              Map<String, dynamic>.from(raw),
            ),
          );
        }
      }
    }

    return SkillxAiResponse(
      message: _string(json, 'message'),
      intent: _string(json, 'intent'),
      goal: json['goal']?.toString(),
      skills: _stringList(json, 'skills'),
      resolvedSkills: _stringList(json, 'resolved_skills'),
      unmatchedSkills: _stringList(json, 'unmatched_skills'),
      relatedSkills: _stringList(json, 'related_skills'),
      departmentFilter: json['department_filter'] == true,
      recommendations: recs,
      total: _int(json, 'total'),
      hasMore: json['has_more'] == true,
    );
  }
}

/// One conversational turn kept in-memory for the current session
/// only. Never persisted to the database.
class SkillxAiHistoryTurn {
  final String role;
  final String message;
  final List<String> skills;

  const SkillxAiHistoryTurn({
    required this.role,
    required this.message,
    this.skills = const [],
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'message': message,
        if (skills.isNotEmpty) 'skills': skills,
      };
}

class SkillxAiException implements Exception {
  final String friendlyMessage;
  final int status;
  final String technical;

  const SkillxAiException({
    required this.friendlyMessage,
    required this.status,
    required this.technical,
  });

  @override
  String toString() => technical;
}

/// Invokes the `skillx-ai` Edge Function with the current user's
/// JWT (attached automatically by supabase_flutter).
abstract final class SkillxAiService {
  static const String _functionName = 'skillx-ai';

  static Future<SkillxAiResponse> ask({
    required String message,
    required List<SkillxAiHistoryTurn> history,
    int limit = 5,
    int offset = 0,
  }) async {
    final supabase = Supabase.instance.client;

    final user = supabase.auth.currentUser;
    if (user == null) {
      throw const SkillxAiException(
        friendlyMessage: 'You need to be signed in to use SkillX AI.',
        status: 401,
        technical: 'skillx_ai: not authenticated',
      );
    }

    try {
      final response = await supabase.functions.invoke(
        _functionName,
        body: {
          'message': message.trim(),
          'history': history.map((t) => t.toJson()).toList(),
          'limit': limit,
          'offset': offset,
        },
      );

      final data = response.data;

      if (response.status >= 400) {
        throw SkillxAiException(
          friendlyMessage: _messageFromBody(data),
          status: response.status,
          technical: 'skillx_ai: HTTP ${response.status}',
        );
      }

      if (data is Map) {
        final json = Map<String, dynamic>.from(data);
        final parsed = SkillxAiResponse.fromJson(json);

        if (parsed.message.isEmpty) {
          throw const SkillxAiException(
            friendlyMessage:
                'SkillX AI returned an empty result. Please try again.',
            status: 500,
            technical: 'skillx_ai: empty response body',
          );
        }

        return parsed;
      }

      throw const SkillxAiException(
        friendlyMessage: 'SkillX AI returned an unexpected result.',
        status: 500,
        technical: 'skillx_ai: unexpected response type',
      );
    } on SkillxAiException {
      rethrow;
    } on FunctionException catch (e) {
      // Edge Function returned a non-2xx status.
      throw SkillxAiException(
        friendlyMessage: _messageFromBody(e.details),
        status: e.status,
        technical: 'skillx_ai: function error ${e.status}: ${e.reasonPhrase}',
      );
    } on AuthException catch (e) {
      throw SkillxAiException(
        friendlyMessage: 'Your session has expired. Please sign in again.',
        status: 401,
        technical: 'skillx_ai: auth ${e.message}',
      );
    } catch (e) {
      throw SkillxAiException(
        friendlyMessage:
            'SkillX AI is temporarily unavailable. Please try again.',
        status: 0,
        technical: 'skillx_ai: network error $e',
      );
    }
  }

  static String _messageFromBody(dynamic body) {
    if (body is Map) {
      final message = body['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }
    return 'SkillX AI is temporarily unavailable. Please try again.';
  }
}

// ============================================================
// SAFE PARSING HELPERS
// ============================================================

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return '';
  if (value is String) return value;
  return value.toString();
}

int _int(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  final parsed = int.tryParse(value?.toString() ?? '');
  return parsed ?? 0;
}

double _double(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  final parsed = double.tryParse(value?.toString() ?? '');
  return parsed ?? 0;
}

List<String> _stringList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) return const [];
  return value
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

List<int> _intList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) return const [];
  return value
      .whereType<num>()
      .map((item) => item.toInt())
      .toList();
}