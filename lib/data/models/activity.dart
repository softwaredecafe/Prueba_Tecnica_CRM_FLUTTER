import 'package:flutter/material.dart';

enum ActivityType {
  note,
  call,
  meeting,
}

extension ActivityTypeExtension on ActivityType {
  String get name {
    switch (this) {
      case ActivityType.note:
        return 'Note';
      case ActivityType.call:
        return 'Call';
      case ActivityType.meeting:
        return 'Meeting';
    }
  }

  String get displayName {
    switch (this) {
      case ActivityType.note:
        return 'Nota';
      case ActivityType.call:
        return 'Llamada';
      case ActivityType.meeting:
        return 'Reunión';
    }
  }

  IconData get icon {
    switch (this) {
      case ActivityType.note:
        return Icons.note;
      case ActivityType.call:
        return Icons.phone;
      case ActivityType.meeting:
        return Icons.people;
    }
  }
}

class Activity {
  final int? id;
  final ActivityType type;
  final String content;
  final int? contactId;
  final int? opportunityId;
  final DateTime? dueAt;
  final bool notify;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;
  final int? syncStatus;
  final int? notificationId;

  Activity({
    this.id,
    required this.type,
    required this.content,
    this.contactId,
    this.opportunityId,
    this.dueAt,
    this.notify = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deleted = false,
    this.syncStatus = 0,
    this.notificationId,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'content': content,
      'contactId': contactId,
      'opportunityId': opportunityId,
      'dueAt': dueAt?.millisecondsSinceEpoch,
      'notify': notify ? 1 : 0,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'deleted': deleted ? 1 : 0,
      'syncStatus': syncStatus ?? 0,
      'notificationId': notificationId,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] as int?,
      type: ActivityType.values[map['type'] as int],
      content: map['content'] as String,
      contactId: map['contactId'] as int?,
      opportunityId: map['opportunityId'] as int?,
      dueAt: map['dueAt'] != null ? DateTime.fromMillisecondsSinceEpoch(map['dueAt'] as int) : null,
      notify: (map['notify'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
      deleted: (map['deleted'] as int) == 1,
      syncStatus: map['syncStatus'] as int?,
      notificationId: map['notificationId'] as int?,
    );
  }

  Activity copyWith({
    int? id,
    ActivityType? type,
    String? content,
    int? contactId,
    int? opportunityId,
    DateTime? dueAt,
    bool? notify,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? deleted,
    int? syncStatus,
    int? notificationId,
  }) {
    return Activity(
      id: id ?? this.id,
      type: type ?? this.type,
      content: content ?? this.content,
      contactId: contactId ?? this.contactId,
      opportunityId: opportunityId ?? this.opportunityId,
      dueAt: dueAt ?? this.dueAt,
      notify: notify ?? this.notify,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      syncStatus: syncStatus ?? this.syncStatus,
      notificationId: notificationId ?? this.notificationId,
    );
  }

  @override
  String toString() {
    return 'Activity(id: $id, type: $type, content: $content, contactId: $contactId, opportunityId: $opportunityId, dueAt: $dueAt, notify: $notify, createdAt: $createdAt, updatedAt: $updatedAt, deleted: $deleted, syncStatus: $syncStatus, notificationId: $notificationId)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is Activity &&
        other.id == id &&
        other.type == type &&
        other.content == content &&
        other.contactId == contactId &&
        other.opportunityId == opportunityId &&
        other.dueAt == dueAt &&
        other.notify == notify &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.deleted == deleted &&
        other.syncStatus == syncStatus &&
        other.notificationId == notificationId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        type.hashCode ^
        content.hashCode ^
        contactId.hashCode ^
        opportunityId.hashCode ^
        dueAt.hashCode ^
        notify.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        deleted.hashCode ^
        syncStatus.hashCode ^
        notificationId.hashCode;
  }
}