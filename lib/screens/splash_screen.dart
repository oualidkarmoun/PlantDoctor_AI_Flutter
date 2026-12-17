import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/pd_ui.dart';

/// Écran de démarrage animé (logo qui apparaît), puis [next].
class SplashScreen extends StatefulWidget {
  final Widget next;
  const SplashScreen({super.key, required this.next});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Le logo est chargé avant l'animation (sinon, sur le web, seule son
    // ombre apparaît au début). Au plus 400 ms d'attente.
    Future.any([
      precacheImage(const AssetImage(PdLogo.asset), context),
      Future.delayed(const Duration(milliseconds: 400)),
    ]).whenComplete(_start);
  }

  void _start() {
    if (!mounted) return;
    _c.forward();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => widget.next,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    final fade = CurvedAnimation(parent: _c, curve: const Interval(0.3, 1));
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: SafeArea(
        child: Stack(
          children: [
            // Anneaux botaniques concentriques
            Center(
              child: FadeTransition(
                opacity: fade,
                child: Stack(alignment: Alignment.center, children: [
                  for (final d in const [346.0, 283.0, 224.0, 165.0])
                    Container(
                      width: d,
                      height: d,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0x6B6F9D77), width: 1),
                      ),
                    ),
                ]),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: scale,
                    child: const PdLogo(size: 108, shadow: true),
                  ),
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: fade,
                    child: const Column(children: [
                      Text('PLANTDOCTOR AI',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 29,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      SizedBox(height: 4),
                      Text('Un autre regard sur les feuilles',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFFE0EEDB))),
                    ]),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 40,
              child: Center(
                child: FadeTransition(
                  opacity: fade,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                        color: const Color(0xFF2B6340),
                        borderRadius: BorderRadius.circular(18)),
                    child: const Text('CARNET BOTANIQUE',
                        style: TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE1F2DA))),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
