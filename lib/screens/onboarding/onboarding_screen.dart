import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/routes.dart';
import '../../providers/onboarding_provider.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: size.width,
        height: size.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF5EEFA), Color(0xFFFFFFFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned(
                      top: 10,
                      right: 30,
                      child: Image.asset(
                        'assets/images/welcome/cloud_top.png',
                        width: 80,
                      ),
                    ),
                    Positioned(
                      top: 60,
                      left: 10,
                      child: Image.asset(
                        'assets/images/welcome/cloud_left.png',
                        width: 60,
                      ),
                    ),
                    Positioned(
                      top: size.height * 0.32,
                      right: 15,
                      child: Image.asset(
                        'assets/images/welcome/cloud_outline_right.png',
                        width: 50,
                      ),
                    ),
                    Positioned(
                      top: size.height * 0.28,
                      left: size.width * 0.15,
                      child: Image.asset(
                        'assets/images/welcome/cloud_outline_mid.png',
                        width: 45,
                      ),
                    ),
                    Positioned(
                      top: size.height * 0.22,
                      right: 20,
                      child: Image.asset(
                        'assets/images/welcome/plane_trail.png',
                        width: 160,
                      ),
                    ),
                    Positioned(
                      top: size.height * 0.18,
                      right: 20,
                      child: Image.asset(
                        'assets/images/welcome/paper_plane.png',
                        width: 40,
                      ),
                    ),
                    Positioned.fill(
                      child: Column(
                        children: [
                          SizedBox(height: size.height * 0.08),
                          const Text(
                            'Welcome to the\nworld of',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1040),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/welcome/sparkle_left.png',
                                width: 24,
                              ),
                              const SizedBox(width: 6),
                              Column(
                                children: [
                                  const Text(
                                    'real peoples',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 38,
                                      fontWeight: FontWeight.w700,
                                      fontStyle: FontStyle.italic,
                                      color: Color(0xFF8B5CF6),
                                      height: 1.1,
                                    ),
                                  ),
                                  Image.asset(
                                    'assets/images/welcome/underline.png',
                                    width: 200,
                                  ),
                                ],
                              ),
                              const SizedBox(width: 6),
                              Image.asset(
                                'assets/images/welcome/sparkle_right.png',
                                width: 24,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Image.asset(
                              'assets/images/welcome/neighborhood.png',
                              width: size.width,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF0EBF0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () async {
                            await ref
                                .read(onboardingSeenProvider.notifier)
                                .markSeen();
                            if (context.mounted) context.go(Routes.login);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Let's Get Started",
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 12),
                              Icon(
                                Icons.arrow_forward,
                                color: Colors.white,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account? ',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            await ref
                                .read(onboardingSeenProvider.notifier)
                                .markSeen();
                            if (context.mounted) context.go(Routes.login);
                          },
                          child: const Text(
                            'Log in',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1040),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
