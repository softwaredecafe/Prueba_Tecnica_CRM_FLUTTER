
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final bool _isInitialized = true; 

  Future<void> initialize() async {
    print('✅ Servicio de notificaciones inicializado (modo simulado)');
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    print('🔔 [SIMULADO] Notificación programada: "$title" para ${scheduledDate.toString()}');
    print('📝 Contenido: $body');
  }

  Future<void> scheduleFromActivity({
    required int id,
    required String activityType,
    required String content,
    required DateTime dueAt,
  }) async {
    final title = _getNotificationTitle(activityType);
    
    await scheduleNotification(
      id: id,
      title: title,
      body: content,
      scheduledDate: dueAt,
    );
  }

  String _getNotificationTitle(String activityType) {
    switch (activityType) {
      case 'note':
        return 'Nota Recordatoria';
      case 'call':
        return 'Llamada Programada';
      case 'meeting':
        return 'Reunión Programada';
      default:
        return 'Recordatorio CRM';
    }
  }

  Future<void> cancelNotification(int id) async {
    print('🔔 [SIMULADO] Notificación cancelada: $id');
  }

  Future<void> cancelAllNotifications() async {
    print('🔔 [SIMULADO] Todas las notificaciones canceladas');
  }
}