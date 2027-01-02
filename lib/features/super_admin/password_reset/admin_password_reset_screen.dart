import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/password_reset_request.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/sliver_row_group.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../executives/executives_screen.dart';

/// Executives who forgot their password: the ones waiting first, then the
/// ones already dealt with.
class AdminPasswordResetScreen extends ConsumerStatefulWidget {
  const AdminPasswordResetScreen({super.key});

  @override
  ConsumerState<AdminPasswordResetScreen> createState() =>
      _AdminPasswordResetScreenState();
}

class _AdminPasswordResetScreenState
    extends ConsumerState<AdminPasswordResetScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(passwordResetsProvider.notifier).ensure());
      unawaited(ref.read(teamProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() =>
      ref.read(passwordResetsProvider.notifier).refresh();

  /// Asks first: once approved, the employee ID is all it takes to set a new
  /// password, and that cannot be taken back.
  Future<void> _approve(PasswordResetRequestItem request) async {
    final l10n = context.l10n;
    final person = (ref.read(teamProvider).data ?? const <Executive>[])
        .where((e) => e.id == request.userId)
        .firstOrNull;
    final name = request.userName;
    final sure = await showShineSheet<bool>(
      context: context,
      title: l10n.approvePasswordResetQuestion,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Text(
            l10n.approveResetWarning(request.employeeId, name),
            style: Theme.of(sheet).textTheme.bodyLarge,
          ),
          if (person != null && person.mobile.isNotEmpty)
            QuickAction(
              icon: Icons.call_rounded,
              label: l10n.callPerson(name),
              onTap: () => unawaited(
                ContactLauncher.callOrSnack(sheet, person.mobile),
              ),
            ),
        ],
      ),
      footer: (sheet) => ShinePrimaryButton(
        label: l10n.approve,
        onPressed: () => Navigator.pop(sheet, true),
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await ref.read(passwordResetsProvider.notifier).change(
            apply: (all) => [
              for (final r in all) r.id == request.id ? r.approvedNow() : r,
            ],
            send: () async {
              await ref
                  .read(authRepositoryProvider)
                  .approvePasswordReset(requestId: request.id);
              if (!mounted) return;
              showShineToast(
                context,
                l10n.approvedCanSetPassword(request.employeeId),
              );
            },
          );
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        l10n.resetNotApproved(formatApiError(e)),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(passwordResetsProvider);
    final all = [...?saved.data]
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    final waiting = all.where((r) => r.isPending).toList();
    final earlier = all.where((r) => !r.isPending).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: l10n.passwordResets,
          subtitle: l10n.passwordResetsSubtitle,
        ),
        child: QuietRefresh(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SavedNotice(saved: saved, onRetry: _refresh),
              ),
              if (saved.isFirstLoad)
                const SliverToBoxAdapter(child: PeopleSkeleton())
              else if (saved.data == null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  ),
                )
              else if (waiting.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xxl,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: ShineEmptyState(
                      icon: Icons.lock_open_rounded,
                      title: l10n.noPendingRequests,
                      subtitle: l10n.noResetsHint,
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: waiting.length,
                  itemBuilder: (context, i) => _Waiting(
                    request: waiting[i],
                    onApprove: () => unawaited(_approve(waiting[i])),
                  ),
                ),
              if (earlier.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader(title: l10n.earlierRequests),
                ),
                SliverRowGroup(
                  itemCount: earlier.length,
                  itemBuilder: (context, i) => _Person(request: earlier[i]),
                ),
              ],
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.xxxl),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.request, required this.onApprove});

  final PasswordResetRequestItem request;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: ShineCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Person(request: request),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: ShinePrimaryButton(
                  label: context.l10n.approve,
                  onPressed: onApprove,
                ),
              ),
            ],
          ),
        ),
      );
}

class _Person extends StatelessWidget {
  const _Person({required this.request});

  final PasswordResetRequestItem request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final tag = request.isApproved
        ? (l10n.approved, ShineTone.now, Icons.lock_open_rounded)
        : request.isCompleted
            ? (
                l10n.passwordChangedTag,
                ShineTone.done,
                Icons.check_circle_rounded,
              )
            : request.isRejected
                ? (l10n.rejected, ShineTone.problem, Icons.block_rounded)
                : null;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.lg,
        children: [
          UserAvatar(name: request.userName),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.userName, style: text.titleMedium),
                Text(
                  '${request.employeeId} · '
                  '${l10n.askedAt(dayName(context, request.requestedAt))}',
                  style: text.bodyMedium,
                ),
                if (tag case (final label, final tone, final icon))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: ShineTag(label: label, tone: tone, icon: icon),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
