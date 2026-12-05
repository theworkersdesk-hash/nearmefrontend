import 'package:flutter_test/flutter_test.dart';
import 'package:vibe/models/game_models.dart';
import 'package:vibe/providers/game_provider.dart';

GameRoom room({String status = 'lobby', int currentRound = 0}) => GameRoom.fromJson({
      'id': 'r1',
      'roomCode': 'ABC234',
      'hostId': 'u1',
      'status': status,
      'currentRound': currentRound,
      'totalRounds': 2,
      'players': const [],
      'createdAt': '2026-01-01T00:00:00.000Z',
    });

GameClue clue(String playerId, String text, int round) =>
    GameClue.fromJson({'playerId': playerId, 'clue': text, 'round': round});

void main() {
  group('GameState.phase', () {
    test('reports lobby before any room has loaded', () {
      expect(const GameState().phase, 'lobby');
    });

    test('mirrors the room status', () {
      for (final s in ['lobby', 'role_reveal', 'clue_round', 'discussion', 'voting', 'imposter_guess', 'results', 'ended']) {
        expect(GameState(room: room(status: s)).phase, s);
      }
    });
  });

  group('GameState defaults', () {
    test('starts empty with no role, word, timer or error', () {
      const s = GameState();
      expect(s.room, isNull);
      expect(s.myRole, isNull);
      expect(s.secretWord, isNull);
      expect(s.currentTurnPlayerId, isNull);
      expect(s.clues, isEmpty);
      expect(s.votes, isEmpty);
      expect(s.discussionMessages, isEmpty);
      expect(s.timerSeconds, 0);
      expect(s.gameOver, isNull);
      expect(s.isLoading, false);
      expect(s.error, isNull);
      expect(s.votedForId, isNull);
      expect(s.myClueSubmitted, false);
    });
  });

  group('GameState.copyWith', () {
    test('replaces only the named fields', () {
      final s = GameState(room: room(), timerSeconds: 20, myRole: 'citizen');
      final next = s.copyWith(timerSeconds: 10);
      expect(next.timerSeconds, 10);
      expect(next.myRole, 'citizen');
      expect(next.room, s.room);
    });

    test('carries the secret word forward across a phase change', () {
      // The word is delivered once at role reveal; it must survive later
      // updates or citizens lose their reference mid-game.
      final s = const GameState().copyWith(secretWord: 'mango', myRole: 'citizen');
      final next = s.copyWith(room: room(status: 'clue_round'), timerSeconds: 20);
      expect(next.secretWord, 'mango');
      expect(next.myRole, 'citizen');
    });

    test('appends clues without losing earlier ones', () {
      var s = const GameState();
      s = s.copyWith(clues: [...s.clues, clue('p1', 'ocean', 1)]);
      s = s.copyWith(clues: [...s.clues, clue('p2', 'wave', 1)]);
      expect(s.clues.length, 2);
      expect(s.clues.map((c) => c.clue), ['ocean', 'wave']);
    });

    test('clearCurrentTurn drops the turn pointer that a plain copy would keep', () {
      final s = const GameState().copyWith(currentTurnPlayerId: 'p1');
      expect(s.copyWith(timerSeconds: 5).currentTurnPlayerId, 'p1');
      expect(s.copyWith(clearCurrentTurn: true).currentTurnPlayerId, isNull);
    });

    test('clearVotedFor resets the vote so a rematch can vote again', () {
      final s = const GameState().copyWith(votedForId: 'p2');
      expect(s.copyWith(clearVotedFor: true).votedForId, isNull);
    });

    test('clearGameOver resets the results banner', () {
      final over = GameOverData.fromJson(const {
        'winner': 'citizens',
        'reason': 'caught',
        'word': 'mango',
        'roles': [],
      });
      final s = const GameState().copyWith(gameOver: over);
      expect(s.gameOver, isNotNull);
      expect(s.copyWith(clearGameOver: true).gameOver, isNull);
    });

    test('clearError dismisses a stale error', () {
      final s = const GameState().copyWith(error: 'Room is full');
      expect(s.copyWith(clearError: true).error, isNull);
    });

    test('a clear flag wins over a value passed in the same call', () {
      final s = const GameState().copyWith(currentTurnPlayerId: 'p1');
      final next = s.copyWith(currentTurnPlayerId: 'p2', clearCurrentTurn: true);
      expect(next.currentTurnPlayerId, isNull);
    });
  });

  group('clue filtering per round — what the play screen renders', () {
    test('selects only the active round for a given player', () {
      final s = const GameState().copyWith(clues: [
        clue('p1', 'ocean', 1),
        clue('p2', 'wave', 1),
        clue('p1', 'salt', 2),
      ]);

      final p1Round1 = s.clues.where((c) => c.playerId == 'p1' && c.round == 1).toList();
      expect(p1Round1.length, 1);
      expect(p1Round1.single.clue, 'ocean');

      final p1Round2 = s.clues.where((c) => c.playerId == 'p1' && c.round == 2).toList();
      expect(p1Round2.single.clue, 'salt');

      // A player who has not spoken this round has no chip yet.
      expect(s.clues.where((c) => c.playerId == 'p2' && c.round == 2), isEmpty);
    });

    test('collects every clue a player gave for the voting grid', () {
      final s = const GameState().copyWith(clues: [
        clue('p1', 'ocean', 1),
        clue('p1', 'salt', 2),
        clue('p2', 'wave', 1),
      ]);
      final p1All = s.clues.where((c) => c.playerId == 'p1').map((c) => c.clue).toList();
      expect(p1All, ['ocean', 'salt']);
    });
  });

  group('phase transition shape', () {
    test('entering voting clears the previous vote but keeps the clue history', () {
      // Mirrors the provider's handling of game:phase_change for 'voting'.
      final s = const GameState()
          .copyWith(clues: [clue('p1', 'ocean', 1)], votedForId: 'pX', myClueSubmitted: true);
      final next = s.copyWith(
        room: room(status: 'voting'),
        timerSeconds: 20,
        clearCurrentTurn: true,
        clearVotedFor: true,
      );
      expect(next.phase, 'voting');
      expect(next.votedForId, isNull);
      expect(next.currentTurnPlayerId, isNull);
      expect(next.clues.length, 1, reason: 'clues are the evidence voters need');
    });

    test('a new clue round resets the submitted flag', () {
      final s = const GameState().copyWith(myClueSubmitted: true);
      final next = s.copyWith(room: room(status: 'clue_round', currentRound: 2), myClueSubmitted: false);
      expect(next.myClueSubmitted, false);
      expect(next.room!.currentRound, 2);
    });

    test('returning to the lobby wipes round state for a rematch', () {
      var s = const GameState().copyWith(
        clues: [clue('p1', 'ocean', 1)],
        votes: [VoteResult.fromJson(const {'voterId': 'p1', 'votedForId': 'p2'})],
        discussionMessages: [
          DiscussionMessage.fromJson(const {
            'senderId': 'p1',
            'senderName': 'Asha',
            'content': 'hmm',
            'sentAt': '2026-01-01T12:00:00.000Z',
          })
        ],
        gameOver: GameOverData.fromJson(const {
          'winner': 'citizens',
          'reason': 'caught',
          'word': 'mango',
          'roles': [],
        }),
      );

      s = s.copyWith(
        room: room(status: 'lobby'),
        clues: const [],
        votes: const [],
        discussionMessages: const [],
        clearGameOver: true,
      );

      expect(s.phase, 'lobby');
      expect(s.clues, isEmpty);
      expect(s.votes, isEmpty);
      expect(s.discussionMessages, isEmpty);
      expect(s.gameOver, isNull);
    });
  });
}
