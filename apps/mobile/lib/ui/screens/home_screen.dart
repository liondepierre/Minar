import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../models/calculation_method.dart';
import '../../state/prayer_controller.dart';
import '../../utils/kerahat_times.dart';
import '../theme.dart';
import '../widgets/countdown_card.dart';
import '../widgets/hijri_events_sheet.dart';
import '../widgets/kerahat_sheet.dart';
import '../widgets/prayer_tile.dart';
import '../widgets/qibla_sheet.dart';
import '../widgets/settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  final PrayerController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final PageController _pageController;
  final ScrollController _pillsScrollController = ScrollController();
  final List<GlobalKey> _pillKeys = [];
  bool _isSettingsOpen = false;
  bool _isSettingsUpdating = false;
  bool _isQiblaOpen = false;
  bool _isHijriOpen = false;
  bool _isKerahatOpen = false;
  double _timetableHeight = 450;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(
      initialPage: widget.controller.selectedDayIndex,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _pillsScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if ((_isSettingsOpen && !_isSettingsUpdating ||
              _isQiblaOpen ||
              _isHijriOpen ||
              _isKerahatOpen) &&
          mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
      }
    }
  }

  GlobalKey _pillKeyFor(int index) {
    while (_pillKeys.length <= index) {
      _pillKeys.add(GlobalKey());
    }
    return _pillKeys[index];
  }

  void _scrollPillsTo(int index) {
    if (!_pillsScrollController.hasClients || index < 0) return;
    if (index >= _pillKeys.length) return;
    final pillContext = _pillKeys[index].currentContext;
    if (pillContext != null) {
      Scrollable.ensureVisible(
        pillContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final maxExtent = _pillsScrollController.position.maxScrollExtent;
    final approxStep = _pillKeys.isEmpty ? 0.0 : maxExtent / _pillKeys.length;
    final targetOffset = (index * approxStep).clamp(0.0, maxExtent);
    _pillsScrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _formatDayLabel(int index, DateTime? dt, PrayerController c) {
    if (index == 0) return c.strings.today;
    if (index == 1) return c.strings.tomorrow;
    if (dt != null) {
      final wd = c.strings.weekdayShort(dt.weekday);
      return '$wd ${dt.day}';
    }
    return '${c.strings.day} ${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final schedule = c.schedule;
        final nextPrayer = c.nextPrayer;
        final weekly = c.weeklySchedule;
        final daysCount = weekly?.days.length ?? 1;
        final now = c.clock.value;
        final activeKerahatWindow = c.kerahatEnabled && schedule != null
            ? KerahatTimes.activeWindow(schedule, now)
            : null;
        final activeKerahatRemaining = activeKerahatWindow?.remainingFrom(now);

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(gradient: MinarTheme.backgroundGradient),
            child: SafeArea(
              child: RefreshIndicator(
                color: MinarTheme.goldWarm,
                backgroundColor: MinarTheme.surfaceSolid,
                onRefresh: () => c.fetchSchedule(force: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Bar
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(9),
                                      child: Image.asset(
                                        'assets/icon/app_icon.png',
                                        width: 28,
                                        height: 28,
                                        errorBuilder: (_, __, ___) => Icon(
                                          Icons.nightlight_round,
                                          color: MinarTheme.goldWarm,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      'Minar',
                                      style: TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: c.strings.qiblaTooltip,
                                      icon: const Icon(
                                        Icons.explore_outlined,
                                        color: MinarTheme.textSecondary,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        _isQiblaOpen = true;
                                        showModalBottomSheet<void>(
                                          context: context,
                                          isScrollControlled: true,
                                          enableDrag: true,
                                          backgroundColor: Colors.transparent,
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(24),
                                            ),
                                          ),
                                          builder: (_) =>
                                              QiblaSheet(controller: c),
                                        ).then((_) {
                                          if (mounted) _isQiblaOpen = false;
                                        });
                                      },
                                    ),
                                    if (c.isLoading)
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    MinarTheme.goldWarm),
                                          ),
                                        ),
                                      )
                                    else
                                      IconButton(
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          color: MinarTheme.textSecondary,
                                          size: 20,
                                        ),
                                        onPressed: () => c.autoLocation
                                            ? c.autoDetectLocation()
                                            : c.fetchSchedule(force: true),
                                      ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.tune_rounded,
                                        color: MinarTheme.textSecondary,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        _isSettingsOpen = true;
                                        showModalBottomSheet<void>(
                                          context: context,
                                          isScrollControlled: true,
                                          enableDrag: true,
                                          backgroundColor: Colors.transparent,
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(24),
                                            ),
                                          ),
                                          builder: (_) => SettingsSheet(
                                            controller: c,
                                            onUpdatingChanged: (updating) {
                                              _isSettingsUpdating = updating;
                                            },
                                          ),
                                        ).then((_) {
                                          _isSettingsUpdating = false;
                                          if (mounted) _isSettingsOpen = false;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Location Header
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: c.zoomEnhanced ? 22 : 19,
                                  color: MinarTheme.goldWarm,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${c.city}, ${c.country}',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: c.zoomEnhanced ? 21 : 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (schedule != null &&
                                (schedule.gregorianDate.isNotEmpty ||
                                    schedule.hijriDate.isNotEmpty)) ...[
                              const SizedBox(height: 2),
                              Padding(
                                padding: EdgeInsets.only(
                                  left: c.zoomEnhanced ? 24 : 21,
                                ),
                                child: Tooltip(
                                  message: c.strings.hijriEventsTooltip,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      _isHijriOpen = true;
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        enableDrag: true,
                                        backgroundColor: Colors.transparent,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(24),
                                          ),
                                        ),
                                        builder: (_) =>
                                            HijriEventsSheet(controller: c),
                                      ).then((_) {
                                        if (mounted) _isHijriOpen = false;
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              [
                                                if (schedule
                                                    .gregorianDate.isNotEmpty)
                                                  schedule.gregorianDate,
                                                if (schedule
                                                    .hijriDate.isNotEmpty)
                                                  schedule.hijriDate,
                                              ].join(' • '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: MinarTheme.textSecondary,
                                                fontSize:
                                                    c.zoomEnhanced ? 14 : 12.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: c.zoomEnhanced ? 16 : 14,
                                            color: MinarTheme.textSecondary
                                                .withValues(alpha: 0.65),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            if (c.errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: MinarTheme.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: MinarTheme.goldWarm
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 16,
                                      color: MinarTheme.goldWarm,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        c.errorMessage!,
                                        style: const TextStyle(
                                          color: MinarTheme.textPrimary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => c.clearError(),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: MinarTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),

                            // Hero Countdown Card (Minimal)
                            CountdownCard(
                              nextPrayer: nextPrayer,
                              useTurkish: c.useTurkish,
                              zoomEnhanced: c.zoomEnhanced,
                              strings: c.strings,
                              clock: c.clock,
                              nextPrayerLabel: nextPrayer != null
                                  ? (nextPrayer.isTomorrowFajr
                                      ? c.strings.tomorrowFajr
                                      : c.strings.nextPrayer)
                                  : null,
                              activeKerahatRemaining: activeKerahatRemaining,
                              activeKerahatWindow: activeKerahatWindow,
                              onKerahatTap: activeKerahatRemaining != null
                                  ? () {
                                      _isKerahatOpen = true;
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        enableDrag: true,
                                        backgroundColor: Colors.transparent,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(24),
                                          ),
                                        ),
                                        builder: (_) =>
                                            KerahatSheet(controller: c),
                                      ).then((_) {
                                        if (mounted) _isKerahatOpen = false;
                                      });
                                    }
                                  : null,
                            ),

                            const SizedBox(height: 22),

                            // Day Pager Section Header + Swipe Hint
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  c.selectedDayIndex == 0
                                      ? c.strings.todaySchedule
                                      : (c.selectedDayIndex == 1
                                          ? c.strings.tomorrowSchedule
                                          : c.strings.daySchedule(
                                              _formatDayLabel(
                                                      c.selectedDayIndex,
                                                      weekly
                                                          ?.days[c
                                                              .selectedDayIndex]
                                                          .items
                                                          .firstOrNull
                                                          ?.dateTime,
                                                      c)
                                                  .toUpperCase())),
                                  style: const TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                if (daysCount > 1)
                                  Row(
                                    children: [
                                      Text(
                                        c.strings.swipeDays,
                                        style: TextStyle(
                                          color: MinarTheme.goldWarm
                                              .withValues(alpha: 0.7),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.swipe_rounded,
                                        size: 13,
                                        color: MinarTheme.goldWarm
                                            .withValues(alpha: 0.7),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Horizontal Day Selector Pills
                            if (daysCount > 1)
                              SizedBox(
                                height: 36,
                                child: ListView.separated(
                                  controller: _pillsScrollController,
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: daysCount,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, index) {
                                    final isSelected =
                                        c.selectedDayIndex == index;
                                    final daySchedule = weekly!.days[index];
                                    final dt =
                                        daySchedule.items.firstOrNull?.dateTime;
                                    final label = _formatDayLabel(index, dt, c);

                                    return GestureDetector(
                                      key: _pillKeyFor(index),
                                      onTap: () {
                                        c.selectDayIndex(index);
                                        _scrollPillsTo(index);
                                        _pageController.animateToPage(
                                          index,
                                          duration:
                                              const Duration(milliseconds: 280),
                                          curve: Curves.easeOutCubic,
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? MinarTheme.goldWarm
                                              : MinarTheme.surfaceSubtle,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: isSelected
                                                ? MinarTheme.goldLight
                                                : MinarTheme.borderFaint,
                                            width: isSelected ? 1.5 : 1.0,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              color: isSelected
                                                  ? const Color(0xFF090E18)
                                                  : MinarTheme.textPrimary,
                                              fontSize: 12,
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            if (daysCount > 1) const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),

                    // Swipeable PageView of Daily Timetables
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      sliver: SliverToBoxAdapter(
                        child: LayoutBuilder(
                          builder: (context, constraints) => SizedBox(
                            height: _timetableHeight,
                            child: PageView.builder(
                              controller: _pageController,
                              itemCount: daysCount,
                              onPageChanged: (page) {
                                c.selectDayIndex(page);
                                _scrollPillsTo(page);
                              },
                              physics: const BouncingScrollPhysics(),
                              itemBuilder: (context, dayIdx) {
                                final daySchedule =
                                    weekly != null && dayIdx < weekly.days.length
                                        ? weekly.days[dayIdx]
                                        : schedule;

                                if (daySchedule == null) {
                                  return Center(
                                    child: Text(
                                      c.strings.noPrayerTimesAvailable,
                                      style: const TextStyle(
                                          color: MinarTheme.textSecondary),
                                    ),
                                  );
                                }

                                // Allow Column to measure its natural height across any font/zoom without clipping Yatsi.
                                return OverflowBox(
                                  minWidth: constraints.maxWidth,
                                  maxWidth: constraints.maxWidth,
                                  minHeight: 0,
                                  maxHeight: double.infinity,
                                  alignment: Alignment.topCenter,
                                  child: _MeasureSize(
                                    onChange: (size) {
                                      if (dayIdx == c.selectedDayIndex &&
                                          (size.height - _timetableHeight)
                                                  .abs() >
                                              0.5) {
                                        setState(() {
                                          _timetableHeight = size.height;
                                        });
                                      }
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: MinarTheme.surfaceSubtle
                                            .withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: MinarTheme.borderFaint),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(
                                          daySchedule.items.length,
                                          (index) {
                                            final item =
                                                daySchedule.items[index];
                                            final isNext =
                                                nextPrayer?.item.dateTime ==
                                                    item.dateTime;
                                            return Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                PrayerTile(
                                                  item: item,
                                                  isNext: isNext,
                                                  useTurkish: c.useTurkish,
                                                  language: c.appLanguage,
                                                  zoomEnhanced: c.zoomEnhanced,
                                                ),
                                                if (index <
                                                    daySchedule.items.length -
                                                        1)
                                                  const Divider(
                                                    height: 1,
                                                    thickness: 0.6,
                                                    indent: 14,
                                                    endIndent: 14,
                                                    color:
                                                        MinarTheme.borderFaint,
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom info label
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            [
                              c.method.title,
                              if (c.method != CalculationMethod.diyanet &&
                                  c.asrMadhhab == AsrMadhhab.hanafi)
                                c.strings.asrHanafiShort,
                              if (c.hasPrayerOffsets)
                                c.strings.timeAdjustmentsActive,
                            ].join(' · '),
                            style: TextStyle(
                              color: MinarTheme.textSecondary
                                  .withValues(alpha: 0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MeasureSize extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onChange;

  const _MeasureSize({required this.onChange, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMeasureSize renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onChange);

  ValueChanged<Size> onChange;
  Size? _lastSize;

  @override
  void performLayout() {
    super.performLayout();
    final newSize = hasSize ? size : null;
    if (newSize != null && newSize != _lastSize) {
      _lastSize = newSize;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) onChange(newSize);
      });
    }
  }
}
