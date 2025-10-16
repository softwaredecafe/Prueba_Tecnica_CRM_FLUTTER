import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

import '../../data/models/contact.dart';
import '../../data/models/opportunity.dart';
import '../../data/models/activity.dart';
import '../../data/models/user.dart';
import '../models/password_reset_token.dart';
import 'sync_service.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;
  bool _isInitialized = false;

  Future<Database> get database async {
    if (!_isInitialized) {
      await initializeDatabase();
    }
    return _database!;
  }

  Future<void> initializeDatabase() async {
    if (_isInitialized) return;

    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'mini_crm.db');
      
      _database = await openDatabase(
        path,
        version: 7,
        onCreate: _createDatabase,
        onUpgrade: _upgradeDatabase,
      );
      
      _isInitialized = true;
      await addSampleData();
      
      print('✅ Base de datos inicializada correctamente en: $path');
    } catch (e) {
      print('❌ Error inicializando base de datos: $e');
      rethrow;
    }
  }

  Future<void> _createDatabase(Database db, int version) async {
    await _createUsersTable(db);
    await _createPasswordResetTokensTable(db);
    await _createMainTables(db);
    await _createSyncOutboxTable(db);
  }

  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createSyncOutboxTable(db);
    }
    if (oldVersion < 3) {
      await _addSyncStatusToTables(db);
    }
    if (oldVersion < 4) {
      await _createUsersTable(db);
    }
    if (oldVersion < 5) {
      await db.execute('DROP TABLE IF EXISTS sync_outbox');
      await _createSyncOutboxTable(db);
      await _createPasswordResetTokensTable(db);
    }
    if (oldVersion < 6) {
      await _addPasswordSaltToUsers(db);
    }
    if (oldVersion < 7) {
      await _createPasswordResetTokensTable(db);
    }
  }


  Future<void> _createPasswordResetTokensTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS password_reset_tokens(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL,
        token TEXT NOT NULL UNIQUE,
        createdAt INTEGER NOT NULL,
        expiresAt INTEGER NOT NULL,
        used INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        passwordSalt TEXT,
        phone TEXT NOT NULL,
        avatar TEXT,
        socialProvider TEXT,
        socialId TEXT,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _addPasswordSaltToUsers(Database db) async {
    try {
      await db.execute('ALTER TABLE users ADD COLUMN passwordSalt TEXT');
      print('✅ Columna passwordSalt agregada a tabla users');
    } catch (e) {
      print('⚠️ Error agregando passwordSalt: $e');
    }
  }

  Future<void> _createMainTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS contacts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        company TEXT,
        email TEXT,
        phone TEXT,
        avatar TEXT,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0,
        syncStatus INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS opportunities(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        contactId INTEGER NOT NULL,
        amount REAL NOT NULL,
        probability INTEGER NOT NULL,
        closeDate INTEGER NOT NULL,
        stage INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0,
        syncStatus INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (contactId) REFERENCES contacts (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activities(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type INTEGER NOT NULL,
        content TEXT NOT NULL,
        contactId INTEGER,
        opportunityId INTEGER,
        dueAt INTEGER,
        notify INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0,
        syncStatus INTEGER NOT NULL DEFAULT 0,
        notificationId INTEGER,
        FOREIGN KEY (contactId) REFERENCES contacts (id),
        FOREIGN KEY (opportunityId) REFERENCES opportunities (id)
      )
    ''');
  }

  Future<void> _addSyncStatusToTables(Database db) async {
    try {
      await db.execute('ALTER TABLE contacts ADD COLUMN syncStatus INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE opportunities ADD COLUMN syncStatus INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE activities ADD COLUMN syncStatus INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE activities ADD COLUMN notificationId INTEGER');
    } catch (e) {
    }
  }

  Future<void> _createSyncOutboxTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_outbox(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tableName TEXT NOT NULL,
        recordId INTEGER NOT NULL,
        operation TEXT NOT NULL,
        data TEXT,
        createdAt INTEGER NOT NULL,
        retryCount INTEGER NOT NULL DEFAULT 0,
        lastRetry INTEGER,
        syncStatus INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }


  Future<void> _addToSyncOutbox({
    required String tableName,
    required int recordId,
    required String operation,
    required Map<String, dynamic> data,
  }) async {
    final db = await database;
    
    try {
      await db.insert('sync_outbox', {
        'tableName': tableName,
        'recordId': recordId,
        'operation': operation,
        'data': jsonEncode(data),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'retryCount': 0,
        'lastRetry': null,
        'syncStatus': 0, // 0 = pendiente, 1 = en progreso, 2 = completado, 3 = fallido
      });
      
      print('📦 Operación agregada a outbox: $tableName #$recordId ($operation)');
      
      _startAutoSync();
    } catch (e) {
      print('❌ Error agregando a outbox: $e');
    }
  }

  void _startAutoSync() {
    Future.delayed(Duration(seconds: 2), () async {
      try {
        final SyncService syncService = SyncService();
        await syncService.syncData();
      } catch (e) {
        print('❌ Error en sync automático: $e');
      }
    });
  }


  Future<int> insertUser(User user) async {
    final db = await database;
    
    final existingUser = await getUserByEmail(user.email);
    if (existingUser != null) {
      throw Exception('El email ya está registrado');
    }

    final id = await db.insert('users', user.toMap());
    return id;
  }
  
  Future<int> updateUser(User user) async {
    final db = await database;
    
    final result = await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
    
    return result;
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<User?> getUserById(int id) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }
  

  Future<int> insertPasswordResetToken(PasswordResetToken token) async {
    final db = await database;
    return await db.insert('password_reset_tokens', token.toMap());
  }
  
  Future<bool> validateResetToken(String email, String token) async {
    final db = await database;
    final maps = await db.query(
      'password_reset_tokens',
      where: 'email = ? AND token = ? AND used = 0',
      whereArgs: [email, token],
    );
    
    if (maps.isEmpty) return false;
    
    final resetToken = PasswordResetToken.fromMap(maps.first);
    return resetToken.isValid;
  }
  
  Future<void> markResetTokenAsUsed(String email, String token) async {
    final db = await database;
    await db.update(
      'password_reset_tokens',
      {'used': 1},
      where: 'email = ? AND token = ?',
      whereArgs: [email, token],
    );
  }
  
  Future<void> cleanupExpiredTokens() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.delete(
      'password_reset_tokens',
      where: 'expiresAt < ? OR used = 1',
      whereArgs: [now],
    );
  }

  Future<bool> validateUser(String email, String password) async {
    final user = await getUserByEmail(email);
    return user != null && user.password == password;
  }

  Future<List<User>> getAllUsers() async {
    try {
      final db = await database;
      final maps = await db.query('users', orderBy: 'createdAt DESC');
      return maps.map((map) => User.fromMap(map)).toList();
    } catch (e) {
      return [];
    }
  }


  Future<int> insertContact(Contact contact) async {
    final db = await database;
    final now = DateTime.now();
    final contactWithTimestamps = contact.copyWith(
      createdAt: now,
      updatedAt: now,
    );
    
    final id = await db.insert('contacts', contactWithTimestamps.toMap());
    
    await _addToSyncOutbox(
      tableName: 'contacts',
      recordId: id,
      operation: 'INSERT',
      data: contactWithTimestamps.toMap(),
    );
    
    return id;
  }

  Future<List<Contact>> getContacts() async {
    try {
      final db = await database;
      final maps = await db.query(
        'contacts',
        where: 'deleted = 0',
        orderBy: 'updatedAt DESC',
      );
      return maps.map((map) => Contact.fromMap(map)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<Contact?> getContact(int id) async {
    final db = await database;
    final maps = await db.query(
      'contacts',
      where: 'id = ? AND deleted = 0',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Contact.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateContact(Contact contact) async {
    final db = await database;
    final updatedContact = contact.copyWith(updatedAt: DateTime.now());
    
    final result = await db.update(
      'contacts',
      updatedContact.toMap(),
      where: 'id = ?',
      whereArgs: [contact.id],
    );
    
    if (result > 0) {
      await _addToSyncOutbox(
        tableName: 'contacts',
        recordId: contact.id!,
        operation: 'UPDATE',
        data: updatedContact.toMap(),
      );
    }
    
    return result;
  }

  Future<int> deleteContact(int id) async {
    final db = await database;
    final result = await db.update(
      'contacts',
      {
        'deleted': 1,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result > 0) {
      await _addToSyncOutbox(
        tableName: 'contacts',
        recordId: id,
        operation: 'DELETE',
        data: {'id': id},
      );
    }
    
    return result;
  }


  Future<int> insertOpportunity(Opportunity opportunity) async {
    final contact = await getContact(opportunity.contactId);
    if (contact == null) {
      throw Exception('Contacto no existe');
    }

    final db = await database;
    final now = DateTime.now();
    final opportunityWithTimestamps = opportunity.copyWith(
      createdAt: now,
      updatedAt: now,
    );
    
    final id = await db.insert('opportunities', opportunityWithTimestamps.toMap());
    
    await _addToSyncOutbox(
      tableName: 'opportunities',
      recordId: id,
      operation: 'INSERT',
      data: opportunityWithTimestamps.toMap(),
    );
    
    return id;
  }

  Future<List<Opportunity>> getOpportunities() async {
    try {
      final db = await database;
      final maps = await db.query(
        'opportunities',
        where: 'deleted = 0',
        orderBy: 'updatedAt DESC',
      );
      return maps.map((map) => Opportunity.fromMap(map)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Opportunity>> getOpportunitiesByStage(OpportunityStage stage) async {
    final db = await database;
    final maps = await db.query(
      'opportunities',
      where: 'stage = ? AND deleted = 0',
      whereArgs: [stage.index],
      orderBy: 'updatedAt DESC',
    );
    return maps.map((map) => Opportunity.fromMap(map)).toList();
  }

  Future<Map<OpportunityStage, List<Opportunity>>> getOpportunitiesByStages() async {
    final stages = OpportunityStage.values;
    final Map<OpportunityStage, List<Opportunity>> result = {};
    
    for (final stage in stages) {
      final opportunities = await getOpportunitiesByStage(stage);
      result[stage] = opportunities;
    }
    
    return result;
  }

  Future<int> getOpportunityCountByStage(OpportunityStage stage) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM opportunities WHERE stage = ? AND deleted = 0',
      [stage.index]
    );
    return result.first.values.first as int;
  }

  Future<int> updateOpportunity(Opportunity opportunity) async {
    final db = await database;
    final updatedOpportunity = opportunity.copyWith(updatedAt: DateTime.now());
    
    final result = await db.update(
      'opportunities',
      updatedOpportunity.toMap(),
      where: 'id = ?',
      whereArgs: [opportunity.id],
    );
    
    if (result > 0) {
      await _addToSyncOutbox(
        tableName: 'opportunities',
        recordId: opportunity.id!,
        operation: 'UPDATE',
        data: updatedOpportunity.toMap(),
      );
    }
    
    return result;
  }

  Future<int> updateOpportunityStage(int id, OpportunityStage stage) async {
    final db = await database;
    final result = await db.update(
      'opportunities',
      {
        'stage': stage.index,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result > 0) {
      final opportunity = await getOpportunity(id);
      if (opportunity != null) {
        await _addToSyncOutbox(
          tableName: 'opportunities',
          recordId: id,
          operation: 'UPDATE',
          data: opportunity.copyWith(
            stage: stage,
            updatedAt: DateTime.now(),
          ).toMap(),
        );
      }
    }
    
    return result;
  }

  Future<Opportunity?> getOpportunity(int id) async {
    final db = await database;
    final maps = await db.query(
      'opportunities',
      where: 'id = ? AND deleted = 0',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Opportunity.fromMap(maps.first);
    }
    return null;
  }


  Future<int> insertActivity(Activity activity) async {
    final db = await database;
    final now = DateTime.now();
    final activityWithTimestamps = activity.copyWith(
      createdAt: now,
      updatedAt: now,
    );
    
    final id = await db.insert('activities', activityWithTimestamps.toMap());
    
    await _addToSyncOutbox(
      tableName: 'activities',
      recordId: id,
      operation: 'INSERT',
      data: activityWithTimestamps.toMap(),
    );
    
    return id;
  }
  
  Future<Activity?> getActivity(int id) async {
    final db = await database;
    final maps = await db.query(
      'activities',
      where: 'id = ? AND deleted = 0',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Activity.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Activity>> getActivities() async {
    try {
      final db = await database;
      final maps = await db.query(
        'activities',
        where: 'deleted = 0',
        orderBy: 'dueAt ASC, createdAt DESC',
      );
      return maps.map((map) => Activity.fromMap(map)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Activity>> getActivitiesByContact(int contactId) async {
    final db = await database;
    final maps = await db.query(
      'activities',
      where: 'contactId = ? AND deleted = 0',
      whereArgs: [contactId],
      orderBy: 'dueAt ASC, createdAt DESC',
    );
    return maps.map((map) => Activity.fromMap(map)).toList();
  }

  Future<List<Activity>> getActivitiesByOpportunity(int opportunityId) async {
    final db = await database;
    final maps = await db.query(
      'activities',
      where: 'opportunityId = ? AND deleted = 0',
      whereArgs: [opportunityId],
      orderBy: 'dueAt ASC, createdAt DESC',
    );
    return maps.map((map) => Activity.fromMap(map)).toList();
  }

  Future<int> updateActivity(Activity activity) async {
    final db = await database;
    final updatedActivity = activity.copyWith(updatedAt: DateTime.now());
    
    final result = await db.update(
      'activities',
      updatedActivity.toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
    
    if (result > 0) {
      await _addToSyncOutbox(
        tableName: 'activities',
        recordId: activity.id!,
        operation: 'UPDATE',
        data: updatedActivity.toMap(),
      );
    }
    
    return result;
  }

  Future<int> deleteActivity(int id) async {
    final db = await database;
    final result = await db.update(
      'activities',
      {
        'deleted': 1,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (result > 0) {
      await _addToSyncOutbox(
        tableName: 'activities',
        recordId: id,
        operation: 'DELETE',
        data: {'id': id},
      );
    }
    
    return result;
  }


  Future<List<Map<String, dynamic>>> getPendingSyncOperations() async {
    final db = await database;
    return await db.query('sync_outbox', 
      where: 'syncStatus IN (0,1)',
      orderBy: 'createdAt ASC'
    );
  }

  Future<void> removeFromSyncOutbox(int id) async {
    final db = await database;
    await db.delete('sync_outbox', where: 'id = ?', whereArgs: [id]);
    print('🗑️  Operación removida del outbox: $id');
  }

  Future<void> updateSyncRetryCount(int id, int retryCount) async {
    final db = await database;
    await db.update(
      'sync_outbox',
      {
        'retryCount': retryCount,
        'lastRetry': DateTime.now().millisecondsSinceEpoch,
        'syncStatus': retryCount >= 5 ? 3 : 0, 
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> cleanupOldSyncRecords() async {
    final db = await database;
    final weekAgo = DateTime.now().subtract(Duration(days: 7)).millisecondsSinceEpoch;
    
    final result = await db.delete(
      'sync_outbox',
      where: 'createdAt < ? AND syncStatus = 2',
      whereArgs: [weekAgo],
    );
    
    if (result > 0) {
      print('🧹 Limpiados $result registros de sync antiguos');
    }
  }

  Future<Map<String, dynamic>> getSyncStats() async {
    final db = await database;
    
    final pendingResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus IN (0,1)'
    );
    final failedResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus = 3'
    );
    final completedResult = await db.rawQuery(
      'SELECT COUNT(*) FROM sync_outbox WHERE syncStatus = 2'
    );
    
    return {
      'pending': pendingResult.first.values.first as int,
      'failed': failedResult.first.values.first as int,
      'completed': completedResult.first.values.first as int,
      'total': (pendingResult.first.values.first as int) + 
               (failedResult.first.values.first as int) + 
               (completedResult.first.values.first as int),
    };
  }


  Future<List<Contact>> searchContacts(String query) async {
    final db = await database;
    final maps = await db.query(
      'contacts',
      where: 'deleted = 0 AND (name LIKE ? OR company LIKE ? OR email LIKE ?)',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'updatedAt DESC',
    );
    return maps.map((map) => Contact.fromMap(map)).toList();
  }

  Future<List<Opportunity>> getOpportunitiesWithFilters({
    OpportunityStage? stage,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
  }) async {
    final db = await database;
    
    String whereClause = 'deleted = 0';
    List<dynamic> whereArgs = [];
    
    if (stage != null) {
      whereClause += ' AND stage = ?';
      whereArgs.add(stage.index);
    }
    
    if (startDate != null) {
      whereClause += ' AND closeDate >= ?';
      whereArgs.add(startDate.millisecondsSinceEpoch);
    }
    
    if (endDate != null) {
      whereClause += ' AND closeDate <= ?';
      whereArgs.add(endDate.millisecondsSinceEpoch);
    }
    
    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause += ' AND title LIKE ?';
      whereArgs.add('%$searchQuery%');
    }
    
    final maps = await db.query(
      'opportunities',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'updatedAt DESC',
    );
    
    return maps.map((map) => Opportunity.fromMap(map)).toList();
  }


  Future<String> exportOpportunitiesToCsv({
    OpportunityStage? stage,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final opportunities = await getOpportunitiesWithFilters(
      stage: stage,
      startDate: startDate,
      endDate: endDate,
    );
    
    final csvBuffer = StringBuffer();
    
    csvBuffer.writeln('title,contact,stage,amount,probability,closeDate');
    
    for (final opportunity in opportunities) {
      final contact = await getContact(opportunity.contactId);
      final contactName = contact?.name ?? 'Unknown';
      final stageName = opportunity.stage.toString().split('.').last;
      
      final closeDate = opportunity.closeDate;
      
      csvBuffer.writeln(
        '"${opportunity.title}","$contactName","$stageName",'
        '${opportunity.amount},${opportunity.probability},'
        '"${closeDate.toIso8601String()}"'
      );
    }
    
    return csvBuffer.toString();
  }


  Future<Map<String, dynamic>> getDashboardStats() async {
    final db = await database;
    
    final totalContactsResult = await db.rawQuery('SELECT COUNT(*) FROM contacts WHERE deleted = 0');
    final totalContacts = totalContactsResult.first.values.first as int;
    
    final totalOpportunitiesResult = await db.rawQuery('SELECT COUNT(*) FROM opportunities WHERE deleted = 0');
    final totalOpportunities = totalOpportunitiesResult.first.values.first as int;
    
    final totalActivitiesResult = await db.rawQuery('SELECT COUNT(*) FROM activities WHERE deleted = 0');
    final totalActivities = totalActivitiesResult.first.values.first as int;
    
    final pendingSyncResult = await db.rawQuery('SELECT COUNT(*) FROM sync_outbox WHERE syncStatus IN (0,1)');
    final pendingSync = pendingSyncResult.first.values.first as int;

    final totalUsersResult = await db.rawQuery('SELECT COUNT(*) FROM users');
    final totalUsers = totalUsersResult.first.values.first as int;
    
    return {
      'totalContacts': totalContacts,
      'totalOpportunities': totalOpportunities,
      'totalActivities': totalActivities,
      'pendingSync': pendingSync,
      'totalUsers': totalUsers,
    };
  }
  

  Future<void> cleanupDuplicateContacts() async {
    try {
      final db = await database;
      
      final result = await db.rawDelete('''
        DELETE FROM contacts 
        WHERE id NOT IN (
          SELECT MIN(id) 
          FROM contacts 
          WHERE deleted = 0
          GROUP BY name, email
          HAVING COUNT(*) > 1
        ) AND deleted = 0
      ''');
      
      print('✅ Contactos duplicados eliminados: $result registros');
    } catch (e) {
      print('⚠️ Error limpiando contactos duplicados: $e');
    }
  }

  Future<void> cleanupDuplicateOpportunities() async {
    try {
      final db = await database;
      
      final result = await db.rawDelete('''
        DELETE FROM opportunities 
        WHERE id NOT IN (
          SELECT MIN(id) 
          FROM opportunities 
          WHERE deleted = 0
          GROUP BY title, contactId
          HAVING COUNT(*) > 1
        ) AND deleted = 0
      ''');
      
      print('✅ Oportunidades duplicadas eliminadas: $result registros');
    } catch (e) {
      print('⚠️ Error limpiando oportunidades duplicadas: $e');
    }
  }

  Future<Map<String, int>> checkDuplicates() async {
    final db = await database;
    
    final contactDuplicates = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM contacts 
      WHERE deleted = 0 
      AND (name, email) IN (
        SELECT name, email 
        FROM contacts 
        WHERE deleted = 0 
        GROUP BY name, email 
        HAVING COUNT(*) > 1
      )
    ''');
    
    final opportunityDuplicates = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM opportunities 
      WHERE deleted = 0 
      AND (title, contactId) IN (
        SELECT title, contactId 
        FROM opportunities 
        WHERE deleted = 0 
        GROUP BY title, contactId 
        HAVING COUNT(*) > 1
      )
    ''');
    
    return {
      'contactDuplicates': contactDuplicates.first['count'] as int,
      'opportunityDuplicates': opportunityDuplicates.first['count'] as int,
    };
  }


  Future<void> addSampleData() async {
    try {
      final demoUser = await getUserByEmail("admin@crm.com");
      
      if (demoUser == null) {
        await insertUser(User(
          name: "Administrador CRM",
          email: "admin@crm.com",
          password: "123456",
          phone: "+1 (555) 123-4567",
        ));
      }

      final contacts = await getContacts();
      
      if (contacts.isEmpty) {
        await insertContact(Contact(
          name: "Maria Gonzalez",
          company: "Tech Solutions SA",
          email: "maria@techsolutions.com",
          phone: "555-1234",
        ));

        await insertContact(Contact(
          name: "Carlos Lopez",
          company: "Empresa ABC",
          email: "carlos@abc.com",
          phone: "555-5678",
        ));

        await insertContact(Contact(
          name: "Ana Martinez",
          company: "Innovation Corp",
          email: "ana@innovation.com",
        ));
      }
    } catch (e) {
      print('⚠️ Error agregando datos de ejemplo: $e');
    }
  }
}