import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/game_models.dart';
import 'providers.dart';

@immutable
class GameState {
  const GameState({
    this.room,
    this.myRole,
    this.secretWord,
    this.currentTurnPlayerId,
    this.clues = const [],
    this.votes = const [],
    this.discussionMessages = const [],
    this.timerSeconds = 0,
    this.gameOver,
    this.isLoading = false,
    this.error,
    this.votedForId,
    this.myClueSubmitted = false,
  });

  final GameRoom? room;
  final String? myRole;
  final String? secretWord;
  final String? currentTurnPlayerId;
  final List<GameClue> clues;
  final List<VoteResult> votes;
  final List<DiscussionMessage> discussionMessages;
  final int timerSeconds;
  final GameOverData? gameOver;
  final bool isLoading;
  final String? error;
  final String? votedForId;
  final bool myClueSubmitted;

  String get phase => room?.status ?? 'lobby';

  GameState copyWith({
    GameRoom? room,
    String? myRole,
    String? secretWord,
    String? currentTurnPlayerId,
    List<GameClue>? clues,
    List<VoteResult>? votes,
    List<DiscussionMessage>? discussionMessages,
    int? timerSeconds,
    GameOverData? gameOver,
    bool? isLoading,
    String? error,
    String? votedForId,
    bool? myClueSubmitted,
    bool clearCurrentTurn = false,
    bool clearGameOver = false,
    bool clearError = false,
    bool clearVotedFor = false,
  }) =>
      GameState(
        room: room ?? this.room,
        myRole: myRole ?? this.myRole,
        secretWord: secretWord ?? this.secretWord,
        currentTurnPlayerId: clearCurrentTurn ? null : (currentTurnPlayerId ?? this.currentTurnPlayerId),
        clues: clues ?? this.clues,
        votes: votes ?? this.votes,
        discussionMessages: discussionMessages ?? this.discussionMessages,
        timerSeconds: timerSeconds ?? this.timerSeconds,
        gameOver: clearGameOver ? null : (gameOver ?? this.gameOver),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        votedForId: clearVotedFor ? null : (votedForId ?? this.votedForId),
        myClueSubmitted: myClueSubmitted ?? this.myClueSubmitted,
      );
}

class GameNotifier extends StateNotifier<GameState> {
  GameNotifier(this._ref, this.roomId) : super(const GameState()) {
    _init();
  }

  final Ref _ref;
  final String roomId;
  Timer? _countdownTimer;

  static const _gameEvents = [
    'game:player_joined',
    'game:player_left',
    'game:phase_change',
    'game:role_assigned',
    'game:turn_change',
    'game:clue_submitted',
    'game:clue_skipped',
    'game:discussion_message',
    'game:vote_cast',
    'game:vote_results',
    'game:imposter_guess_result',
    'game:game_over',
    'game:timer_tick',
    'game:error',
  ];

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await _ref.read(gameServiceProvider).getRoom(roomId);
      final room = GameRoom.fromJson(data);
      final clues = (data['clues'] as List<dynamic>?)
              ?.map((e) => GameClue.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      state = state.copyWith(
        room: room,
        myRole: data['myRole'] as String?,
        secretWord: data['secretWord'] as String?,
        currentTurnPlayerId: data['currentTurnPlayerId'] as String?,
        clues: clues,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '$e');
      return;
    }

    final socket = _ref.read(socketServiceProvider);
    await socket.connect();
    socket.emit('game:join_room', {'roomId': roomId});

