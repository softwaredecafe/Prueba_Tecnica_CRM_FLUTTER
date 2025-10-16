enum OpportunityStage {
  newStage,
  qualified,
  proposal,
  won,
  lost,
}

extension OpportunityStageExtension on OpportunityStage {
  String get name {
    switch (this) {
      case OpportunityStage.newStage:
        return 'New';
      case OpportunityStage.qualified:
        return 'Qualified';
      case OpportunityStage.proposal:
        return 'Proposal';
      case OpportunityStage.won:
        return 'Won';
      case OpportunityStage.lost:
        return 'Lost';
    }
  }

  String get displayName {
    switch (this) {
      case OpportunityStage.newStage:
        return 'Nuevo';
      case OpportunityStage.qualified:
        return 'Calificado';
      case OpportunityStage.proposal:
        return 'Propuesta';
      case OpportunityStage.won:
        return 'Ganado';
      case OpportunityStage.lost:
        return 'Perdido';
    }
  }
}

class Opportunity {
  final int? id;
  final String title;
  final int contactId;
  final double amount;
  final int probability;
  final DateTime closeDate;
  final OpportunityStage stage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;

  Opportunity({
    this.id,
    required this.title,
    required this.contactId,
    required this.amount,
    required this.probability,
    required this.closeDate,
    required this.stage,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deleted = false,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'contactId': contactId,
      'amount': amount,
      'probability': probability,
      'closeDate': closeDate.millisecondsSinceEpoch,
      'stage': stage.index,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'deleted': deleted ? 1 : 0,
    };
  }

  factory Opportunity.fromMap(Map<String, dynamic> map) {
    return Opportunity(
      id: map['id'],
      title: map['title'],
      contactId: map['contactId'],
      amount: map['amount'],
      probability: map['probability'],
      closeDate: DateTime.fromMillisecondsSinceEpoch(map['closeDate']),
      stage: OpportunityStage.values[map['stage']],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt']),
      deleted: map['deleted'] == 1,
    );
  }

  Opportunity copyWith({
    int? id,
    String? title,
    int? contactId,
    double? amount,
    int? probability,
    DateTime? closeDate,
    OpportunityStage? stage,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? deleted,
  }) {
    return Opportunity(
      id: id ?? this.id,
      title: title ?? this.title,
      contactId: contactId ?? this.contactId,
      amount: amount ?? this.amount,
      probability: probability ?? this.probability,
      closeDate: closeDate ?? this.closeDate,
      stage: stage ?? this.stage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }
}
