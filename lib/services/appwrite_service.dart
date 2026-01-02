// lib/services/appwrite_service.dart

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/models/habit_model.dart';
import '/utils/constants.dart';

// Provider Client
final appwriteClientProvider = Provider<Client>((ref) {
  return Client()
    ..setEndpoint(AppwriteConstants.endpoint)
    ..setProject(AppwriteConstants.projectId);
});

// Provider Service
final appwriteServiceProvider = Provider<AppwriteService>((ref) {
  final client = ref.watch(appwriteClientProvider);
  return AppwriteService(client);
});

class AppwriteService {
  final Client _client;
  late final Account _account;
  late final Databases _databases;

  AppwriteService(this._client) {
    _account = Account(_client);
    _databases = Databases(_client);
  }

  // =================================================================
  // AUTHENTICATION
  // =================================================================

  Future<User> register(String email, String password, String name) async {
    try {
      final user = await _account.create(
        userId: ID.unique(),
        email: email,
        password: password,
        name: name,
      );
      await login(email, password);
      return user;
    } on AppwriteException catch (e) {
      throw Exception('Gagal mendaftar: ${e.message}');
    }
  }

  Future<Session> login(String email, String password) async {
    try {
      // PERBAIKAN DI SINI: Menggunakan createEmailPasswordSession
      return await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );
    } on AppwriteException catch (e) {
      throw Exception('Gagal login: ${e.message}');
    }
  }

  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } on AppwriteException catch (e) {
      throw Exception('Gagal logout: ${e.message}');
    }
  }

  Future<User?> getCurrentUser() async {
    try {
      return await _account.get();
    } catch (_) {
      return null;
    }
  }

  // =================================================================
  // USER PREFERENCES
  // =================================================================

  Future<User> updateUserName(String newName) async {
    try {
      return await _account.updateName(name: newName);
    } on AppwriteException catch (e) {
      throw Exception('Gagal update nama: ${e.message}');
    }
  }

  Future<Preferences> getUserPrefs() async {
    try {
      return await _account.getPrefs();
    } on AppwriteException catch (e) {
      throw Exception('Gagal mengambil preferensi: ${e.message}');
    }
  }

  Future<User> updateUserPrefs(Map<String, dynamic> prefs) async {
    try {
      return await _account.updatePrefs(prefs: prefs);
    } on AppwriteException catch (e) {
      throw Exception('Gagal update preferensi: ${e.message}');
    }
  }

  // =================================================================
  // DATABASE HABIT (CRUD)
  // =================================================================

  Future<HabitModel> createHabit(String title, String userId, {int target = 2000}) async {
    try {
      final doc = await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.habitCollectionId,
        documentId: ID.unique(),
        data: {
          'title': title,
          'progress': 0,
          'target': target,
          'userId': userId,
          'created_at': DateTime.now().toIso8601String(),
        },
        permissions: [
          Permission.read(Role.user(userId)),
          Permission.update(Role.user(userId)),
          Permission.delete(Role.user(userId)),
        ],
      );
      return HabitModel.fromJson(doc.data);
    } on AppwriteException catch (e) {
      throw Exception('Gagal membuat habit: ${e.message}');
    }
  }

  Future<List<HabitModel>> getHabits() async {
    try {
      final docs = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.habitCollectionId,
        queries: [
          Query.orderDesc('\$createdAt'),
          Query.limit(100),
        ],
      );
      return docs.documents.map((doc) => HabitModel.fromJson(doc.data)).toList();
    } on AppwriteException catch (e) {
      throw Exception('Gagal mengambil habits: ${e.message}');
    }
  }

  Future<HabitModel> updateHabitProgress(String id, int progress) async {
    try {
      final doc = await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.habitCollectionId,
        documentId: id,
        data: {'progress': progress},
      );
      return HabitModel.fromJson(doc.data);
    } on AppwriteException catch (e) {
      throw Exception('Gagal update habit: ${e.message}');
    }
  }

  Future<void> deleteHabit(String id) async {
    try {
      await _databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.habitCollectionId,
        documentId: id,
      );
    } on AppwriteException catch (e) {
      throw Exception('Gagal menghapus habit: ${e.message}');
    }
  }

  // =================================================================
  // DATABASE DAILY SCORES (Riwayat + Air)
  // =================================================================

  Future<void> recordDailyScore(String userId, int score, int waterMl, String date) async {
    try {
      final existingDocs = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: 'daily_scores',
        queries: [
          Query.equal('userId', userId),
          Query.equal('date', date),
        ],
      );

      if (existingDocs.documents.isNotEmpty) {
        final docId = existingDocs.documents.first.$id;
        await _databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: 'daily_scores',
          documentId: docId,
          data: {
            'score': score,
            'water_ml': waterMl,
          },
        );
      } else {
        await _databases.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: 'daily_scores',
          documentId: ID.unique(),
          data: {
            'userId': userId,
            'score': score,
            'water_ml': waterMl,
            'date': date,
          },
          permissions: [
            Permission.read(Role.user(userId)),
            Permission.update(Role.user(userId)),
            Permission.delete(Role.user(userId)),
          ],
        );
      }
    } catch (e) {
      print("Gagal mencatat skor harian: $e");
    }
  }

  Future<List<Map<String, dynamic>>> getDailyHistory(String userId) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: 'daily_scores',
        queries: [
          Query.equal('userId', userId),
          Query.orderDesc('date'),
          Query.limit(100),
        ],
      );
      return result.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print("Gagal ambil history: $e");
      return [];
    }
  }
}