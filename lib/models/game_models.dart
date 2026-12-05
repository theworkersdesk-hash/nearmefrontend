import 'package:flutter/foundation.dart';

@immutable
class GameRoom {
  const GameRoom({
    required this.id,
    required this.roomCode,
    required this.hostId,
    required this.status,
    required this.currentRound,
    required this.totalRounds,
    this.wordCategory,
    required this.players,
    required this.createdAt,
  });

  final String id;
  final String roomCode;
  final String hostId;
  final String status;
  final int currentRound;
  final int totalRounds;
  final String? wordCategory;
  final List<GamePlayer> players;
  final DateTime createdAt;

  bool get isLobby => status == 'lobby';
  bool get canStart => players.length >= 4;
  bool isHost(String userId) => hostId == userId;

  factory GameRoom.fromJson(Map<String, dynamic> j) => GameRoom(
        id: j['id'] as String,
        roomCode: j['roomCode'] as String,
        hostId: j['hostId'] as String,
        status: j['status'] as String,
        currentRound: j['currentRound'] as int? ?? 0,
        totalRounds: j['totalRounds'] as int? ?? 2,
        wordCategory: j['wordCategory'] as String?,
        players: (j['players'] as List<dynamic>?)
                ?.map((e) => GamePlayer.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        createdAt: DateTime.parse(j['createdAt'] as String),
      );

  GameRoom copyWith({
    String? id,
    String? roomCode,
    String? hostId,
    String? status,
    int? currentRound,
    int? totalRounds,
    String? wordCategory,
    List<GamePlayer>? players,
    DateTime? createdAt,
  }) =>
      GameRoom(
        id: id ?? this.id,
        roomCode: roomCode ?? this.roomCode,
        hostId: hostId ?? this.hostId,
        status: status ?? this.status,
        currentRound: currentRound ?? this.currentRound,
        totalRounds: totalRounds ?? this.totalRounds,
        wordCategory: wordCategory ?? this.wordCategory,
        players: players ?? this.players,
        createdAt: createdAt ?? this.createdAt,
      );
}

@immutable
class GamePlayer {
  const GamePlayer({
    required this.id,
    required this.userId,
    required this.name,
    this.photoUrl,
    this.role,
    this.isAlive = true,
    this.turnOrder,
  });

  final String id;
  final String userId;
  final String name;
  final String? photoUrl;
  final String? role;
  final bool isAlive;
  final int? turnOrder;

  factory GamePlayer.fromJson(Map<String, dynamic> j) => GamePlayer(
        id: j['id'] as String,
        userId: j['userId'] as String,
        name: j['name'] as String? ?? 'Player',
        photoUrl: j['photoUrl'] as String?,
        role: j['role'] as String?,
        isAlive: j['isAlive'] as bool? ?? true,
        turnOrder: j['turnOrder'] as int?,
      );

  GamePlayer copyWith({String? role, bool? isAlive, int? turnOrder}) =>
      GamePlayer(
        id: id,
        userId: userId,
        name: name,
        photoUrl: photoUrl,
        role: role ?? this.role,
        isAlive: isAlive ?? this.isAlive,
        turnOrder: turnOrder ?? this.turnOrder,
      );
}

@immutable
class GameClue {
  const GameClue({
    required this.playerId,
    required this.clue,
    required this.round,
  });

  final String playerId;
  final String clue;
  final int round;

  factory GameClue.fromJson(Map<String, dynamic> j) => GameClue(
        playerId: j['playerId'] as String,
        clue: j['clue'] as String,
        round: j['round'] as int,
      );
}

@immutable
class VoteResult {
  const VoteResult({required this.voterId, required this.votedForId});

  final String voterId;
  final String votedForId;

  factory VoteResult.fromJson(Map<String, dynamic> j) => VoteResult(
        voterId: j['voterId'] as String,
        votedForId: j['votedForId'] as String,
      );
}

@immutable
class GameOverData {
  const GameOverData({
    required this.winner,
    required this.reason,
    required this.word,
    required this.roles,
  });

  final String winner;
  final String reason;
  final String word;
  final List<GamePlayer> roles;

  factory GameOverData.fromJson(Map<String, dynamic> j) => GameOverData(
        winner: j['winner'] as String,
        reason: j['reason'] as String,
        word: j['word'] as String,
        roles: (j['roles'] as List<dynamic>)
            .map((e) => GamePlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

@immutable
class DiscussionMessage {
  const DiscussionMessage({
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.sentAt,
  });

  final String senderId;
  final String senderName;
  final String content;
  final DateTime sentAt;

  factory DiscussionMessage.fromJson(Map<String, dynamic> j) =>
      DiscussionMessage(
        senderId: j['senderId'] as String,
        senderName: j['senderName'] as String? ?? 'Player',
        content: j['content'] as String,
        sentAt: DateTime.parse(j['sentAt'] as String),
      );
}
