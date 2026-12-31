import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/night_field.dart';
import '../../shared/widgets/shine_logo.dart';

/// The logo, for as long as it takes to know who is signed in and no longer.
/// People open the app many times a day, so it never makes them wait for show.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  /// Long enough to see the logo instead of a flash.
  static const _least = Duration(milliseconds: 700);

  late final _in = AnimationController(vsync: this, duration: AppMotion.sheet);
  late final _shown = CurvedAnimation(parent: _in, curve: AppMotion.easeOut);
  late final Timer _timer;
  bool _seen = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    unawaited(_in.forward().orCancel.catchError((_) {}));
    _timer = Timer(_least, () {
      setState(() => _seen = true);
      unawaited(_goNext());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _shown.dispose();
    _in.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    final auth = ref.read(authProvider);
    if (!_seen || _gone || auth.isLoading) return;
    _gone = true;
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

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, __) => _goNext());
    final waiting = _seen && ref.watch(authProvider).isLoading;
    final text = Theme.of(context).textTheme;
    final still = AppMotion.reduced(context);
    return Scaffold(
      body: NightField(
        horizon: MediaQuery.sizeOf(context).height * 0.5,
        child: OnNight(
          child: SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  ScaleTransition(
                    scale: still
                        ? const AlwaysStoppedAnimation(1)
                        : Tween<double>(begin: 0.96, end: 1).animate(_shown),
                    child:
                        const Hero(tag: ShineLogo, child: ShineLogo(size: 184)),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FadeTransition(
                    opacity: _shown,
                    child: Text(
                      'ORGANIC AGRO INVENTION',
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(color: AppColors.sun),
                    ),
                  ),
                  const Spacer(flex: 3),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                      children: [
                        Text(
                          waiting ? context.l10n.checkingSession : '',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium
                              ?.copyWith(color: AppColors.onNightSoft),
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
      ),
    );
  }
}
