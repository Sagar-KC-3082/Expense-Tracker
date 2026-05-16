import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/controllers/expense_controller.dart';
import '../../application/controllers/category_controller.dart';
import '../../application/states/expense_state.dart';
import '../../infrastructure/dtos/expense_response.dart';

enum SpendingFilter { today, week, month, all }

class SpendingInsightsScreen extends ConsumerStatefulWidget {
  const SpendingInsightsScreen({super.key});

  @override
  ConsumerState<SpendingInsightsScreen> createState() => _SpendingInsightsScreenState();
}

class _SpendingInsightsScreenState extends ConsumerState<SpendingInsightsScreen>
    with SingleTickerProviderStateMixin {
  SpendingFilter _filter = SpendingFilter.today;
  // null = nothing touched, >= 0 = valid section index (fl_chart can return -1, we ignore that)
  int? _touchedIndex;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late ScrollController _scrollController;
  bool _isCollapsed = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final isNowCollapsed = _scrollController.offset > 80;
      if (isNowCollapsed != _isCollapsed) {
        setState(() => _isCollapsed = isNowCollapsed);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  bool _isInRange(DateTime date, SpendingFilter filter) {
    final bs = date.toNepaliDateTime();
    final nowBs = NepaliDateTime.now();
    switch (filter) {
      case SpendingFilter.today:
        return bs.year == nowBs.year && bs.month == nowBs.month && bs.day == nowBs.day;
      case SpendingFilter.week:
        final norm = DateTime(date.year, date.month, date.day);
        final now = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
        final diff = now.difference(norm).inDays;
        return diff >= 0 && diff <= 7;
      case SpendingFilter.month:
        return bs.year == nowBs.year && bs.month == nowBs.month;
      case SpendingFilter.all:
        return true;
    }
  }

  void _onFilterChanged(SpendingFilter f) {
    setState(() {
      _filter = f;
      _touchedIndex = null;
    });
    _animController.reset();
    _animController.forward();
  }

  /// Group expenses by day label (e.g. "Mon", "Tue" for week; "1","2"... for month)
  Map<String, double> _buildDailyBuckets(List<ExpenseResponse> expenses) {
    final Map<String, double> buckets = {};
    final now = DateTime.now();

    if (_filter == SpendingFilter.today) {
      // Hourly buckets – simplified to morning/afternoon/evening/night
      for (final e in expenses) {
        final h = e.date.hour;
        String label;
        if (h < 6) label = 'Night';
        else if (h < 12) label = 'Morn';
        else if (h < 17) label = 'Noon';
        else if (h < 20) label = 'Eve';
        else label = 'Late';
        buckets[label] = (buckets[label] ?? 0) + e.amount;
      }
    } else if (_filter == SpendingFilter.week) {
      const dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
      // Last 7 days ordered oldest → newest
      for (int i = 7; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        final label = dayLabels[d.weekday % 7];
        buckets.putIfAbsent(label, () => 0);
      }
      for (final e in expenses) {
        final label = dayLabels[e.date.weekday % 7];
        if (buckets.containsKey(label)) {
          buckets[label] = (buckets[label] ?? 0) + e.amount;
        }
      }
    } else if (_filter == SpendingFilter.month) {
      // Month – group by week number within month
      for (final e in expenses) {
        final week = ((e.date.day - 1) ~/ 7) + 1;
        final label = 'Wk $week';
        buckets[label] = (buckets[label] ?? 0) + e.amount;
      }
    } else {
      // All – group by month
      for (final e in expenses) {
        final label = NepaliDateFormat('MMM').format(e.date.toNepaliDateTime());
        buckets[label] = (buckets[label] ?? 0) + e.amount;
      }
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expenseControllerProvider);
    final allCategories = ref.watch(categoryControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Spending Insights',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
        centerTitle: true,
      ),
      body: Builder(builder: (context) {
        if (state is LoadingState) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is FailureState) {
          return Center(child: Text(state.failureResponse.message));
        }
        if (state is! SuccessState<List<ExpenseResponse>>) {
          return const SizedBox.shrink();
        }

        final filtered = state.data.where((e) => _isInRange(e.date, _filter)).toList();
        final total = filtered.fold(0.0, (s, e) => s + e.amount);

        // Compute category sums
        final Map<String, double> sums = {};
        for (final e in filtered) {
          sums[e.category] = (sums[e.category] ?? 0) + e.amount;
        }
        final sorted = sums.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

        final dailyBuckets = _buildDailyBuckets(filtered);

        return CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Filter Tabs ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: _buildFilter(),
              ),
            ),

            // ── Hero Total ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _filter == SpendingFilter.today
                          ? 'Today\'s Total'
                          : _filter == SpendingFilter.week
                              ? 'Weekly Total'
                              : _filter == SpendingFilter.month
                                  ? 'Monthly Total'
                                  : 'All-Time Total',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.0, 0.2),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        'Rs. ${total.toStringAsFixed(0)}',
                        key: ValueKey<double>(total),
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontSize: 42,
                              letterSpacing: -1.5,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (sorted.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(),
              )
            else ...[
              // ── Daily Spending Bar Chart ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: _buildDailyChart(dailyBuckets),
                ),
              ),

              // ── Donut Chart ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: _buildDonutCard(sorted, total, allCategories),
                ),
              ),

              // ── Breakdown Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Category Breakdown',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),

              // ── Category Bars ──
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildCategoryRow(
                      sorted[index],
                      total,
                      allCategories,
                      index,
                    ),
                    childCount: sorted.length,
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 60)),
            ],
          ],
        );
      }),
    );
  }

  Widget _buildFilter() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SegmentedButton<SpendingFilter>(
        segments: const [
          ButtonSegment(value: SpendingFilter.today, label: Text('Today')),
          ButtonSegment(value: SpendingFilter.week, label: Text('7 Days')),
          ButtonSegment(value: SpendingFilter.month, label: Text('Month')),
          ButtonSegment(value: SpendingFilter.all, label: Text('All')),
        ],
        selected: {_filter},
        onSelectionChanged: (s) => _onFilterChanged(s.first),
        showSelectedIcon: false,
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.05),
                ),
              ),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryLight.withValues(alpha: 0.9),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.receipt_long_rounded, size: 28, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'No Expenses Yet! 🎉',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'You haven\'t logged any spending for this period. Great job saving your money!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDailyChart(Map<String, double> buckets) {
    if (buckets.isEmpty) return const SizedBox.shrink();

    final entries = buckets.entries.toList();
    final maxVal = entries.map((e) => e.value).fold(0.0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                _filter == SpendingFilter.today
                    ? 'Today\'s Spending'
                    : _filter == SpendingFilter.week
                        ? 'Daily Spending'
                        : _filter == SpendingFilter.month
                            ? 'Weekly Spending'
                            : 'Monthly Spending',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 130,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal * 1.35,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.primaryDark,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        'Rs.${rod.toY.toStringAsFixed(0)}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 55,
                      interval: maxVal > 0 ? (maxVal / 3).ceilToDouble() : 1,
                      getTitlesWidget: (value, meta) {
                        if (value == 0 || value > maxVal) return const SizedBox.shrink();
                        final label = value >= 1000
                            ? '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}k'
                            : value.toStringAsFixed(0);
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                        final val = entries[idx].value;
                        if (val == 0) return const SizedBox.shrink();
                        final label = val >= 1000 ? '${(val / 1000).toStringAsFixed(1)}k' : val.toStringAsFixed(0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            entries[idx].key,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        );
                      },
                      reservedSize: 32,
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxVal > 0 ? maxVal / 3 : 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.border,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: entries.asMap().entries.map((e) {
                  final isMax = e.value.value == maxVal && maxVal > 0;
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.value,
                        width: 26, 
                        borderRadius: BorderRadius.circular(8),
                        gradient: isMax 
                          ? const LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [AppColors.primaryDark, AppColors.primaryLight],
                            )
                          : null,
                        color: isMax ? null : AppColors.primary.withValues(alpha: 0.15),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutCard(
    List<MapEntry<String, double>> sorted,
    double total,
    List<CategoryItem> allCategories,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.donut_large_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'Spending Mix',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 68,
                    startDegreeOffset: -90,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            _touchedIndex = null;
                          } else {
                            final idx = response.touchedSection!.touchedSectionIndex;
                            // fl_chart can return -1 when touch is released — treat as deselect
                            _touchedIndex = idx >= 0 ? idx : null;
                          }
                        });
                      },
                    ),
                    sections: sorted.asMap().entries.map((e) {
                      final idx = e.key;
                      final entry = e.value;
                      final isTouched = _touchedIndex == idx;
                      final catItem = allCategories.firstWhere(
                        (c) => c.name == entry.key,
                        orElse: () => CategoryItem(
                            name: entry.key, color: AppColors.primaryLight, icon: Icons.category_rounded),
                      );
                      return PieChartSectionData(
                        color: catItem.color,
                        value: entry.value,
                        title: isTouched ? '${((entry.value / total) * 100).toStringAsFixed(0)}%' : '',
                        radius: isTouched ? 42 : 32,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                // Centre label
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      (_touchedIndex != null && _touchedIndex! >= 0 && _touchedIndex! < sorted.length)
                          ? sorted[_touchedIndex!].key
                          : 'Total',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rs. ${((_touchedIndex != null && _touchedIndex! >= 0 && _touchedIndex! < sorted.length) ? sorted[_touchedIndex!].value : total).toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.8,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Legend chips — always show % so pie stays uncluttered
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: sorted.asMap().entries.map((e) {
              final catItem = allCategories.firstWhere(
                (c) => c.name == e.value.key,
                orElse: () => CategoryItem(
                    name: e.value.key, color: AppColors.primaryLight, icon: Icons.category_rounded),
              );
              final isActive = _touchedIndex == e.key;
              final pct = total > 0 ? ((e.value.value / total) * 100).toStringAsFixed(0) : '0';
              return GestureDetector(
                onTap: () => setState(() => _touchedIndex = isActive ? null : e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: catItem.color.withValues(alpha: isActive ? 0.25 : 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive ? catItem.color.withValues(alpha: 0.8) : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: catItem.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        e.value.key,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    MapEntry<String, double> entry,
    double total,
    List<CategoryItem> allCategories,
    int index,
  ) {
    final catItem = allCategories.firstWhere(
      (c) => c.name == entry.key,
      orElse: () => CategoryItem(
          name: entry.key, color: AppColors.primaryLight, icon: Icons.category_rounded),
    );
    final percent = total > 0 ? (entry.value / total) : 0.0;
    final isHighlighted = _touchedIndex == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted ? catItem.color.withValues(alpha: 0.08) : AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHighlighted ? catItem.color.withValues(alpha: 0.4) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: catItem.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(catItem.icon, color: catItem.color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.key,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rs. ${entry.value.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: catItem.color,
                        ),
                  ),
                  Text(
                    '${(percent * 100).toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          LayoutBuilder(builder: (ctx, constraints) {
            return Stack(
              children: [
                Container(
                  height: 5,
                  width: constraints.maxWidth,
                  decoration: BoxDecoration(
                    color: catItem.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  height: 5,
                  width: constraints.maxWidth * percent,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [catItem.color.withValues(alpha: 0.6), catItem.color],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// Delegate for the sticky filter tab bar.
class _FilterTabDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  const _FilterTabDelegate({required this.child});

  @override
  double get minExtent => 66;

  @override
  double get maxExtent => 66;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(_FilterTabDelegate oldDelegate) => oldDelegate.child != child;
}
