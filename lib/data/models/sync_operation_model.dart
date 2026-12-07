/// Types of mutations that can be queued offline and synced when reconnected.
enum SyncOperationType {
  createCategory,
  updateCategory,
  updateCategoryPin,
  deleteCategory,
  createTask,
  updateTask,
  updateTaskCompleted,
  deleteTask,
  updateProfile,
}

/// Serializable representation of a pending offline mutation.
class SyncOperationModel {
  final String opId;
  final SyncOperationType type;
  final String entityId;
  final Map<String, dynamic> payload;
  final String createdAt;

  SyncOperationModel({
    required this.opId,
    required this.type,
    required this.entityId,
    required this.payload,
    required this.createdAt,
  });

  factory SyncOperationModel.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? '';
    final parsedType = SyncOperationType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => SyncOperationType.updateTask,
    );

    final rawPayload = json['payload'];
    final Map<String, dynamic> payloadMap = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : <String, dynamic>{};

    return SyncOperationModel(
      opId: json['opId']?.toString() ?? '',
      type: parsedType,
      entityId: json['entityId']?.toString() ?? '',
      payload: payloadMap,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'opId': opId,
      'type': type.name,
      'entityId': entityId,
      'payload': payload,
      'createdAt': createdAt,
    };
  }

  SyncOperationModel copyWith({
    String? opId,
    SyncOperationType? type,
    String? entityId,
    Map<String, dynamic>? payload,
    String? createdAt,
  }) {
    return SyncOperationModel(
      opId: opId ?? this.opId,
      type: type ?? this.type,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
