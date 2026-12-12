import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';

class AnalyticsBarChartSection extends GetView<AnalyticsViewModel> {
  const AnalyticsBarChartSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
          ),
        ],
      ),
      child: Obx(() {
        final data = controller.weeklyData;
        final maxVal =
            data.isEmpty ? 5.0 : data.reduce((a, b) => a > b ? a : b);
        final chartMaxY = maxVal < 5 ? 6.0 : maxVal + 2;

        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bar_chart_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'توزیع روزهای هفته',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.appBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    toPersianNumber(
                      'میانگین: ${controller.averageTasksPerDay.value} تسک',
                    ),
                    style: TextStyle(
                      fontSize: 10,
                      color: context.appMutedTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 160,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: chartMaxY,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.primary,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          toPersianNumber('${rod.toY.toInt()} تسک'),
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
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
                          const days = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
                          final idx = value.toInt();
                          if (idx < 0 || idx >= days.length) {
                            return const SizedBox();
                          }
                          final isPeakDay = maxVal > 0 && data[idx] == maxVal;
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              days[idx],
                              style: TextStyle(
                                color:
                                    isPeakDay ? AppColors.primary : Colors.grey,
                                fontWeight: FontWeight.bold,
                                fontSize: isPeakDay ? 14 : 12,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: data.asMap().entries.map((e) {
                    final isPeak = maxVal > 0 && e.value == maxVal;
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value,
                          color: isPeak
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.35),
                          width: 16,
                          borderRadius: BorderRadius.circular(8),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: chartMaxY,
                            color: context.appBackgroundColor,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
