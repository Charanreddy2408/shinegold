import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farm.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/list_search.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/step_form.dart';
import '../../shared/widgets/ux_components.dart';
import 'pickup_sheets.dart';
import 'widgets/pickup_row.dart';
import 'widgets/pickup_words.dart';
import 'widgets/truck_load.dart';

/// Which farm, which day, about how much. The truck shows the crates to bring.
class PlanPickupScreen extends ConsumerStatefulWidget {
  const PlanPickupScreen({super.key, this.farmId});

  /// Already chosen when coming from the farm's own page.
  final String? farmId;

  @override
  ConsumerState<PlanPickupScreen> createState() => _PlanPickupScreenState();
}

enum _Day { today, tomorrow, other }

class _PlanPickupScreenState extends ConsumerState<PlanPickupScreen> {
  late String? _farmId = widget.farmId;
  final _search = TextEditingController();
  final _kg = TextEditingController();
  final _note = TextEditingController();
  final _actionKey = newActionKey();
  DateTime? _day;
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _kg.dispose();
    _note.dispose();
    super.dispose();
  }

  static DateTime get _today => DateUtils.dateOnly(DateTime.now());

  double get _weight => weightFrom(_kg.text) ?? 0;

  Future<void> _choose(_Day day) async {
    if (day != _Day.other) {
      setState(
        () => _day = DateUtils.addDaysToDate(
          _today,
          day == _Day.today ? 0 : 1,
        ),
      );
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? DateUtils.addDaysToDate(_today, 2),
      firstDate: _today,
      lastDate: DateUtils.addDaysToDate(_today, 120),
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  _Day? get _dayChoice => switch (_day) {
        null => null,
        final day when DateUtils.isSameDay(day, _today) => _Day.today,
        final day
            when DateUtils.isSameDay(day, DateUtils.addDaysToDate(_today, 1)) =>
          _Day.tomorrow,
        _ => _Day.other,
      };

  Future<void> _save(Farm? farm) async {
    if (_busy) return;
    setState(() => _checked = true);
    if (farm == null || _day == null || _weight <= 0) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pickup = await ref.read(procurementProvider).plan(
            farmId: farm.id,
            crop: farm.crop,
            day: _day!,
            expectedKg: _weight,
            note: _note.text.trim(),
            actionKey: _actionKey,
          );
      if (!mounted) return;
      showShineToast(
        context,
        context.l10n.pickupPlanned(pickupDay(context, _day!)),
      );
      context.pushReplacement(AppRoutes.pickup(pickup.id));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final farms = ref.watch(farmsProvider).data ?? const <Farm>[];
    final farm = farms.where((farm) => farm.id == _farmId).firstOrNull;
    final missing = [farm == null, _day == null, _weight <= 0]
        .where((isMissing) => isMissing)
        .length;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.planPickup,
          leading: const BackButton(),
        ),
        child: IgnorePointer(
          ignoring: _busy,
          child: StepPage(
            children: [
              SectionHeader(title: l10n.whichFarm),
              _farm(farms, farm),
              SectionHeader(title: l10n.whichDay),
              _sides(
                child: ChoiceGrid<_Day>(
                  values: _Day.values,
                  selected: _dayChoice,
                  nameOf: (day) => switch (day) {
                    _Day.today => l10n.today,
                    _Day.tomorrow => l10n.tomorrow,
                    _Day.other => _dayChoice == _Day.other
                        ? shortDay(context, _day!)
                        : l10n.otherDay,
                  },
                  onSelected: (day) => unawaited(_choose(day)),
                ),
              ),
              SectionHeader(title: l10n.howMuchCrop),
              _sides(
                child: Column(
                  spacing: AppSpacing.lg,
                  children: [
                    TextField(
                      controller: _kg,
                      keyboardType: weightKeyboard,
                      inputFormatters: [weightLetters],
                      style: Theme.of(context).textTheme.titleLarge,
                      decoration: InputDecoration(
                        labelText: l10n.expectedKgLabel,
                        errorText:
                            _checked && _weight <= 0 ? l10n.enterWeight : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    TruckLoad(crates: 0, expected: cratesFor(_weight)),
                    Text(
                      l10n.cratesOnTruck(cratesFor(_weight)),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextField(
                      controller: _note,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 300,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.notesOptionalInput,
                        hintText: l10n.pickupNoteHint,
                      ),
                    ),
                    if (_error != null)
                      FriendlyErrorBanner(
                        message: _error!,
                        icon: Icons.error_outline_rounded,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StepAction(
        label: l10n.planPickup,
        busy: _busy,
        missing: _checked ? missing : 0,
        onPressed: () => unawaited(_save(farm)),
      ),
    );
  }

  /// The chosen farm, or the ones to choose from with the nearest harvest on
  /// top.
  Widget _farm(List<Farm> farms, Farm? farm) {
    final l10n = context.l10n;
    if (farm != null) {
      return RowGroup(
        children: [
          Row(
            children: [
              Expanded(
                child: FarmRow(
                  id: farm.id,
                  name: farm.name,
                  farm: farm,
                  line: '${farm.crop} · ${farm.farmer.displayName}',
                  hero: false,
                  onTap: () => setState(() => _farmId = null),
                ),
              ),
              if (widget.farmId == null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: TextButton(
                    onPressed: () => setState(() => _farmId = null),
                    child: Text(l10n.change),
                  ),
                ),
            ],
          ),
        ],
      );
    }
    final found = [
      for (final farm in farms)
        if (matchesListSearch(
          _search.text,
          [
            farm.name,
            farm.farmer.name,
            farm.farmer.mobile,
            farm.location,
            farm.crop,
          ],
        ))
          farm,
    ]..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _sides(
          child: ShineSearchBar(
            controller: _search,
            hint: l10n.searchFarmFarmerMobile,
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (found.isEmpty)
          _sides(child: Text(l10n.noPickupsHere))
        else
          RowGroup(
            children: [
              for (final farm in found.take(5))
                FarmRow(
                  id: farm.id,
                  name: farm.name,
                  farm: farm,
                  line: '${farm.crop} · ${farm.farmer.displayName}',
                  trailing: farm.hasHarvestDate
                      ? shortDay(context, farm.harvestDate)
                      : '',
                  hero: false,
                  onTap: () => setState(() => _farmId = farm.id),
                ),
            ],
          ),
        if (_checked)
          _sides(
            child: Text(
              l10n.whichFarm,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }

  Widget _sides({required Widget child}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
