import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/extensions.dart';
import '../utils/constants.dart';

// ---------------------------------------------------------------------------
// Data models used exclusively within the reports screen
// ---------------------------------------------------------------------------

class _CategorySpending {
  final String name;
  final double amount;
  final double percentage;
  final Color color;
  final IconData icon;

  const _CategorySpending({
    required this.name,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.icon,
  });
}

class _DailyAmount {
  final DateTime date;
  final double income;
  final double expense;

  const _DailyAmount({
    required this.date,
    required this.income,
    required this.expense,
  });
}

enum _ReportPeriod { daily, weekly, monthly }

// ---------------------------------------------------------------------------
// ReportsScreen
// ---------------------------------------------------------------------------

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  _ReportPeriod _selectedPeriod = _ReportPeriod.monthly;
  DateTime _currentDate = DateTime.now();

  // Computed data
  List<Transaction> _periodTransactions = [];
  List<_CategorySpending> _categoryData = [];
  List<_DailyAmount> _dailyAmounts = [];
  double _totalIncome = 0;
  double _totalExpense = 0;
  double _prevTotalIncome = 0;
  double _prevTotalExpense = 0;
  int _touchedPieIndex = -1;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 2);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _selectedPeriod = _ReportPeriod.values[_tabController.index];
    });
    _loadData();
  }

  // ---- Period helpers ----

  DateTime get _periodStart {
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        return _currentDate.startOfDay;
      case _ReportPeriod.weekly:
        return _currentDate.startOfWeek;
      case _ReportPeriod.monthly:
        return _currentDate.startOfMonth;
    }
  }

  DateTime get _periodEnd {
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        return _currentDate.endOfDay;
      case _ReportPeriod.weekly:
        return _currentDate.endOfWeek;
      case _ReportPeriod.monthly:
        return _currentDate.endOfMonth;
    }
  }

  DateTime get _prevPeriodStart {
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        return _currentDate.subtract(const Duration(days: 1)).startOfDay;
      case _ReportPeriod.weekly:
        return _currentDate
            .subtract(const Duration(days: 7))
            .startOfWeek;
      case _ReportPeriod.monthly:
        final prev = DateTime(_currentDate.year, _currentDate.month - 1, 1);
        return prev.startOfMonth;
    }
  }

  DateTime get _prevPeriodEnd {
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        return _currentDate.subtract(const Duration(days: 1)).endOfDay;
      case _ReportPeriod.weekly:
        return _currentDate
            .subtract(const Duration(days: 7))
            .endOfWeek;
      case _ReportPeriod.monthly:
        final prev = DateTime(_currentDate.year, _currentDate.month - 1, 1);
        return prev.endOfMonth;
    }
  }

  String get _periodLabel {
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        return Formatters.dateWithDay(_currentDate);
      case _ReportPeriod.weekly:
        return '${Formatters.dateShort(_periodStart)} - ${Formatters.dateShort(_periodEnd)}';
      case _ReportPeriod.monthly:
        return Formatters.monthYear(_currentDate);
    }
  }

  void _previousPeriod() {
    setState(() {
      switch (_selectedPeriod) {
        case _ReportPeriod.daily:
          _currentDate = _currentDate.subtract(const Duration(days: 1));
          break;
        case _ReportPeriod.weekly:
          _currentDate = _currentDate.subtract(const Duration(days: 7));
          break;
        case _ReportPeriod.monthly:
          _currentDate = DateTime(_currentDate.year, _currentDate.month - 1, 1);
          break;
      }
    });
    _loadData();
  }

  void _nextPeriod() {
    final now = DateTime.now();
    DateTime nextDate;
    switch (_selectedPeriod) {
      case _ReportPeriod.daily:
        nextDate = _currentDate.add(const Duration(days: 1));
        break;
      case _ReportPeriod.weekly:
        nextDate = _currentDate.add(const Duration(days: 7));
        break;
      case _ReportPeriod.monthly:
        nextDate = DateTime(_currentDate.year, _currentDate.month + 1, 1);
        break;
    }
    if (nextDate.isAfter(now.add(const Duration(days: 1)))) return;
    setState(() {
      _currentDate = nextDate;
    });
    _loadData();
  }

  // ---- Data loading & computation ----

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final provider = context.read<TransactionProvider>();
    final allTransactions = provider.allTransactions;

    // Filter transactions for the current period
    _periodTransactions = allTransactions.where((t) {
      return !t.date.isBefore(_periodStart) && !t.date.isAfter(_periodEnd);
    }).toList();

    // Previous period transactions for percentage change
    final prevTransactions = allTransactions.where((t) {
      return !t.date.isBefore(_prevPeriodStart) &&
          !t.date.isAfter(_prevPeriodEnd);
    }).toList();

    // Totals
    _totalIncome = _periodTransactions
        .where((t) => t.type == TransactionType.credit)
        .fold(0.0, (sum, t) => sum + t.amount);
    _totalExpense = _periodTransactions
        .where((t) => t.type == TransactionType.debit)
        .fold(0.0, (sum, t) => sum + t.amount);

    _prevTotalIncome = prevTransactions
        .where((t) => t.type == TransactionType.credit)
        .fold(0.0, (sum, t) => sum + t.amount);
    _prevTotalExpense = prevTransactions
        .where((t) => t.type == TransactionType.debit)
        .fold(0.0, (sum, t) => sum + t.amount);

    // Category spending (expenses only)
    final catMap = <String, double>{};
    for (final t
        in _periodTransactions.where((t) => t.type == TransactionType.debit)) {
      catMap[t.category] = (catMap[t.category] ?? 0) + t.amount;
    }
    final sortedEntries = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _categoryData = sortedEntries.map((e) {
      final cat = AppConstants.getCategoryData(e.key);
      return _CategorySpending(
        name: e.key,
        amount: e.value,
        percentage: _totalExpense > 0 ? (e.value / _totalExpense) * 100 : 0,
        color: cat.color,
        icon: cat.icon,
      );
    }).toList();

    // Daily amounts for line & bar charts
    _dailyAmounts = _buildDailyAmounts();

    // Simulate a brief loading delay for smooth animations
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  List<_DailyAmount> _buildDailyAmounts() {
    final days = <_DailyAmount>[];
    DateTime cursor = _periodStart;
    while (!cursor.isAfter(_periodEnd)) {
      final dayStart = cursor.startOfDay;
      final dayEnd = cursor.endOfDay;
      final dayTxns = _periodTransactions.where(
        (t) => !t.date.isBefore(dayStart) && !t.date.isAfter(dayEnd),
      );
      days.add(_DailyAmount(
        date: cursor,
        income: dayTxns
            .where((t) => t.type == TransactionType.credit)
            .fold(0.0, (s, t) => s + t.amount),
        expense: dayTxns
            .where((t) => t.type == TransactionType.debit)
            .fold(0.0, (s, t) => s + t.amount),
      ));
      cursor = cursor.add(const Duration(days: 1));
    }
    return days;
  }

  double _percentageChange(double current, double previous) {
    if (previous == 0) return current > 0 ? 100 : 0;
    return ((current - previous) / previous) * 100;
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = context.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _buildTabBar(colors, isDark),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    _buildPeriodSelector(colors, isDark),
                    const SizedBox(height: 8),
                    _buildSummaryCards(isDark)
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.05, end: 0),
                    const SizedBox(height: 8),
                    if (_periodTransactions.isEmpty)
                      _buildEmptyState(isDark)
                    else ...[
                      _buildSpendingByCategory(colors, isDark)
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 100.ms)
                          .slideY(begin: 0.05, end: 0),
                      const SizedBox(height: 8),
                      _buildSpendingTrend(colors, isDark)
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 200.ms)
                          .slideY(begin: 0.05, end: 0),
                      const SizedBox(height: 8),
                      _buildIncomeVsExpense(colors, isDark)
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 300.ms)
                          .slideY(begin: 0.05, end: 0),
                      const SizedBox(height: 8),
                      _buildTopCategories(colors, isDark)
                          .animate()
                          .fadeIn(duration: 500.ms, delay: 400.ms)
                          .slideY(begin: 0.05, end: 0),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  // ---- Tab bar ----

  Widget _buildTabBar(ColorScheme colors, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor:
            isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: 'Daily'),
          Tab(text: 'Weekly'),
          Tab(text: 'Monthly'),
        ],
      ),
    );
  }

  // ---- Period selector ----

  Widget _buildPeriodSelector(ColorScheme colors, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _periodArrowButton(
            icon: Icons.chevron_left_rounded,
            onTap: _previousPeriod,
            isDark: isDark,
          ),
          Expanded(
            child: Text(
              _periodLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppTheme.textPrimaryDark
                    : AppTheme.textPrimaryLight,
              ),
            ),
          ),
          _periodArrowButton(
            icon: Icons.chevron_right_rounded,
            onTap: _nextPeriod,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _periodArrowButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Material(
      color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 22,
            color: isDark
                ? AppTheme.textPrimaryDark
                : AppTheme.textPrimaryLight,
          ),
        ),
      ),
    );
  }

  // ---- Summary cards ----

  Widget _buildSummaryCards(bool isDark) {
    final incomeChange = _percentageChange(_totalIncome, _prevTotalIncome);
    final expenseChange = _percentageChange(_totalExpense, _prevTotalExpense);
    final netSavings = _totalIncome - _totalExpense;
    final prevNetSavings = _prevTotalIncome - _prevTotalExpense;
    final savingsChange = _percentageChange(netSavings, prevNetSavings);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              title: 'Income',
              amount: _totalIncome,
              change: incomeChange,
              color: AppTheme.accentGreen,
              icon: Icons.arrow_downward_rounded,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCard(
              title: 'Expense',
              amount: _totalExpense,
              change: expenseChange,
              color: AppTheme.accentRed,
              icon: Icons.arrow_upward_rounded,
              invertChange: true,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCard(
              title: 'Savings',
              amount: netSavings,
              change: savingsChange,
              color: AppTheme.secondaryColor,
              icon: Icons.savings_rounded,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Empty state ----

  Widget _buildEmptyState(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Column(
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 80,
            color: isDark
                ? AppTheme.textSecondaryDark.withValues(alpha: 0.4)
                : AppTheme.textSecondaryLight.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          Text(
            'No transactions found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppTheme.textPrimaryDark
                  : AppTheme.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add some transactions to see detailed reports and analytics for this period.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark
                  ? AppTheme.textSecondaryDark
                  : AppTheme.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Spending by category (Pie/Donut chart) ----

  Widget _buildSpendingByCategory(ColorScheme colors, bool isDark) {
    if (_categoryData.isEmpty) return const SizedBox.shrink();

    return _ChartCard(
      isDark: isDark,
      title: 'Spending by Category',
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    pieTouchData: PieTouchData(
                      touchCallback: (event, pieTouchResponse) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              pieTouchResponse == null ||
                              pieTouchResponse.touchedSection == null) {
                            _touchedPieIndex = -1;
                            return;
                          }
                          _touchedPieIndex = pieTouchResponse
                              .touchedSection!.touchedSectionIndex;
                        });
                      },
                    ),
                    borderData: FlBorderData(show: false),
                    sectionsSpace: 3,
                    centerSpaceRadius: 60,
                    sections: _buildPieSections(),
                  ),
                  duration: const Duration(milliseconds: 400),
                ),
                // Center label
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.textSecondaryDark
                            : AppTheme.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.compactCurrency(_totalExpense),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildPieLegend(isDark),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections() {
    return List.generate(_categoryData.length, (i) {
      final cat = _categoryData[i];
      final isTouched = i == _touchedPieIndex;
      final double radius = isTouched ? 32 : 24;
      final double fontSize = isTouched ? 13 : 11;

      return PieChartSectionData(
        color: cat.color,
        value: cat.amount,
        title: '${cat.percentage.toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          shadows: const [Shadow(blurRadius: 4, color: Colors.black45)],
        ),
        titlePositionPercentageOffset: 0.6,
        badgePositionPercentageOffset: 1.1,
      );
    });
  }

  Widget _buildPieLegend(bool isDark) {
    final displayItems =
        _categoryData.length > 6 ? _categoryData.sublist(0, 6) : _categoryData;
    final hasMore = _categoryData.length > 6;

    return Wrap(
      spacing: 16,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        ...displayItems.map((cat) => _LegendItem(
              color: cat.color,
              label: cat.name,
              isDark: isDark,
            )),
        if (hasMore)
          _LegendItem(
            color: Colors.grey,
            label: '+${_categoryData.length - 6} more',
            isDark: isDark,
          ),
      ],
    );
  }

  // ---- Spending trend (Line chart) ----

  Widget _buildSpendingTrend(ColorScheme colors, bool isDark) {
    if (_dailyAmounts.isEmpty) return const SizedBox.shrink();

    final expenseSpots = <FlSpot>[];
    double maxY = 0;
    for (int i = 0; i < _dailyAmounts.length; i++) {
      final val = _dailyAmounts[i].expense;
      expenseSpots.add(FlSpot(i.toDouble(), val));
      if (val > maxY) maxY = val;
    }
    // Add a 20% headroom
    maxY = maxY > 0 ? maxY * 1.2 : 100;

    return _ChartCard(
      isDark: isDark,
      title: 'Spending Trend',
      child: SizedBox(
        height: 220,
        child: Padding(
          padding: const EdgeInsets.only(right: 8, top: 8),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.06),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          Formatters.compactCurrency(value),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark
                                ? AppTheme.textSecondaryDark
                                : AppTheme.textSecondaryLight,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: _bottomTitleInterval,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= _dailyAmounts.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          Formatters.dayMonth(_dailyAmounts[idx].date),
                          style: TextStyle(
                            fontSize: 9,
                            color: isDark
                                ? AppTheme.textSecondaryDark
                                : AppTheme.textSecondaryLight,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (_dailyAmounts.length - 1).toDouble().clamp(0, double.infinity),
              minY: 0,
              maxY: maxY,
              lineTouchData: LineTouchData(
                handleBuiltInTouches: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) =>
                      isDark ? AppTheme.cardDark : AppTheme.cardLight,
                  tooltipRoundedRadius: 12,
                  getTooltipItems: (spots) => spots.map((spot) {
                    return LineTooltipItem(
                      Formatters.currency(spot.y),
                      TextStyle(
                        color: AppTheme.accentRed,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: expenseSpots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  preventCurveOverShooting: true,
                  color: AppTheme.accentRed,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: _dailyAmounts.length <= 7,
                    getDotPainter: (spot, percent, barData, index) =>
                        FlDotCirclePainter(
                      radius: 4,
                      color: AppTheme.accentRed,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.accentRed.withValues(alpha: 0.25),
                        AppTheme.accentRed.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          ),
        ),
      ),
    );
  }

  double get _bottomTitleInterval {
    final count = _dailyAmounts.length;
    if (count <= 7) return 1;
    if (count <= 14) return 2;
    return (count / 6).ceilToDouble();
  }

  // ---- Income vs Expense (Bar chart) ----

  Widget _buildIncomeVsExpense(ColorScheme colors, bool isDark) {
    if (_dailyAmounts.isEmpty) return const SizedBox.shrink();

    // Group data for bar chart - if too many days, aggregate into buckets
    final barData = _aggregateBarData();
    double maxY = 0;
    for (final d in barData) {
      if (d.income > maxY) maxY = d.income;
      if (d.expense > maxY) maxY = d.expense;
    }
    maxY = maxY > 0 ? maxY * 1.2 : 100;

    return _ChartCard(
      isDark: isDark,
      title: 'Income vs Expense',
      child: Column(
        children: [
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendItem(
                color: AppTheme.accentGreen,
                label: 'Income',
                isDark: isDark,
              ),
              const SizedBox(width: 24),
              _LegendItem(
                color: AppTheme.accentRed,
                label: 'Expense',
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Padding(
              padding: const EdgeInsets.only(right: 8, top: 8),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) =>
                          isDark ? AppTheme.cardDark : AppTheme.cardLight,
                      tooltipRoundedRadius: 12,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final label = rodIndex == 0 ? 'Income' : 'Expense';
                        final color = rodIndex == 0
                            ? AppTheme.accentGreen
                            : AppTheme.accentRed;
                        return BarTooltipItem(
                          '$label\n${Formatters.currency(rod.toY)}',
                          TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        interval: maxY / 4,
                        getTitlesWidget: (value, meta) {
                          if (value == meta.max) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              Formatters.compactCurrency(value),
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark
                                    ? AppTheme.textSecondaryDark
                                    : AppTheme.textSecondaryLight,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= barData.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              Formatters.dayMonth(barData[idx].date),
                              style: TextStyle(
                                fontSize: 9,
                                color: isDark
                                    ? AppTheme.textSecondaryDark
                                    : AppTheme.textSecondaryLight,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.06),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(barData.length, (i) {
                    return BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: barData[i].income,
                          color: AppTheme.accentGreen,
                          width: barData.length > 14 ? 6 : 10,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                        BarChartRodData(
                          toY: barData[i].expense,
                          color: AppTheme.accentRed,
                          width: barData.length > 14 ? 6 : 10,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }),
                ),
                duration: const Duration(milliseconds: 400),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Aggregate daily amounts into fewer buckets when the period has many days
  /// to keep the bar chart readable.
  List<_DailyAmount> _aggregateBarData() {
    if (_dailyAmounts.length <= 10) return _dailyAmounts;

    final bucketSize = (_dailyAmounts.length / 8).ceil();
    final buckets = <_DailyAmount>[];
    for (int i = 0; i < _dailyAmounts.length; i += bucketSize) {
      final slice = _dailyAmounts.sublist(
          i,
          (i + bucketSize) > _dailyAmounts.length
              ? _dailyAmounts.length
              : i + bucketSize);
      double income = 0, expense = 0;
      for (final d in slice) {
        income += d.income;
        expense += d.expense;
      }
      buckets.add(_DailyAmount(
        date: slice.first.date,
        income: income,
        expense: expense,
      ));
    }
    return buckets;
  }

  // ---- Top spending categories (horizontal bar list) ----

  Widget _buildTopCategories(ColorScheme colors, bool isDark) {
    if (_categoryData.isEmpty) return const SizedBox.shrink();

    final topCategories =
        _categoryData.length > 8 ? _categoryData.sublist(0, 8) : _categoryData;

    return _ChartCard(
      isDark: isDark,
      title: 'Top Spending Categories',
      child: Column(
        children: List.generate(topCategories.length, (i) {
          final cat = topCategories[i];
          return Padding(
            padding: EdgeInsets.only(
              bottom: i < topCategories.length - 1 ? 14 : 0,
            ),
            child: _CategoryBarItem(
              category: cat,
              maxAmount: topCategories.first.amount,
              isDark: isDark,
              index: i,
            ),
          );
        }),
      ),
    );
  }
}

// ===========================================================================
// Private helper widgets
// ===========================================================================

/// A single summary card showing a financial metric with change indicator.
class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final double change;
  final Color color;
  final IconData icon;
  final bool invertChange;
  final bool isDark;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.change,
    required this.color,
    required this.icon,
    this.invertChange = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // For expenses, a positive change is bad (inverted)
    final isPositive = invertChange ? change < 0 : change > 0;
    final changeColor = change == 0
        ? (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight)
        : (isPositive ? AppTheme.accentGreen : AppTheme.accentRed);
    final changeIcon = change == 0
        ? Icons.remove_rounded
        : (isPositive
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const Spacer(),
              Icon(changeIcon, size: 12, color: changeColor),
              const SizedBox(width: 2),
              Text(
                '${change.abs().toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: changeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? AppTheme.textSecondaryDark
                  : AppTheme.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Formatters.compactCurrency(amount.abs()),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppTheme.textPrimaryDark
                    : AppTheme.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wrapper card used for each chart section.
class _ChartCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final Widget child;

  const _ChartCard({
    required this.isDark,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppTheme.textPrimaryDark
                  : AppTheme.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

/// A small colored dot + label used in chart legends.
class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDark;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppTheme.textSecondaryDark
                : AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }
}

/// A single row in the Top Spending Categories list with a horizontal bar.
class _CategoryBarItem extends StatelessWidget {
  final _CategorySpending category;
  final double maxAmount;
  final bool isDark;
  final int index;

  const _CategoryBarItem({
    required this.category,
    required this.maxAmount,
    required this.isDark,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = maxAmount > 0 ? category.amount / maxAmount : 0.0;

    return Row(
      children: [
        // Icon
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(category.icon, size: 18, color: category.color),
        ),
        const SizedBox(width: 12),
        // Name + bar
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      category.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.textPrimaryLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Formatters.compactCurrency(category.amount),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimaryDark
                          : AppTheme.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Stack(
                children: [
                  // Background
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  // Fill
                  AnimatedFractionallySizedBox(
                    duration: Duration(milliseconds: 600 + index * 100),
                    curve: Curves.easeOutCubic,
                    widthFactor: fraction.clamp(0.0, 1.0),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            category.color,
                            category.color.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Percentage label
        SizedBox(
          width: 42,
          child: Text(
            '${category.percentage.toStringAsFixed(1)}%',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: category.color,
            ),
          ),
        ),
      ],
    );
  }
}

/// [AnimatedFractionallySizedBox] animates the [widthFactor] change over time.
class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;
  final AlignmentGeometry alignment;
  final Widget child;

  const AnimatedFractionallySizedBox({
    super.key,
    required this.widthFactor,
    required this.alignment,
    required this.child,
    required super.duration,
    super.curve,
  });

  @override
  AnimatedWidgetBaseState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor = visitor(
      _widthFactor,
      widget.widthFactor,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: _widthFactor?.evaluate(animation) ?? widget.widthFactor,
      alignment: widget.alignment,
      child: widget.child,
    );
  }
}
