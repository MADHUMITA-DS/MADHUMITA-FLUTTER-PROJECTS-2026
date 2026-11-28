class SessionRequest {
  final String requestId;
  final String requesterId;
  final String volunteerId;
  final String requesterName;
  final String volunteerName;
  final String purpose;
  final String requiredSkill;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String location;
  final String message;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const SessionRequest({
    required this.requestId,
    required this.requesterId,
    required this.volunteerId,
    required this.requesterName,
    required this.volunteerName,
    required this.purpose,
    required this.requiredSkill,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.message,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isCompleted => status == 'completed';

  SessionRequest copyWith({String? status, DateTime? updatedAt}) {
    return SessionRequest(
      requestId: requestId,
      requesterId: requesterId,
      volunteerId: volunteerId,
      requesterName: requesterName,
      volunteerName: volunteerName,
      purpose: purpose,
      requiredSkill: requiredSkill,
      date: date,
      startTime: startTime,
      endTime: endTime,
      location: location,
      message: message,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}