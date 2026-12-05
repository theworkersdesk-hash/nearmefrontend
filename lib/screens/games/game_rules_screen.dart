import 'package:flutter/material.dart';

import '../../config/theme.dart';

class GameRulesScreen extends StatelessWidget {
  const GameRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('How to Play', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: const [
          _RuleStep(
            number: '1',
            title: 'Join a Room',
            description: 'Create a game or join with a 6-character room code. You need 4–8 players to start.',
            icon: Icons.group_add,
          ),
          _RuleStep(
            number: '2',
            title: 'Secret Roles',
            description: 'One player is randomly chosen as the Imposter. Everyone else is a Citizen who knows the secret word. The Imposter does NOT know the word.',
            icon: Icons.visibility_off,
          ),
          _RuleStep(
            number: '3',
            title: 'Give Clues',
            description: 'Players take turns giving a single-word clue related to the secret word. Citizens hint at the word without being too obvious. The Imposter must bluff!',
            icon: Icons.chat_bubble_outline,
          ),
          _RuleStep(
            number: '4',
            title: 'Discuss',
            description: 'After clue rounds, everyone discusses who they think the Imposter is. Look for vague or suspicious clues!',
            icon: Icons.forum,
          ),
          _RuleStep(
            number: '5',
            title: 'Vote',
            description: 'Vote for the player you think is the Imposter. Majority rules — ties mean the Imposter survives!',
            icon: Icons.how_to_vote,
          ),
          _RuleStep(
            number: '6',
            title: 'Last Chance',
            description: 'If the Imposter is voted out, they get one final chance to guess the secret word. A correct guess steals the win!',
            icon: Icons.lightbulb_outline,
          ),
          SizedBox(height: 20),
          _WinConditions(),
        ],
      ),
    );
  }
}

class _RuleStep extends StatelessWidget {
  const _RuleStep({required this.number, required this.title, required this.description, required this.icon});
  final String number;
  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: Icon(icon, color: AppColors.primary, size: 20)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Step $number: $title', style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
                  const SizedBox(height: 4),
                  Text(description, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WinConditions extends StatelessWidget {
  const _WinConditions();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withValues(alpha: 0.08), AppColors.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text('Win Conditions', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
            ],
          ),
          const SizedBox(height: 12),
          _condition(const Color(0xFF22C55E), 'Citizens win', 'Vote out the Imposter (and they fail to guess the word)'),
          const SizedBox(height: 8),
          _condition(const Color(0xFFEF4444), 'Imposter wins', 'Survive the vote, or guess the secret word after being caught'),
        ],
      ),
    );
  }

  Widget _condition(Color color, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 5),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(text: '$title: ', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: color)),
                TextSpan(text: desc, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
