import 'package:flutter/material.dart';
import 'login_page.dart';
import 'register_page.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Animation décalée (staggered) : chaque élément apparaît un peu après l'autre
  Animation<double> _fade(double start, double end) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primary,
              Color.lerp(scheme.primary, scheme.tertiary, 0.6)!,
              scheme.tertiary,
            ],
          ),
        ),
        child: Stack(
          children: [
            // --- Formes décoratives en arrière-plan ---
            Positioned(
              top: -80,
              right: -60,
              child: _BlurCircle(size: 220, color: Colors.white.withValues(alpha: 0.12)),
            ),
            Positioned(
              bottom: -100,
              left: -70,
              child: _BlurCircle(size: 260, color: Colors.white.withValues(alpha: 0.10)),
            ),
            Positioned(
              top: 160,
              left: -40,
              child: _BlurCircle(size: 120, color: Colors.white.withValues(alpha: 0.08)),
            ),

            // --- Contenu principal ---
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Spacer(),

                    // Logo animé (fondu + zoom)
                    FadeTransition(
                      opacity: _fade(0.0, 0.5),
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.7, end: 1.0)
                            .animate(_fade(0.0, 0.55)),
                        child: Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.20),
                                blurRadius: 30,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.auto_stories_rounded,
                            size: 64,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Titre
                    _SlideFade(
                      animation: _fade(0.25, 0.7),
                      child: const Text(
                        'Smart Study AI',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Sous-titre
                    _SlideFade(
                      animation: _fade(0.35, 0.8),
                      child: Text(
                        'Ton assistant intelligent pour\nréussir tes études',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withValues(alpha: 0.92),
                          height: 1.6,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Bouton "Se connecter"
                    _SlideFade(
                      animation: _fade(0.55, 0.9),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: scheme.primary,
                            elevation: 6,
                            shadowColor: Colors.black.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.login_rounded, size: 20),
                          label: const Text('Se connecter'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginPage()),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Bouton "Créer un compte"
                    _SlideFade(
                      animation: _fade(0.65, 1.0),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 1.8,
                            ),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                          label: const Text('Créer un compte'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterPage()),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Cercle flou décoratif pour l'arrière-plan
class _BlurCircle extends StatelessWidget {
  final double size;
  final Color color;
  const _BlurCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

// Combine fondu + glissement vers le haut, réutilisable
class _SlideFade extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  const _SlideFade({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, 24 * (1 - animation.value)),
            child: child,
          );
        },
        child: child,
      ),
    );
  }
}