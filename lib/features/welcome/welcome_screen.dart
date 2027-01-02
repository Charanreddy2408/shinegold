import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../shared/motion/behind_opening.dart';
import '../../shared/providers/admin_data.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/providers/farmer_data.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/meadow.dart';
import '../../shared/widgets/shine_logo.dart';
import '../../shared/widgets/sky_field.dart';
import '../auth/role_picker.dart';

/// Sunrise over the field. The light comes over the hills, the logo opens in
/// it, and the sun runs over the crop towards the person and over the logo.
///
/// It takes the same time for everybody, signed in or not, and comes again after
/// logging out. A tap skips the rest. What the first page needs is loaded while
/// it plays.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key, this.overHome = false});

  /// The first page is being made behind it, and it lifts when that stands.
  final bool overHome;

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  static const _whole = Duration(milliseconds: 2400);

  /// A still picture needs less.
  static const _still = Duration(milliseconds: 900);

  /// The longest that the first page may keep it standing.
  static const _patience = Duration(milliseconds: 1200);

  /// The page itself has shown the sunrise while the app loaded.
  static const _onWeb = Duration(milliseconds: 600);

  /// Whether it has played since the app was started.
  static bool _played = false;

  // It is also the time the page stands there, so a phone that wants no
  // movement must not run through it at once.
  late final _in = AnimationController(
    vsync: this,
    duration: _whole,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener((status) {
      if (status.isCompleted) _finish();
    });
  late final _rise = CurvedAnimation(
    parent: _in,
    curve: const Interval(0, 0.9, curve: Curves.easeOutCubic),
  );
  late final _logo = CurvedAnimation(
    parent: _in,
    curve: const Interval(0.12, 1),
  );
  late final _words = CurvedAnimation(
    parent: _in,
    curve: const Interval(0.5, 0.72, curve: AppMotion.easeOut),
  );
  bool _seen = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    // In a browser web/index.html has drawn the logo while the app loaded.
    if (kIsWeb && !_played) {
      _in.value = 1 - _onWeb.inMicroseconds / _whole.inMicroseconds;
    }
    _played = true;
    unawaited(_in.forward().orCancel.catchError((_) {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppMotion.reduced(context)) _shorten();
      switch (ref.read(authProvider).valueOrNull?.user.role) {
        // The faces are there at once when the sign-in page opens.
        case null:
          unawaited(RolePicker.warmUp(context));
        case UserRole.superAdmin:
          _load([farmsProvider, adminStatsProvider, teamProvider]);
        case UserRole.executive:
          _load([farmsProvider, myVisitsProvider, executiveDashboardProvider]);
        case UserRole.farmer:
          _load([farmerBalanceProvider, farmerAccountProvider]);
      }
    });
  }

  /// So the first page has something to show when it opens. It finds the answer
  /// there, or still on its way, and does not ask twice.
  void _load(List<SavedProvider<Object?>> first) {
    for (final provider in first) {
      unawaited(ref.read(provider.notifier).ensure());
    }
  }

  void _finish() {
    if (!mounted || _seen) return;
    setState(() => _seen = true);
    unawaited(_goNext());
  }

  void _shorten() {
    if (_seen) return;
    unawaited(_in.animateTo(1, duration: _still).orCancel.catchError((_) {}));
  }

  @override
  void dispose() {
    _rise.dispose();
    _logo.dispose();
    _words.dispose();
    _in.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final auth = ref.read(authProvider);
    if (!_seen || _gone || auth.isLoading) return;
    _gone = true;
    if (widget.overHome) await _homeStands();
    if (!mounted) return;
    final user = auth.hasError ? null : auth.valueOrNull?.user;
    // A live session skips the language screen, unless the app was closed
    // before it was answered.
    final languageChosen =
        user == null || await LocaleNotifier.isLanguagePromptDone();
    if (!mounted) return;
    context.go(
      user == null
          ? AppRoutes.login
          : !languageChosen
              ? AppRoutes.languageSetup
              : AppRoutes.homeFor(user.role),
    );
  }

  /// Mostly it does already. A slow phone holds the finished picture a little
  /// longer, which nobody sees, instead of stumbling into the page.
  Future<void> _homeStands() async {
    final ready = BehindOpening.ready;
    if (ready.value) return;
    final stands = Completer<void>();
    void look() {
      if (ready.value && !stands.isCompleted) stands.complete();
    }

    ready.addListener(look);
    await stands.future.timeout(_patience, onTimeout: () {});
    ready.removeListener(look);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, __) => unawaited(_goNext()));
    final waiting = _seen && ref.watch(authProvider).isLoading;
    final text = Theme.of(context).textTheme;
    final still = AppMotion.reduced(context);
    final Size(:height, :shortestSide) = MediaQuery.sizeOf(context);
    final logo = (shortestSide * 0.56).clamp(150.0, 300.0);
    // The middle of the logo is the middle of the sun.
    const sun = Alignment(0, -0.30);
    final middle = height * (1 + sun.y) / 2;
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Meadow(
          sun: sun,
          horizon: 0.66,
          risen: still ? kAlwaysCompleteAnimation : _rise,
          child: OnSky(
            child: Stack(
              children: [
                Positioned(
                  top: middle - logo / 2,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      FlyingLogo(
                        size: logo,
                        way: widget.overHome ? FlyingLogo.home : FlyingLogo,
                        grown: still ? kAlwaysCompleteAnimation : _logo,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FadeTransition(
                        opacity: still ? kAlwaysCompleteAnimation : _words,
                        child: Text(
                          'ORGANIC AGRO INVENTION',
                          textAlign: TextAlign.center,
                          style: text.titleMedium
                              ?.copyWith(color: AppColors.leafDeep),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        waiting ? context.l10n.checkingSession : '',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium
                            ?.copyWith(color: AppColors.onSkySoft),
                      ),
                      SlowOperationNotice(
                        active: waiting,
                        message: context.l10n.stillConnecting,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
