import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'admin/admin_shell.dart';
import 'app_models.dart';
import 'app_store.dart';
import 'core/storage.dart';
import 'customer/customer_shell.dart';
import 'kasir/kasir_shell.dart';
import 'login_page.dart';
import 'services/api_service.dart';

/// Warna brand splash sesuai brief.
const _royalBlue = Color(0xFF0645AD);
const _deepBlue = Color(0xFF021A3D);
const _gold = Color(0xFFFFC928);
const _logoAsset = 'assets/Nongkrongin Univ Campus Hangout.png';

enum _SplashTarget { login, admin, kasir, customer }

/// Splash screen animasi Nongkrongin_Univ.
///
/// Animasi berjalan ±4,2 detik. Sesi divalidasi paralel agar tidak menambah
/// waktu tunggu; setelah animasi selesai pengguna diarahkan ke halaman sesuai
/// role, atau ke login bila belum punya sesi.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _tapBounce;

  late final Animation<double> _backgroundProgress;
  late final Animation<double> _glow;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _decorFade;
  late final Animation<double> _decorTurn;
  late final Animation<double> _decorTurnReverse;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _progress;
  late final Animation<double> _footerFade;
  late final Animation<double> _tapScale;

  _SplashTarget _target = _SplashTarget.login;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _tapBounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _defineAnimations();
    _startSplash();
  }

  void _defineAnimations() {
    _backgroundProgress = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.24, curve: Curves.easeOutCubic),
    );
    _glow = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.18, 0.58, curve: Curves.easeOut),
    );
    _logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.12, 0.28, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.10, 0.48, curve: Curves.elasticOut),
      ),
    );
    _decorFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.02, 0.30, curve: Curves.easeOut),
    );
    _decorTurn = Tween<double>(begin: -0.025, end: 0.055).animate(
      CurvedAnimation(parent: _intro, curve: Curves.easeInOutCubic),
    );
    _decorTurnReverse = Tween<double>(begin: 0.045, end: -0.035).animate(
      CurvedAnimation(parent: _intro, curve: Curves.easeInOutCubic),
    );
    _titleFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.34, 0.52, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.32),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.34, 0.56, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.42, 0.60, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.30),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.42, 0.64, curve: Curves.easeOutCubic),
      ),
    );
    _progress = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.50, 0.92, curve: Curves.easeInOutCubic),
      ),
    );
    _footerFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.62, 0.80, curve: Curves.easeOut),
    );
    _tapScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 1.055)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.055, end: 1)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 55,
      ),
    ]).animate(_tapBounce);
  }

  Timer? _safetyTimer;

  void _startSplash() {
    _prepareSession();
    final animationFuture = _intro.forward();
    _finish(animationFuture);
    // Safety net: paksa navigasi setelah 8 detik walau animasi/sesi macet.
    _safetyTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) _goToNextPage();
    });
  }

  Future<void> _finish(TickerFuture animationFuture) async {
    try {
      await animationFuture;
    } catch (_) {
      // Animasi dibatalkan (mis. widget di-dispose). Abaikan.
    }
    if (!mounted) return;
    _safetyTimer?.cancel();
    _goToNextPage();
  }

  /// Siapkan sesi sambil splash tetap beranimasi.
  ///
  /// Hanya baca token & role dari cache (cepat, in-memory). Sinkronisasi API
  /// dijalankan di background SETELAH navigasi agar splash tidak pernah macet.
  void _prepareSession() {
    final token = AppStorage.token;
    final userJson = AppStorage.userJson;

    if (token == null || token.isEmpty || userJson == null) {
      _target = _SplashTarget.login;
      return;
    }

    UserRole cachedRole;
    try {
      cachedRole = _parseRole(userJson['role'] ?? 'customer');
      AppStore.currentUser = AppUser(
        id: userJson['id']?.toString() ?? '',
        nama: userJson['name'] ?? userJson['nama'] ?? '',
        email: userJson['email'] ?? '',
        password: '',
        role: cachedRole,
        identitas: userJson['nim'] ?? '',
        kelas: userJson['kelas'],
      );
    } catch (_) {
      _target = _SplashTarget.login;
      return;
    }
    _target = _targetFor(cachedRole);
  }

  /// Sinkronisasi data dari backend di background setelah navigasi.
  /// Gagal tidak memengaruhi UI karena data cache sudah dipakai.
  Future<void> _syncInBackground() async {
    try {
      await AppStore.syncFromApi().timeout(const Duration(seconds: 10));
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await AppStorage.clear();
        AppStore.currentUser = null;
      }
    } catch (_) {
      // Timeout/jaringan: lanjut dengan data cache.
    }
  }

  void _pulseLogo() {
    if (_tapBounce.isAnimating) return;
    _tapBounce.forward(from: 0);
  }

  UserRole _parseRole(Object? raw) {
    final role = raw.toString().toLowerCase();
    if (role.contains('admin')) return UserRole.admin;
    if (role.contains('kasir') || role.contains('cashier')) {
      return UserRole.kasir;
    }
    return UserRole.customer;
  }

  _SplashTarget _targetFor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return _SplashTarget.admin;
      case UserRole.kasir:
        return _SplashTarget.kasir;
      case UserRole.customer:
        return _SplashTarget.customer;
    }
  }

  void _goToNextPage() {
    _safetyTimer?.cancel();
    final Widget destination;
    switch (_target) {
      case _SplashTarget.admin:
        destination = const AdminShell();
        break;
      case _SplashTarget.kasir:
        destination = const KasirShell();
        break;
      case _SplashTarget.customer:
        destination = const CustomerShell();
        break;
      case _SplashTarget.login:
        destination = const LoginPage();
        break;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: fade, child: child);
        },
      ),
    );

    // Sync data dari backend di background setelah navigasi.
    if (_target != _SplashTarget.login) {
      _syncInBackground();
    }
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _intro.dispose();
    _tapBounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _royalBlue,
      body: AnimatedBuilder(
        animation: _intro,
        builder: (context, _) {
          final size = MediaQuery.sizeOf(context);
          return Stack(
            children: [
              Positioned.fill(child: _buildBackground()),
              Positioned.fill(
                child: IgnorePointer(child: _buildDecorations(size)),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 700;
                    final logoWidth = math.min(
                      constraints.maxWidth * 0.72,
                      420.0,
                    );
                    final barWidth = math.min(constraints.maxWidth * 0.62, 300.0);

                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: compact ? 20 : 32,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildLogo(logoWidth),
                              SizedBox(height: compact ? 20 : 30),
                              _buildTitle(compact),
                              const SizedBox(height: 8),
                              _buildTagline(),
                              SizedBox(height: compact ? 26 : 36),
                              _buildLoadingBar(barWidth),
                              SizedBox(height: compact ? 16 : 22),
                              _buildFooter(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBackground() {
    final t = _backgroundProgress.value;
    final top = Color.lerp(_deepBlue, _royalBlue, t) ?? _royalBlue;
    final bottom = Color.lerp(
      const Color(0xFF02132E),
      const Color(0xFF0A57C9),
      t,
    ) ?? _royalBlue;
    final glow = _glow.value;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.95,
            colors: [
              _gold.withValues(alpha: 0.13 * glow),
              _gold.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDecorations(Size size) {
    final ring = math.max(size.width, size.height) * 0.66;
    final opacity = _decorFade.value;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -ring * 0.56,
          right: -ring * 0.34,
          child: RotationTransition(
            turns: _decorTurn,
            child: Container(
              width: ring,
              height: ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10 * opacity),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -ring * 0.62,
          left: -ring * 0.44,
          child: RotationTransition(
            turns: _decorTurnReverse,
            child: Container(
              width: ring,
              height: ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _gold.withValues(alpha: 0.16 * opacity),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: size.height * 0.18,
          left: size.width * 0.11,
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: _gold,
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: size.height * 0.29,
          right: size.width * 0.14,
          child: Opacity(
            opacity: opacity * 0.8,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: size.height * 0.18,
          right: size.width * 0.10,
          child: Opacity(
            opacity: opacity * 0.65,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(double logoWidth) {
    final radius = logoWidth * 0.075;

    return SizedBox(
      width: logoWidth,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          IgnorePointer(
            child: Container(
              width: logoWidth * 0.96,
              height: logoWidth * 0.96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _gold.withValues(alpha: 0.20 * _glow.value),
                    _gold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          ScaleTransition(
            scale: _logoScale,
            child: ScaleTransition(
              scale: _tapScale,
              child: FadeTransition(
                opacity: _logoFade,
                child: GestureDetector(
                  onTap: _pulseLogo,
                  child: RepaintBoundary(
                    child: Container(
                      padding: EdgeInsets.all(logoWidth * 0.035),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(radius),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00133A).withValues(alpha: 0.30),
                            blurRadius: logoWidth * 0.10,
                            offset: Offset(0, logoWidth * 0.045),
                          ),
                          BoxShadow(
                            color: _gold.withValues(alpha: 0.10),
                            blurRadius: logoWidth * 0.15,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(radius * 0.7),
                        child: AspectRatio(
                          aspectRatio: 1448 / 1086,
                          child: Image.asset(
                            _logoAsset,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            gaplessPlayback: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(bool compact) {
    return FadeTransition(
      opacity: _titleFade,
      child: SlideTransition(
        position: _titleSlide,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Nongkrongin_Univ',
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 27 : 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.7,
              shadows: [
                Shadow(
                  color: const Color(0xFF00133A).withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return FadeTransition(
      opacity: _taglineFade,
      child: SlideTransition(
        position: _taglineSlide,
        child: Text(
          'Temukan Tempat, Temukan Cerita',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _gold,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingBar(double barWidth) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final value = _progress.value.clamp(0.0, 1.0);
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: barWidth,
            height: 8,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFDC72), _gold],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: _gold.withValues(alpha: 0.55),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return FadeTransition(
      opacity: _footerFade,
      child: Text(
        'KANTIN KAMPUS  •  UNHASY',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.58),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.2,
        ),
      ),
    );
  }
}