    _listenSocket(socket);
  }

  void _listenSocket(dynamic socket) {
    socket.on('game:player_joined', _onPlayerJoined);
    socket.on('game:player_left', _onPlayerLeft);
    socket.on('game:phase_change', _onPhaseChange);
    socket.on('game:role_assigned', _onRoleAssigned);
    socket.on('game:turn_change', _onTurnChange);
    socket.on('game:clue_submitted', _onClueSubmitted);
    socket.on('game:clue_skipped', _onClueSkipped);
    socket.on('game:discussion_message', _onDiscussionMessage);
    socket.on('game:vote_cast', _onVoteCast);
    socket.on('game:vote_results', _onVoteResults);
    socket.on('game:imposter_guess_result', _onImposterGuessResult);
    socket.on('game:game_over', _onGameOver);
    socket.on('game:error', _onError);
  }

  // --- User actions ---

  void submitClue(String clue) {
    _ref.read(socketServiceProvider).emit('game:submit_clue', {'roomId': roomId, 'clue': clue});
  }

  void submitVote(String votedForPlayerId) {
    _ref.read(socketServiceProvider).emit('game:submit_vote', {'roomId': roomId, 'votedForId': votedForPlayerId});
    state = state.copyWith(votedForId: votedForPlayerId);
  }

  void submitImposterGuess(String guess) {
    _ref.read(socketServiceProvider).emit('game:imposter_guess', {'roomId': roomId, 'guess': guess});
  }

  void sendDiscussionMessage(String content) {
    _ref.read(socketServiceProvider).emit('game:discussion_msg', {'roomId': roomId, 'content': content});
  }

  // --- Socket handlers ---

  void _onPlayerJoined(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final player = GamePlayer.fromJson(d['player'] as Map<String, dynamic>);
    final room = state.room;
    if (room == null) return;
    final players = [...room.players, player];
    state = state.copyWith(room: room.copyWith(players: players));
  }

  void _onPlayerLeft(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final userId = d['userId'] as String;
    final newHostId = d['newHostId'] as String?;
    final room = state.room;
    if (room == null) return;
    final players = room.players.where((p) => p.userId != userId).toList();
    state = state.copyWith(
      room: room.copyWith(
        players: players,
        hostId: newHostId ?? room.hostId,
      ),
    );
  }

  void _onPhaseChange(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final phase = d['phase'] as String;
    final timerSeconds = d['timerSeconds'] as int? ?? 0;
    final round = d['round'] as int?;
    final room = state.room;
    if (room == null) return;

    state = state.copyWith(
      room: room.copyWith(
        status: phase,
        currentRound: round ?? room.currentRound,
      ),
      timerSeconds: timerSeconds,
      myClueSubmitted: phase == 'clue_round' ? false : state.myClueSubmitted,
      clearCurrentTurn: phase != 'clue_round',
      clearVotedFor: phase == 'voting',
    );

    if (phase == 'lobby') {
      state = state.copyWith(
        clues: const [],
        votes: const [],
        discussionMessages: const [],
        clearGameOver: true,
      );
    }

    if (timerSeconds > 0) _startCountdown(timerSeconds);
  }

  void _onRoleAssigned(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    state = state.copyWith(
      myRole: d['role'] as String?,
      secretWord: d['word'] as String?,
    );
  }

  void _onTurnChange(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    state = state.copyWith(
      currentTurnPlayerId: d['currentPlayerId'] as String?,
      timerSeconds: d['timerSeconds'] as int? ?? 20,
      myClueSubmitted: false,
    );
    _startCountdown(d['timerSeconds'] as int? ?? 20);
  }

  void _onClueSubmitted(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final clue = GameClue.fromJson(d);
    state = state.copyWith(clues: [...state.clues, clue]);

    if (d['playerId'] == _myPlayerId) {
      state = state.copyWith(myClueSubmitted: true);
    }
  }

  void _onClueSkipped(dynamic data) {
    if (!mounted) return;
  }

  void _onDiscussionMessage(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final msg = DiscussionMessage.fromJson(d);
    state = state.copyWith(
      discussionMessages: [...state.discussionMessages, msg],
    );
  }

  void _onVoteCast(dynamic data) {
    if (!mounted) return;
  }

  void _onVoteResults(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final votes = (d['votes'] as List<dynamic>)
        .map((e) => VoteResult.fromJson(e as Map<String, dynamic>))
        .toList();
    state = state.copyWith(votes: votes);
  }

  void _onImposterGuessResult(dynamic data) {
    if (!mounted) return;
  }

  void _onGameOver(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    final gameOver = GameOverData.fromJson(d);
    state = state.copyWith(gameOver: gameOver);
  }

  void _onError(dynamic data) {
    if (!mounted) return;
    final d = data as Map<String, dynamic>;
    state = state.copyWith(error: d['message'] as String?);
  }

  String? get _myPlayerId {
    final room = state.room;
    if (room == null) return null;
    // We need to find my player by looking through the auth provider
    // but since we don't store userId here, match via role assignment
    return null; // Will be matched in the UI layer
  }

  void _startCountdown(int seconds) {
    _countdownTimer?.cancel();
    state = state.copyWith(timerSeconds: seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _countdownTimer?.cancel();
        return;
      }
      if (state.timerSeconds > 0) {
        state = state.copyWith(timerSeconds: state.timerSeconds - 1);
      } else {
        _countdownTimer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    final socket = _ref.read(socketServiceProvider);
    for (final event in _gameEvents) {
      socket.off(event);
    }
    socket.emit('game:leave_room', {'roomId': roomId});
    super.dispose();
  }
}

final gameProvider =
    StateNotifierProvider.family<GameNotifier, GameState, String>(
  (ref, roomId) => GameNotifier(ref, roomId),
);
