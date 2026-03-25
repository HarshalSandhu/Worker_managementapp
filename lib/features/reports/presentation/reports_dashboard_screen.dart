import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../features/tasks/domain/task_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';

class ReportsDashboardScreen extends StatefulWidget {
  const ReportsDashboardScreen({super.key});

  @override
  State<ReportsDashboardScreen> createState() => _ReportsDashboardScreenState();
}

class _ReportsDashboardScreenState extends State<ReportsDashboardScreen> {
  DateTimeRange? _selectedDateRange;
  String? _selectedWorkerId;
  List<TaskModel>? _tasks;
  List<UserModel>? _workers;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final user = authService.currentUserModel;

    String? managerId;
    String? adminId;

    if (user != null) {
      if (user.isManager) {
        managerId = user.uid;
        adminId = user.adminId;
      } else if (user.isAdmin) {
        adminId = user.uid;
      }
    }

    final tasks = await firestoreService.getTasks(adminId: adminId);
    final workers = await firestoreService.getWorkers(adminId: adminId);

    setState(() {
      _tasks = tasks;
      _workers = workers;
      _isLoading = false;
    });
  }

  List<TaskModel> get _filteredTasks {
    if (_tasks == null) return [];

    var tasks = _tasks!;

    if (_selectedWorkerId != null) {
      final selectedWorker = _workers?.firstWhere(
        (w) => w.uid == _selectedWorkerId,
        orElse: () => _workers!.first,
      );
      if (selectedWorker != null) {
        tasks =
            tasks.where((t) => t.workerName == selectedWorker.name).toList();
      }
    }

    if (_selectedDateRange != null) {
      tasks = tasks.where((t) {
        return t.createdAt.isAfter(_selectedDateRange!.start) &&
            t.createdAt
                .isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }

    return tasks;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingWidget(message: 'Loading reports...')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFilters(),
                  const SizedBox(height: 24),
                  _buildOverviewStats(),
                  const SizedBox(height: 32),
                  _buildCharts(),
                  const SizedBox(height: 32),
                  _buildWorkerPerformanceTable(),
                ],
              ),
            ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 500;

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.filter_list, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text('Filters',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (_selectedDateRange != null ||
                          _selectedWorkerId != null)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedDateRange = null;
                              _selectedWorkerId = null;
                            });
                          },
                          icon: const Icon(Icons.clear, size: 18),
                          label: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedWorkerId,
                    decoration: const InputDecoration(
                      labelText: 'Filter by Worker',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Workers')),
                      ...(_workers ?? []).map((w) => DropdownMenuItem(
                            value: w.uid,
                            child:
                                Text(w.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedWorkerId = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _selectDateRange,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date Range',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        _selectedDateRange != null
                            ? '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}'
                            : 'All Time',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Row(
              children: [
                const Icon(Icons.filter_list, color: Colors.grey),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedWorkerId,
                    decoration: const InputDecoration(
                      labelText: 'Filter by Worker',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Workers')),
                      ...(_workers ?? []).map((w) => DropdownMenuItem(
                            value: w.uid,
                            child:
                                Text(w.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedWorkerId = value);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: InkWell(
                    onTap: _selectDateRange,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date Range',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        _selectedDateRange != null
                            ? '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}'
                            : 'All Time',
                        style: const TextStyle(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_selectedDateRange != null || _selectedWorkerId != null)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _selectedDateRange = null;
                        _selectedWorkerId = null;
                      });
                    },
                    tooltip: 'Clear Filters',
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _selectDateRange() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );

    if (result != null) {
      setState(() => _selectedDateRange = result);
    }
  }

  Widget _buildOverviewStats() {
    final tasks = _filteredTasks;
    final completed = tasks.where((t) => t.isCompleted).length;
    final pending = tasks.where((t) => t.isPending).length;
    final inProgress = tasks.where((t) => t.isInProgress).length;
    final overdue = tasks.where((t) => t.isOverdue).length;
    final completionRate =
        tasks.isEmpty ? 0 : (completed / tasks.length * 100).round();

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000
            ? 5
            : constraints.maxWidth > 600
                ? 3
                : 2;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard('Total Tasks', '${tasks.length}', Icons.task_alt,
                AppTheme.primaryColor),
            _buildStatCard('Completed', '$completed', Icons.check_circle,
                AppTheme.successColor),
            _buildStatCard('In Progress', '$inProgress', Icons.pending_actions,
                AppTheme.warningColor),
            _buildStatCard(
                'Pending', '$pending', Icons.hourglass_empty, Colors.orange),
            _buildStatCard('Completion Rate', '$completionRate%',
                Icons.trending_up, Colors.teal),
            _buildStatCard(
                'Overdue', '$overdue', Icons.warning, AppTheme.errorColor),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharts() {
    final tasks = _filteredTasks;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 800) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildStatusPieChart(tasks)),
              const SizedBox(width: 24),
              Expanded(child: _buildPriorityBarChart(tasks)),
            ],
          );
        }
        return Column(
          children: [
            _buildStatusPieChart(tasks),
            const SizedBox(height: 24),
            _buildPriorityBarChart(tasks),
          ],
        );
      },
    );
  }

  Widget _buildStatusPieChart(List<TaskModel> tasks) {
    final completed = tasks.where((t) => t.isCompleted).length;
    final pending = tasks.where((t) => t.isPending).length;
    final inProgress = tasks.where((t) => t.isInProgress).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tasks by Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: tasks.isEmpty
                  ? const Center(child: Text('No data available'))
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 50,
                        sections: [
                          PieChartSectionData(
                            value: completed.toDouble(),
                            title: '$completed',
                            color: AppTheme.successColor,
                            radius: 60,
                            titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          PieChartSectionData(
                            value: inProgress.toDouble(),
                            title: '$inProgress',
                            color: AppTheme.warningColor,
                            radius: 60,
                            titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          PieChartSectionData(
                            value: pending.toDouble(),
                            title: '$pending',
                            color: Colors.orange,
                            radius: 60,
                            titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Completed', AppTheme.successColor),
                const SizedBox(width: 16),
                _buildLegendItem('In Progress', AppTheme.warningColor),
                const SizedBox(width: 16),
                _buildLegendItem('Pending', Colors.orange),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildPriorityBarChart(List<TaskModel> tasks) {
    final highPriority = tasks.where((t) => t.isHighPriority).length;
    final mediumPriority = tasks.where((t) => t.isMediumPriority).length;
    final lowPriority = tasks.where((t) => t.isLowPriority).length;

    final maxValue = [highPriority, mediumPriority, lowPriority]
        .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tasks by Priority',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: tasks.isEmpty
                  ? const Center(child: Text('No data available'))
                  : BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxValue.toDouble() + 2,
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final labels = ['High', 'Medium', 'Low'];
                              return BarTooltipItem(
                                '${labels[groupIndex]}: ${rod.toY.toInt()}',
                                const TextStyle(color: Colors.white),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                const titles = ['High', 'Medium', 'Low'];
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    titles[value.toInt()],
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 30,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  value.toInt().toString(),
                                  style: const TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1,
                          getDrawingHorizontalLine: (value) {
                            return FlLine(
                              color: Colors.grey.shade200,
                              strokeWidth: 1,
                            );
                          },
                        ),
                        barGroups: [
                          BarChartGroupData(
                            x: 0,
                            barRods: [
                              BarChartRodData(
                                toY: highPriority.toDouble(),
                                color: AppTheme.errorColor,
                                width: 40,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4)),
                              ),
                            ],
                          ),
                          BarChartGroupData(
                            x: 1,
                            barRods: [
                              BarChartRodData(
                                toY: mediumPriority.toDouble(),
                                color: AppTheme.warningColor,
                                width: 40,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4)),
                              ),
                            ],
                          ),
                          BarChartGroupData(
                            x: 2,
                            barRods: [
                              BarChartRodData(
                                toY: lowPriority.toDouble(),
                                color: AppTheme.successColor,
                                width: 40,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerPerformanceTable() {
    if (_workers == null || _workers!.isEmpty) {
      return const SizedBox.shrink();
    }

    final firestoreService = context.read<FirestoreService>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Worker Performance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Worker')),
                  DataColumn(label: Text('Total Tasks'), numeric: true),
                  DataColumn(label: Text('Completed'), numeric: true),
                  DataColumn(label: Text('In Progress'), numeric: true),
                  DataColumn(label: Text('Pending'), numeric: true),
                  DataColumn(label: Text('Completion Rate'), numeric: true),
                  DataColumn(label: Text('On-Time Rate'), numeric: true),
                ],
                rows: _workers!.map((worker) {
                  return DataRow(
                    cells: [
                      DataCell(Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor:
                                AppTheme.primaryColor.withValues(alpha: 0.2),
                            child: Text(
                              worker.name.isNotEmpty
                                  ? worker.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(worker.name),
                        ],
                      )),
                      ...List.generate(6, (index) {
                        return DataCell(
                          FutureBuilder<Map<String, dynamic>>(
                            future: firestoreService
                                .getWorkerPerformance(worker.uid),
                            builder: (context, snapshot) {
                              final stats = snapshot.data ?? {};
                              switch (index) {
                                case 0:
                                  return Text('${stats['totalTasks'] ?? 0}');
                                case 1:
                                  return Text('${stats['completed'] ?? 0}');
                                case 2:
                                  return Text('${stats['inProgress'] ?? 0}');
                                case 3:
                                  return Text('${stats['pending'] ?? 0}');
                                case 4:
                                  return Text(
                                      '${stats['completionRate'] ?? 0}%');
                                case 5:
                                  return Text('${stats['onTimeRate'] ?? 0}%');
                                default:
                                  return const Text('-');
                              }
                            },
                          ),
                        );
                      }),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
