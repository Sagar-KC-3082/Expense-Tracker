import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/controllers/expense_controller.dart';
import '../../application/states/expense_state.dart';
import '../../infrastructure/dtos/expense_response.dart';
import '../widgets/expense_list_tile.dart';
import 'add_expense_screen.dart';
import 'all_transactions_screen.dart';
import 'spending_insights_screen.dart';

enum TimeFilter { today, week, month, all }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  TimeFilter _currentFilter = TimeFilter.today;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Good Night 🌙';
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }

  bool _isDateInRange(DateTime expenseDate, TimeFilter filter) {
    final expenseBS = expenseDate.toNepaliDateTime();
    final nowBS = NepaliDateTime.now();
    switch (filter) {
      case TimeFilter.today:
        return expenseBS.year == nowBS.year &&
            expenseBS.month == nowBS.month &&
            expenseBS.day == nowBS.day;
      case TimeFilter.week:
        final normalizedExpense = DateTime(expenseDate.year, expenseDate.month, expenseDate.day);
        final normalizedNow = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
        return normalizedNow.difference(normalizedExpense).inDays.abs() <= 7;
      case TimeFilter.month:
        return expenseBS.year == nowBS.year && expenseBS.month == nowBS.month;
      case TimeFilter.all:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expenseControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _getGreeting(),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: _buildBody(context, state),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AddExpenseScreen(),
            fullscreenDialog: true,
          ),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(BuildContext context, BaseState state) {
    if (state is LoadingState) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is FailureState) {
      return Center(child: Text(state.failureResponse.message));
    }
    if (state is SuccessState<List<ExpenseResponse>>) {
      final allExpenses = state.data;
      
      // Sort all expenses by date descending
      final sortedExpenses = List<ExpenseResponse>.from(allExpenses)
        ..sort((a, b) => b.date.compareTo(a.date));
        
      final filteredExpenses =
          sortedExpenses.where((e) => _isDateInRange(e.date, _currentFilter)).toList();
      final total = filteredExpenses.fold(0.0, (sum, item) => sum + item.amount);

      return RefreshIndicator(
        onRefresh: () async {
          await ref.read(expenseControllerProvider.notifier).loadExpenses();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Filter ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _buildFilterTabs(),
              ),
            ),

            // ── Hero Total ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Spent',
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
                            begin: const Offset(0.0, -0.2),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        'Rs. ${total.toStringAsFixed(2)}',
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

            // ── Subtle "See Insights" nudge card ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _buildInsightsNudge(context, filteredExpenses.length),
              ),
            ),

            // ── Feed ──
            if (filteredExpenses.isEmpty)
              _buildEmptyState(context)
            else
              ..._buildGroupedList(context, filteredExpenses),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildEmptyState(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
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
      ),
    );
  }

  List<Widget> _buildGroupedList(BuildContext context, List<ExpenseResponse> expenses) {
    if (_currentFilter == TimeFilter.today) {
      return [
        _buildSectionHeader(context, 'Today\'s Transactions'),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => ExpenseListTile(
              expense: expenses[index],
              onDelete: () => ref
                  .read(expenseControllerProvider.notifier)
                  .deleteExpense(expenses[index].id),
            ),
            childCount: expenses.length,
          ),
        ),
      ];
    }

    final List<Widget> slivers = [];
    final grouped = <String, Map<String, List<ExpenseResponse>>>{};

    for (final expense in expenses) {
      final nepaliDate = expense.date.toNepaliDateTime();
      final monthKey = NepaliDateFormat('MMMM yyyy').format(nepaliDate);
      final dateKey = NepaliDateFormat('MMMM dd').format(nepaliDate);

      if (_currentFilter == TimeFilter.all) {
        grouped.putIfAbsent(monthKey, () => <String, List<ExpenseResponse>>{});
        grouped[monthKey]!.putIfAbsent(dateKey, () => <ExpenseResponse>[]);
        grouped[monthKey]![dateKey]!.add(expense);
      } else {
        grouped.putIfAbsent('', () => <String, List<ExpenseResponse>>{});
        grouped['']!.putIfAbsent(dateKey, () => <ExpenseResponse>[]);
        grouped['']![dateKey]!.add(expense);
      }
    }

    if (_currentFilter == TimeFilter.all) {
      grouped.forEach((month, dates) {
        // Calculate Monthly Total
        final monthlyTotal = dates.values.fold(0.0, (mSum, dayItems) {
          return mSum + dayItems.fold(0.0, (dSum, item) => dSum + item.amount);
        });

        slivers.add(
          SliverToBoxAdapter(
            child: Card(
              color: AppColors.surfaceWarm,
              elevation: 0,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Month Label Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          month,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Rs. ${monthlyTotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...dates.entries.map((dateEntry) {
                    final date = dateEntry.key;
                    final items = dateEntry.value;
                    final dailyTotal = items.fold(0.0, (sum, item) => sum + item.amount);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Styled Date Row with Daily Total
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
                          child: Row(
                            children: [
                              Text(
                                date,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...items.map((item) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: ExpenseListTile(
                                expense: item,
                                isFlat: true,
                                onDelete: () => ref
                                    .read(expenseControllerProvider.notifier)
                                    .deleteExpense(item.id),
                              ),
                            )),
                        if (dateEntry.key != dates.keys.last)
                          const Divider(height: 1, color: AppColors.border),
                      ],
                    );
                  }).toList(),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      });
    } else {
      grouped.forEach((month, dates) {
        dates.forEach((date, items) {
          slivers.add(_buildSectionHeader(context, date));
          slivers.add(
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => ExpenseListTile(
                  expense: items[index],
                  onDelete: () => ref
                      .read(expenseControllerProvider.notifier)
                      .deleteExpense(items[index].id),
                ),
                childCount: items.length,
              ),
            ),
          );
        });
      });
    }

    return slivers;
  }

  Widget _buildSectionHeader(BuildContext context, String title, {bool isMonth = false}) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, isMonth ? 32 : 16, 16, 8),
        child: Text(
          title,
          style: TextStyle(
            fontSize: isMonth ? 20 : 13,
            fontWeight: isMonth ? FontWeight.w800 : FontWeight.w700,
            color: isMonth ? AppColors.textPrimary : AppColors.textSecondary,
            letterSpacing: isMonth ? -0.5 : 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: SegmentedButton<TimeFilter>(
        segments: const [
          ButtonSegment(value: TimeFilter.today, label: Text('Today')),
          ButtonSegment(value: TimeFilter.week, label: Text('7 Days')),
          ButtonSegment(value: TimeFilter.month, label: Text('Month')),
          ButtonSegment(value: TimeFilter.all, label: Text('All')),
        ],
        selected: {_currentFilter},
        onSelectionChanged: (s) => setState(() => _currentFilter = s.first),
        showSelectedIcon: false,
      ),
    );
  }

  Widget _buildInsightsNudge(BuildContext context, int expenseCount) {
    if (expenseCount == 0) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SpendingInsightsScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.insights_rounded, color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'View spending breakdown',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                  ),
                  Text(
                    'See where your money is going by category',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}
