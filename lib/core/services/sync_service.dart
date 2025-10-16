import 'dart:convert';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'fake_api_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final FakeApiService _apiService = FakeApiService();
  bool _isSyncing = false;

  bool get isSyncing => _isSyncing;

  Future<void> startAutoSync() async {
    try {
      print('🔄 Iniciando sincronización automática...');
      await syncData();
    } catch (e) {
      print('❌ Error en sync automático: $e');
    } finally {
      Future.delayed(Duration(seconds: 30), startAutoSync);
    }
  }

  Future<void> syncData() async {
    if (_isSyncing) {
      print('🔄 Sincronización ya en progreso...');
      return;
    }
    
    _isSyncing = true;
    
    try {
      print('🚀 Iniciando sincronización completa...');
      
      await _pushLocalChanges();
      
      await _pullRemoteChanges();
      
      await _cleanupCompletedSyncs();
      
      print('✅ Sincronización completada exitosamente');
    } catch (e) {
      print('❌ Error en sincronización: $e');
      rethrow;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _pushLocalChanges() async {
    final db = await DatabaseService().database;
    
    final outbox = await db.query('sync_outbox', where: 'syncStatus = 0');
    
    if (outbox.isEmpty) {
      print('📭 No hay cambios pendientes para sincronizar');
      return;
    }
    
    print('📤 Enviando ${outbox.length} cambios pendientes al servidor...');
    
    for (final change in outbox) {
      try {
        await Future.delayed(Duration(milliseconds: 200));
        
        final changeData = {
          'tableName': change['tableName'],
          'recordId': change['recordId'],
          'operation': change['operation'],
          'data': change['data'] != null ? jsonDecode(change['data'] as String) : null,
          'localUpdatedAt': change['createdAt'],
        };
        
        if (DateTime.now().millisecond % 15 == 0) {
          throw Exception('🌐 Error de red simulado durante push');
        }
        
        await _apiService.pushChange(changeData);
        
        await db.update(
          'sync_outbox',
          {
            'syncStatus': 2, 
            'lastRetry': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [change['id']],
        );
        
        print('✅ Cambio sincronizado: ${change['tableName']} #${change['recordId']} (${change['operation']})');
      } catch (e) {
        print('❌ Falló sincronización de cambio: $e');
        
        final currentRetryCount = int.tryParse(change['retryCount'].toString()) ?? 0;
        final retryCount = currentRetryCount + 1;
        
        final backoffDelay = Duration(seconds: pow(2, retryCount).toInt());
        
        await DatabaseService().updateSyncRetryCount(
          change['id'] as int, 
          retryCount
        );
        
        if (retryCount >= 5) {
          print('🔄 Cambio con demasiados reintentos, marcando como fallido: ${change['id']}');
          await db.update(
            'sync_outbox',
            {'syncStatus': 3}, 
            where: 'id = ?',
            whereArgs: [change['id']],
          );
        } else {
          print('⏰ Reintentando en ${backoffDelay.inSeconds}s...');
          await Future.delayed(backoffDelay);
        }
      }
    }
  }

  Future<void> _pullRemoteChanges() async {
    try {
      final lastSync = await _getLastSyncTimestamp();
      
      print('📥 Obteniendo cambios remotos desde $lastSync...');
      
      await Future.delayed(Duration(milliseconds: 500));
      
      if (DateTime.now().millisecond % 20 == 0) {
        throw Exception('🌐 Error de red simulado durante pull');
      }
      
      final changes = await _apiService.pullChanges(lastSync);
      
      await _applyRemoteChanges(changes);
      
      await _updateLastSyncTimestamp();
      
      print('✅ Cambios remotos aplicados: ${changes.length} registros');
    } catch (e) {
      print('❌ Error obteniendo cambios remotos: $e');
      rethrow;
    }
  }

  Future<DateTime> _getLastSyncTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSyncMillis = prefs.getInt('last_sync_timestamp') ?? 0;
    return lastSyncMillis > 0 
        ? DateTime.fromMillisecondsSinceEpoch(lastSyncMillis)
        : DateTime.now().subtract(Duration(days: 7));
  }

  Future<void> _updateLastSyncTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_sync_timestamp', DateTime.now().millisecondsSinceEpoch);
    print('🕐 Timestamp de sync actualizado: ${DateTime.now()}');
  }

  Future<void> _applyRemoteChanges(List<Map<String, dynamic>> changes) async {
    if (changes.isEmpty) {
      print('📭 No hay cambios remotos para aplicar');
      return;
    }
    
    final db = await DatabaseService().database;
    
    int appliedCount = 0;
    int skippedCount = 0;
    
    for (final change in changes) {
      try {
        final wasApplied = await _applyChangeWithConflictResolution(db, change);
        if (wasApplied) {
          appliedCount++;
        } else {
          skippedCount++;
        }
      } catch (e) {
        print('❌ Error aplicando cambio remoto: $e');
        skippedCount++;
      }
    }
    
    print('📊 Resumen sync: $appliedCount aplicados, $skippedCount ignorados');
  }

  Future<bool> _applyChangeWithConflictResolution(
    Database db, 
    Map<String, dynamic> change
  ) async {
    final table = change['tableName'] as String;
    final operation = change['operation'] as String;
    final changeData = change['data'] as Map<String, dynamic>;
    
    if (operation == 'DELETE') {
      await db.update(
        table,
        {
          'deleted': 1, 
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
          'syncStatus': 1
        },
        where: 'id = ?',
        whereArgs: [changeData['id']],
      );
      return true;
    }
    
    final existing = await db.query(
      table,
      where: 'id = ? AND deleted = 0',
      whereArgs: [changeData['id']],
    );
    
    if (existing.isNotEmpty) {
      final localRecord = existing.first;
      final localUpdatedAt = DateTime.fromMillisecondsSinceEpoch(localRecord['updatedAt'] as int);
      final remoteUpdatedAt = DateTime.fromMillisecondsSinceEpoch(changeData['updatedAt'] as int);
      
      if (remoteUpdatedAt.isAfter(localUpdatedAt)) {
        await db.update(
          table, 
          {
            ...changeData,
            'syncStatus': 1,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?', 
          whereArgs: [changeData['id']]
        );
        print('🔄 Registro actualizado (remoto más reciente): ${table} #${changeData['id']}');
        return true;
      } else {
        print('📋 Registro ignorado (local más reciente): ${table} #${changeData['id']}');
        return false;
      }
    } else {
      await db.insert(table, {
        ...changeData,
        'syncStatus': 1,
      });
      print('🆕 Nuevo registro insertado: ${table} #${changeData['id']}');
      return true;
    }
  }

  Future<void> _cleanupCompletedSyncs() async {
    final db = await DatabaseService().database;
    final weekAgo = DateTime.now().subtract(Duration(days: 7)).millisecondsSinceEpoch;
    
    final result = await db.delete(
      'sync_outbox',
      where: 'syncStatus = 2 AND createdAt < ?',
      whereArgs: [weekAgo],
    );
    
    if (result > 0) {
      print('🧹 Limpiados $result registros de sync antiguos');
    }
  }

  Future<Map<String, dynamic>> getSyncStatus() async {
    final db = await DatabaseService().database;
    final pendingChanges = await db.query('sync_outbox', where: 'syncStatus IN (0,1)');
    final failedChanges = await db.query('sync_outbox', where: 'syncStatus = 3');
    
    final lastSync = await _getLastSyncTimestamp();
    
    return {
      'isSyncing': _isSyncing,
      'pendingChanges': pendingChanges.length,
      'failedChanges': failedChanges.length,
      'lastSync': lastSync,
      'lastSyncFormatted': _formatLastSync(lastSync),
    };
  }

  String _formatLastSync(DateTime lastSync) {
    final now = DateTime.now();
    final difference = now.difference(lastSync);
    
    if (difference.inMinutes < 1) return 'Hace unos segundos';
    if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
    return 'Hace ${difference.inDays} días';
  }

  Future<void> manualSync() async {
    print('👤 Sincronización manual iniciada por usuario');
    await syncData();
  }

  Future<void> forceSync() async {
    print('🔧 Forzando sincronización completa...');
    await syncData();
  }

  Future<void> resetSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_sync_timestamp');
    print('🔄 Estado de sync reseteado');
  }

  Future<Map<String, dynamic>> getDetailedStats() async {
    final db = await DatabaseService().database;
    
    final pendingResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus IN (0,1)'
    );
    final failedResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus = 3'
    );
    final completedResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus = 2'
    );
    
    final lastSync = await _getLastSyncTimestamp();
    
    return {
      'isSyncing': _isSyncing,
      'pending': pendingResult.first.values.first as int,
      'failed': failedResult.first.values.first as int,
      'completed': completedResult.first.values.first as int,
      'total': (pendingResult.first.values.first as int) + 
               (failedResult.first.values.first as int) + 
               (completedResult.first.values.first as int),
      'lastSync': lastSync,
      'lastSyncFormatted': _formatLastSync(lastSync),
      'syncEnabled': true,
    };
  }

  Future<bool> hasPendingChanges() async {
    final db = await DatabaseService().database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus IN (0,1)'
    );
    return (result.first.values.first as int) > 0;
  }

  Future<List<Map<String, dynamic>>> getSyncHistory({int limit = 10}) async {
    final db = await DatabaseService().database;
    return await db.query(
      'sync_outbox',
      orderBy: 'createdAt DESC',
      limit: limit,
    );
  }
}