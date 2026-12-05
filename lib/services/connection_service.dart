import '../models/conversation_model.dart';
import 'api_service.dart';

/// A user the signed-in user has blocked (`GET /users/me/blocked`).
class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.fullName,
    this.profilePhotoUrl,
    this.blockedAt,
  });

  final String id;
  final String fullName;
  final String? profilePhotoUrl;
  final DateTime? blockedAt;

  factory BlockedUser.fromJson(Map<String, dynamic> j) => BlockedUser(
        id: j['id'] as String,
        fullName: j['fullName'] as String? ?? 'User',
        profilePhotoUrl: j['profilePhotoUrl'] as String?,
        blockedAt: j['blockedAt'] != null
            ? DateTime.tryParse(j['blockedAt'] as String)
            : (j['createdAt'] != null
                ? DateTime.tryParse(j['createdAt'] as String)
                : null),
      );
}

class ConnectionService {
  ConnectionService(this._api);
  final ApiService _api;

  Future<String> request(String userId) async {
    final data =
        await _api.post<Map<String, dynamic>>('/connections/$userId/request');
    return data['id'] as String;
  }

  Future<void> accept(String connId) => _api.put('/connections/$connId/accept');
  Future<void> reject(String connId) => _api.put('/connections/$connId/reject');
  Future<void> remove(String connId) => _api.delete('/connections/$connId');

  Future<void> block(String userId) => _api.post('/users/$userId/block');

  /// Undo a block. Without this the app could block someone permanently —
  /// the endpoint existed server-side but was never wired up.
  Future<void> unblock(String userId) => _api.delete('/users/$userId/block');

  /// Everyone the signed-in user has blocked.
  Future<List<BlockedUser>> blocked() async {
    final data = await _api.get<List<dynamic>>('/users/me/blocked');
    return data
        .map((e) => BlockedUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ConversationModel>> accepted() async {
    final data = await _api.get<List<dynamic>>('/connections');
    return data
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ConversationModel>> pending() async {
    final data = await _api.get<List<dynamic>>('/connections/pending');
    return data
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
