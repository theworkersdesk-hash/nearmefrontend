import '../models/game_models.dart';
import 'api_service.dart';

class GameService {
  GameService(this._api);
  final ApiService _api;

  Future<GameRoom> createRoom({int totalRounds = 2}) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/games/rooms',
      data: {'totalRounds': totalRounds},
    );
    return GameRoom.fromJson(data);
  }

  Future<GameRoom> joinRoom(String roomCode) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/games/rooms/join',
      data: {'roomCode': roomCode.toUpperCase()},
    );
    return GameRoom.fromJson(data);
  }

  Future<Map<String, dynamic>> getRoom(String roomId) async {
    final data = await _api.get<Map<String, dynamic>>('/games/rooms/$roomId');
    return data;
  }

  Future<void> startGame(String roomId, {String? category}) =>
      _api.post('/games/rooms/$roomId/start', data: {
        if (category != null) 'category': category,
      });

  Future<void> leaveRoom(String roomId) =>
      _api.delete('/games/rooms/$roomId/leave');

  Future<List<String>> categories() async {
    final data = await _api.get<Map<String, dynamic>>('/games/categories');
    return List<String>.from(data['categories'] as List);
  }
}
