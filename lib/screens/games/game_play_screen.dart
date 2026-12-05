import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/common/avatar.dart';

class GamePlayScreen extends ConsumerStatefulWidget {
  const GamePlayScreen({super.key, required this.roomId});
  final String roomId;

  @override
  ConsumerState<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends ConsumerState<GamePlayScreen> {
  final _clueController = TextEditingController();
  final _guessController = TextEditingController();
  final _chatController = TextEditingController();
  final _chatScroll = ScrollController();

  @override
  void dispose() {
    _clueController.dispose();
    _guessController.dispose();
    _chatController.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameProvider(widget.roomId));
    final userId = ref.watch(authProvider.select((s) => s.user?.id));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Text(
              _phaseTitle(gs.phase),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.onSurface),
            ),
            const Spacer(),
            if (gs.timerSeconds > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: gs.timerSeconds <= 5 ? const Color(0xFFFEE2E2) : AppColors.tertiary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer, size: 14, color: gs.timerSeconds <= 5 ? const Color(0xFFEF4444) : AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${gs.timerSeconds}s',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: gs.timerSeconds <= 5 ? const Color(0xFFEF4444) : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      body: gs.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildPhaseBody(gs, userId ?? ''),
    );
  }

  String _phaseTitle(String phase) => switch (phase) {
        'role_reveal' => 'Your Role',
        'clue_round' => 'Give Clues',
        'discussion' => 'Discussion',
        'voting' => 'Vote!',
        'imposter_guess' => 'Last Chance',
        'results' => 'Results',
        _ => 'Word Traitor',
      };

  Widget _buildPhaseBody(GameState gs, String userId) => switch (gs.phase) {
        'role_reveal' => _buildRoleReveal(gs),
        'clue_round' => _buildClueRound(gs, userId),
        'discussion' => _buildDiscussion(gs, userId),
        'voting' => _buildVoting(gs, userId),
        'imposter_guess' => _buildImposterGuess(gs),
        'results' => _buildResults(gs, userId),
        _ => const Center(child: Text('Loading...')),
      };

  // ---- Role Reveal ----
  Widget _buildRoleReveal(GameState gs) {
    final isImposter = gs.myRole == 'imposter';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: isImposter ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isImposter ? Icons.visibility_off : Icons.visibility,
                size: 48,
                color: isImposter ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isImposter ? 'You are the Imposter' : 'You are a Citizen',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: isImposter ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
              ),
            ),
            const SizedBox(height: 16),
            if (!isImposter && gs.secretWord != null) ...[
              const Text('The secret word is:', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.subtleText)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF22C55E), width: 2),
                ),
                child: Text(
                  gs.secretWord!,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                ),
              ),
            ] else
              const Text(
                'Listen to others\' clues and blend in!',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Inter', fontSize: 15, color: AppColors.subtleText, height: 1.5),
              ),
            const SizedBox(height: 24),
            LinearProgressIndicator(
              value: gs.timerSeconds / 5,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(isImposter ? const Color(0xFFEF4444) : const Color(0xFF22C55E)),
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Clue Round ----
  Widget _buildClueRound(GameState gs, String userId) {
    final room = gs.room;
    if (room == null) return const SizedBox();
    final players = room.players;
    final currentTurnId = gs.currentTurnPlayerId;
    final myPlayer = players.where((p) => p.userId == userId).firstOrNull;
    final isMyTurn = myPlayer != null && myPlayer.id == currentTurnId;

    return Column(
      children: [
        // Round indicator
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Round ${room.currentRound} of ${room.totalRounds}', style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
              if (gs.secretWord != null) ...[
                const SizedBox(width: 12),
                Container(width: 1, height: 16, color: AppColors.border),
                const SizedBox(width: 12),
                Text('Word: ${gs.secretWord}', style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Player list with clues
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: players.length,
            itemBuilder: (_, i) {
              final p = players[i];
              final isCurrentTurn = p.id == currentTurnId;
              final playerClues = gs.clues.where((c) => c.playerId == p.id && c.round == room.currentRound).toList();
              final hasClue = playerClues.isNotEmpty;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isCurrentTurn ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isCurrentTurn ? AppColors.primary : AppColors.border, width: isCurrentTurn ? 1.5 : 1),
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Avatar(url: p.photoUrl, name: p.name, radius: 18),
                        if (isCurrentTurn)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                          if (isCurrentTurn && !hasClue)
                            const Text('Thinking...', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.primary)),
                        ],
                      ),
                    ),
                    if (hasClue)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(20)),
                        child: Text(playerClues.first.clue, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                      )
                    else if (!isCurrentTurn)
                      const Icon(Icons.hourglass_empty, size: 16, color: AppColors.mutedText),
                  ],
                ),
              );
            },
          ),
        ),

        // Input area
        if (isMyTurn && !gs.myClueSubmitted)
          Container(
            padding: EdgeInsets.only(left: 24, right: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 16, top: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _clueController,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(hintText: 'Your one-word clue...', hintStyle: TextStyle(fontFamily: 'Inter', color: AppColors.mutedText)),
                    onSubmitted: (_) => _submitClue(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _submitClue,
                    child: const Text('Send'),
                  ),
                ),
              ],
            ),
          )
        else if (!isMyTurn && gs.phase == 'clue_round')
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(14)),
            child: const Center(
              child: Text('Wait for your turn...', style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.primary)),
            ),
          ),
      ],
    );
  }

  void _submitClue() {
    final clue = _clueController.text.trim();
    if (clue.isEmpty || clue.contains(' ')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a single word')));
      return;
    }
    ref.read(gameProvider(widget.roomId).notifier).submitClue(clue);
    _clueController.clear();
  }

  // ---- Discussion ----
  Widget _buildDiscussion(GameState gs, String userId) {
    final room = gs.room;
    if (room == null) return const SizedBox();
    final myPlayer = room.players.where((p) => p.userId == userId).firstOrNull;

    return Column(
      children: [
        // All clues reference
        Container(
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: room.players.map((p) {
              final clues = gs.clues.where((c) => c.playerId == p.id).toList();
              return Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(p.name, style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.subtleText)),
                    Text(
                      clues.map((c) => c.clue).join(', '),
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),

        // Chat messages
        Expanded(
          child: ListView.builder(
            controller: _chatScroll,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: gs.discussionMessages.length,
            itemBuilder: (_, i) {
              final msg = gs.discussionMessages[i];
              final isMe = myPlayer != null && msg.senderId == myPlayer.id;
              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                  decoration: BoxDecoration(
                    color: isMe ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isMe ? null : Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe)
                        Text(msg.senderName, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.subtleText)),
                      Text(msg.content, style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: isMe ? Colors.white : AppColors.onSurface)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Chat input
        Container(
          padding: EdgeInsets.only(left: 24, right: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 16, top: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2))],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatController,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                  decoration: const InputDecoration(hintText: 'Who do you think it is?', hintStyle: TextStyle(fontFamily: 'Inter', color: AppColors.mutedText)),
                  onSubmitted: (_) => _sendChat(),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _sendChat,
                icon: const Icon(Icons.send, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _sendChat() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    ref.read(gameProvider(widget.roomId).notifier).sendDiscussionMessage(text);
    _chatController.clear();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(_chatScroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  // ---- Voting ----
  Widget _buildVoting(GameState gs, String userId) {
    final room = gs.room;
    if (room == null) return const SizedBox();
    final myPlayer = room.players.where((p) => p.userId == userId).firstOrNull;
    final hasVoted = gs.votedForId != null;

    return Column(
      children: [
        // Clue reference
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(14)),
          child: const Row(
            children: [
              Icon(Icons.how_to_vote, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Tap a player to vote. Who is the imposter?', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primary))),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.85,
            children: room.players.where((p) => p.isAlive).map((p) {
              final isMe = myPlayer != null && p.id == myPlayer.id;
              final isSelected = gs.votedForId == p.id;
              final clues = gs.clues.where((c) => c.playerId == p.id).toList();

              return GestureDetector(
                onTap: isMe || hasVoted
                    ? null
                    : () => ref.read(gameProvider(widget.roomId).notifier).submitVote(p.id),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : isMe
                            ? AppColors.surface
                            : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Avatar(url: p.photoUrl, name: p.name, radius: 24),
                      const SizedBox(height: 8),
                      Text(
                        isMe ? '${p.name} (You)' : p.name,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isMe ? AppColors.mutedText : AppColors.onSurface,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: clues.map((c) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(10)),
                              child: Text(c.clue, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary)),
                            )).toList(),
                      ),
                      if (isSelected) ...[
                        const SizedBox(height: 6),
                        const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        if (hasVoted)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(14)),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                  SizedBox(width: 10),
                  Text('Vote submitted. Waiting for others...', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primary)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---- Imposter Guess ----
  Widget _buildImposterGuess(GameState gs) {
    final isImposter = gs.myRole == 'imposter';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isImposter ? Icons.lightbulb : Icons.hourglass_bottom,
              size: 56,
              color: isImposter ? const Color(0xFFF59E0B) : AppColors.primary,
            ),
            const SizedBox(height: 20),
            Text(
              isImposter ? 'You were caught!' : 'Imposter is guessing...',
              style: const TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              isImposter ? 'Guess the secret word to steal the win!' : 'The imposter has one chance to guess the word.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.subtleText),
            ),
            const SizedBox(height: 24),
            if (isImposter) ...[
              TextField(
                controller: _guessController,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(hintText: 'Type your guess...', hintStyle: TextStyle(fontFamily: 'Inter', color: AppColors.mutedText)),
                onSubmitted: (_) => _submitGuess(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _submitGuess,
                  child: const Text('Submit Guess'),
                ),
              ),
            ] else
              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
          ],
        ),
      ),
    );
  }

  void _submitGuess() {
    final guess = _guessController.text.trim();
    if (guess.isEmpty) return;
    ref.read(gameProvider(widget.roomId).notifier).submitImposterGuess(guess);
    _guessController.clear();
  }

  // ---- Results ----
  Widget _buildResults(GameState gs, String userId) {
    final gameOver = gs.gameOver;
    final room = gs.room;
    if (gameOver == null || room == null) return const Center(child: CircularProgressIndicator());

    final isHost = room.isHost(userId);
    final citizensWon = gameOver.winner == 'citizens';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          // Winner banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: citizensWon ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: citizensWon ? const Color(0xFF22C55E) : const Color(0xFFEF4444), width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  citizensWon ? Icons.emoji_events : Icons.psychology_alt,
                  size: 48,
                  color: citizensWon ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                ),
                const SizedBox(height: 12),
                Text(
                  citizensWon ? 'Citizens Win!' : 'Imposter Wins!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: citizensWon ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(height: 6),
                Text(gameOver.reason, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.subtleText)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Secret word
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Column(
              children: [
                const Text('The secret word was', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText)),
                const SizedBox(height: 4),
                Text(gameOver.word, style: const TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.onSurface)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // All roles revealed
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Players', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
          ),
          const SizedBox(height: 8),
          ...gameOver.roles.map((p) {
            final isImposter = p.role == 'imposter';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isImposter ? const Color(0xFFFEE2E2) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isImposter ? const Color(0xFFEF4444) : AppColors.border),
              ),
              child: Row(
                children: [
                  Avatar(url: p.photoUrl, name: p.name, radius: 18),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p.name, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isImposter ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isImposter ? 'Imposter' : 'Citizen',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Vote breakdown
          if (gs.votes.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Vote Breakdown', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
            ),
            const SizedBox(height: 8),
            ...gs.votes.map((v) {
              final voter = gameOver.roles.where((p) => p.id == v.voterId).firstOrNull;
              final target = gameOver.roles.where((p) => p.id == v.votedForId).firstOrNull;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${voter?.name ?? '?'} voted for ${target?.name ?? '?'}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText),
                ),
              );
            }),
          ],

          const SizedBox(height: 24),

          // Actions
          if (isHost)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  try {
                    await ref.read(gameServiceProvider).startGame(widget.roomId);
                  } catch (_) {}
                },
                child: const Text('Play Again'),
              ),
            )
          else
            const SizedBox(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () {
                ref.read(gameServiceProvider).leaveRoom(widget.roomId).catchError((_) {});
                Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/home');
              },
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Leave', style: TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ),
          ),
        ],
      ),
    );
  }
}
