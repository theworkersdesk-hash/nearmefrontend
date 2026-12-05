import 'package:flutter_test/flutter_test.dart';
import 'package:vibe/models/game_models.dart';

Map<String, dynamic> roomJson({
  String status = 'lobby',
  int currentRound = 0,
  int totalRounds = 2,
  List<Map<String, dynamic>>? players,
}) =>
    {
      'id': 'r1',
      'roomCode': 'ABC234',
      'hostId': 'u1',
      'status': status,
      'currentRound': currentRound,
      'totalRounds': totalRounds,
      'wordCategory': 'Food',
      'players': players ?? const [],
      'createdAt': '2026-01-01T00:00:00.000Z',
    };

Map<String, dynamic> playerJson({
  String id = 'p1',
  String userId = 'u1',
  String name = 'Asha',
  String? role,
  bool isAlive = true,
  int? turnOrder,
}) =>
    {
      'id': id,
      'userId': userId,
      'name': name,
      'role': role,
      'isAlive': isAlive,
      'turnOrder': turnOrder,
    };

void main() {
  group('GameRoom.fromJson', () {
    test('parses all fields', () {
      final r = GameRoom.fromJson(roomJson(status: 'voting', currentRound: 2, totalRounds: 3));
      expect(r.id, 'r1');
      expect(r.roomCode, 'ABC234');
      expect(r.hostId, 'u1');
      expect(r.status, 'voting');
      expect(r.currentRound, 2);
      expect(r.totalRounds, 3);
      expect(r.wordCategory, 'Food');
      expect(r.createdAt, DateTime.parse('2026-01-01T00:00:00.000Z'));
    });

    test('defaults round counters when the server omits them', () {
      final j = roomJson()
        ..remove('currentRound')
        ..remove('totalRounds');
      final r = GameRoom.fromJson(j);
      expect(r.currentRound, 0);
      expect(r.totalRounds, 2);
    });

    test('defaults to an empty player list when players is absent or null', () {
      final j = roomJson()..remove('players');
      expect(GameRoom.fromJson(j).players, isEmpty);
      expect(GameRoom.fromJson(roomJson()..['players'] = null).players, isEmpty);
    });

    test('parses nested players', () {
      final r = GameRoom.fromJson(roomJson(players: [
        playerJson(id: 'p1', userId: 'u1', name: 'Asha'),
        playerJson(id: 'p2', userId: 'u2', name: 'Ravi'),
      ]));
      expect(r.players.length, 2);
      expect(r.players[1].name, 'Ravi');
    });

    test('tolerates a null wordCategory', () {
      final r = GameRoom.fromJson(roomJson()..['wordCategory'] = null);
      expect(r.wordCategory, isNull);
    });
  });

  group('GameRoom.isHost', () {
    test('identifies the host and rejects everyone else', () {
      final r = GameRoom.fromJson(roomJson());
      expect(r.isHost('u1'), true);
      expect(r.isHost('u2'), false);
      expect(r.isHost(''), false);
    });
  });

  group('GameRoom.canStart — the 4-player floor', () {
    List<Map<String, dynamic>> roster(int n) =>
        List.generate(n, (i) => playerJson(id: 'p$i', userId: 'u$i', name: 'P$i'));

    test('blocks a start below 4 players', () {
      for (var n = 0; n < 4; n++) {
        expect(GameRoom.fromJson(roomJson(players: roster(n))).canStart, false,
            reason: '$n players should not be able to start');
      }
    });

    test('allows a start at 4 through 8 players', () {
      for (var n = 4; n <= 8; n++) {
        expect(GameRoom.fromJson(roomJson(players: roster(n))).canStart, true,
            reason: '$n players should be able to start');
      }
    });
  });

  group('GameRoom.isLobby', () {
    test('is true only in the lobby phase', () {
      expect(GameRoom.fromJson(roomJson(status: 'lobby')).isLobby, true);
      for (final s in ['role_reveal', 'clue_round', 'discussion', 'voting', 'imposter_guess', 'results', 'ended']) {
        expect(GameRoom.fromJson(roomJson(status: s)).isLobby, false, reason: '$s is not the lobby');
      }
    });
  });

  group('GameRoom.copyWith', () {
    test('replaces only the named fields', () {
      final r = GameRoom.fromJson(roomJson());
      final next = r.copyWith(status: 'voting', currentRound: 2);
      expect(next.status, 'voting');
      expect(next.currentRound, 2);
      expect(next.id, r.id);
      expect(next.roomCode, r.roomCode);
      expect(next.hostId, r.hostId);
      expect(next.totalRounds, r.totalRounds);
    });

    test('leaves the original untouched', () {
      final r = GameRoom.fromJson(roomJson());
      r.copyWith(status: 'ended');
      expect(r.status, 'lobby');
    });

    test('supports a host handover', () {
      final r = GameRoom.fromJson(roomJson());
      final next = r.copyWith(hostId: 'u2');
      expect(next.isHost('u2'), true);
      expect(next.isHost('u1'), false);
    });
  });

  group('GamePlayer.fromJson', () {
    test('parses a full payload', () {
      final p = GamePlayer.fromJson(playerJson(role: 'imposter', isAlive: false, turnOrder: 3));
      expect(p.id, 'p1');
      expect(p.userId, 'u1');
      expect(p.name, 'Asha');
      expect(p.role, 'imposter');
      expect(p.isAlive, false);
      expect(p.turnOrder, 3);
    });

    test('keeps a hidden role null — the server nulls other players roles', () {
      final p = GamePlayer.fromJson(playerJson());
      expect(p.role, isNull);
    });

    test('falls back to "Player" when the name is missing or null', () {
      final j = playerJson()..remove('name');
      expect(GamePlayer.fromJson(j).name, 'Player');
      expect(GamePlayer.fromJson(playerJson()..['name'] = null).name, 'Player');
    });

    test('defaults isAlive to true when absent', () {
      final j = playerJson()..remove('isAlive');
      expect(GamePlayer.fromJson(j).isAlive, true);
    });

    test('tolerates a null photoUrl and turnOrder', () {
      final p = GamePlayer.fromJson(playerJson());
      expect(p.photoUrl, isNull);
      expect(p.turnOrder, isNull);
    });
  });

  group('GamePlayer.copyWith', () {
    test('updates role, isAlive and turnOrder while preserving identity', () {
      final p = GamePlayer.fromJson(playerJson());
      final next = p.copyWith(role: 'citizen', isAlive: false, turnOrder: 1);
      expect(next.role, 'citizen');
      expect(next.isAlive, false);
      expect(next.turnOrder, 1);
      expect(next.id, p.id);
      expect(next.userId, p.userId);
      expect(next.name, p.name);
    });
  });

  group('GameClue.fromJson', () {
    test('parses a clue with its round', () {
      final c = GameClue.fromJson(const {'playerId': 'p1', 'clue': 'ocean', 'round': 2});
      expect(c.playerId, 'p1');
      expect(c.clue, 'ocean');
      expect(c.round, 2);
    });
  });

  group('VoteResult.fromJson', () {
    test('parses voter and target', () {
      final v = VoteResult.fromJson(const {'voterId': 'p1', 'votedForId': 'p2'});
      expect(v.voterId, 'p1');
      expect(v.votedForId, 'p2');
    });
  });

  group('GameOverData.fromJson', () {
    test('parses a citizens win with every role revealed', () {
      final g = GameOverData.fromJson({
        'winner': 'citizens',
        'reason': 'Imposter failed to guess the word',
        'word': 'mango',
        'roles': [
          playerJson(id: 'p1', userId: 'u1', name: 'Asha', role: 'citizen'),
          playerJson(id: 'p2', userId: 'u2', name: 'Ravi', role: 'imposter'),
        ],
      });
      expect(g.winner, 'citizens');
      expect(g.reason, 'Imposter failed to guess the word');
      expect(g.word, 'mango');
      expect(g.roles.length, 2);
      // At game over every role is public — that is the point of the screen.
      expect(g.roles.map((p) => p.role), containsAll(['citizen', 'imposter']));
      expect(g.roles.where((p) => p.role == 'imposter').length, 1);
    });

    test('parses an imposter win', () {
      final g = GameOverData.fromJson({
        'winner': 'imposter',
        'reason': 'Vote was tied — imposter survived',
        'word': 'tiger',
        'roles': [playerJson(role: 'imposter')],
      });
      expect(g.winner, 'imposter');
      expect(g.word, 'tiger');
    });
  });

  group('DiscussionMessage.fromJson', () {
    test('parses a message', () {
      final m = DiscussionMessage.fromJson(const {
        'senderId': 'p1',
        'senderName': 'Asha',
        'content': 'Ravi sounded vague',
        'sentAt': '2026-01-01T12:00:00.000Z',
      });
      expect(m.senderId, 'p1');
      expect(m.senderName, 'Asha');
      expect(m.content, 'Ravi sounded vague');
      expect(m.sentAt, DateTime.parse('2026-01-01T12:00:00.000Z'));
    });

    test('falls back to "Player" for a missing sender name', () {
      final m = DiscussionMessage.fromJson(const {
        'senderId': 'p1',
        'content': 'hmm',
        'sentAt': '2026-01-01T12:00:00.000Z',
      });
      expect(m.senderName, 'Player');
    });
  });
}
