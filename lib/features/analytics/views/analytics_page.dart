import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';

import '../view_model/analytics_view_model.dart';

class AnalyticsPage extends GetView<AnalyticsViewModel> {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => controller.fetchAnalyticsData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: 100,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildTimeRangeSelector(context),
                const SizedBox(height: 24),

                // مدیریت وضعیت لودینگ، خطا و نمایش داده‌های واقعی
                controller.obx(
                  (state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeroCard(context),
                      const SizedBox(height: 24),
                      _buildBarChartSection(context),
                      const SizedBox(height: 24),
                      _buildCategoryPieChart(context),
                      const SizedBox(height: 24),
                      _buildSmartInsights(context),
                      const SizedBox(height: 32),
                      _buildActionButtons(),
                    ],
                  ),
                  onLoading: const AnalyticsShimmer(),
                  onError: (error) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60.0),
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            size: 48, color: Colors.redAccent),
                        const SizedBox(height: 12),
                        Text(error ?? 'خطا در دریافت اطلاعات آماری',
                            style: const TextStyle(color: Colors.redAccent)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => controller.fetchAnalyticsData(),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary),
                          child: const Text('تلاش مجدد',
                              style: TextStyle(color: Colors.white)),
                        )
                      ],
                    ),
                  ),
                  onEmpty: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80.0),
                    child: Column(
                      children: [
                        const Text('📊', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text(
                          'هنوز آماری برای نمایش وجود ندارد!',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: context.appTextColor),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'با ساخت و تکمیل اولین تسک‌ها، نمودارهای پیشرفتت اینجا ظاهر میشن.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12, color: context.appMutedTextColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================================
  // ۱. هدر و انتخاب بازه زمانی
  // =====================================
  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('آمار و بهره‌وری',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor)),
            Text('گزارش عملکرد و تکمیل اهداف شما',
                style:
                    TextStyle(fontSize: 12, color: context.appMutedTextColor)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OfflineStatusIcon(compact: true),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                  color: context.appCardColor,
                  borderRadius: BorderRadius.circular(16)),
              child: IconButton(
                icon:
                    const Icon(Icons.refresh_rounded, color: AppColors.primary),
                onPressed: () => controller.fetchAnalyticsData(),
                tooltip: 'به‌روزرسانی آمار',
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildTimeRangeSelector(BuildContext context) {
    final ranges = [
      {'key': 'today', 'title': 'امروز'},
      {'key': 'week', 'title': 'این هفته'},
      {'key': 'month', 'title': 'این ماه'},
      {'key': 'year', 'title': 'کل سال'},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: context.appCardColor, borderRadius: BorderRadius.circular(30)),
      child: Row(
        children: ranges.map((item) {
          return Expanded(
            child: Obx(() {
              final isSelected =
                  controller.activeTimeRange.value == item['key'];
              return InkWell(
                onTap: () => controller.setTimeRange(item['key']!),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(colors: [
                            AppColors.primary,
                            AppColors.primary.withValues(alpha: 0.7)
                          ])
                        : null,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    item['title']!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color:
                          isSelected ? Colors.white : context.appMutedTextColor,
                    ),
                  ),
                ),
              );
            }),
          );
        }).toList(),
      ),
    );
  }

  // =====================================
  // ۲. کارت اصلی پروگرس و استریک
  // =====================================
  Widget _buildHeroCard(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 4))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            left: -40,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.2))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Obx(() => Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16)),
                              child: Row(
                                children: [
                                  const Icon(Icons.trending_up_rounded,
                                      size: 14, color: AppColors.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                      controller.compeletionRate >= 50
                                          ? 'عملکرد فوق‌العاده!'
                                          : 'ادامه بده، عالی پیش میری!',
                                      style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                                toPersianNumber(
                                    '${controller.compeletionRate.toInt()}٪'),
                                style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    color: context.appTextColor)),
                            Text(
                                toPersianNumber(
                                    '${controller.completedTasks.value} تسک از ${controller.totalTasks.value} کل'),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: context.appMutedTextColor)),
                          ],
                        ),

                        // حلقه پروگرس واکنش‌گرا
                        SizedBox(
                          width: 90,
                          height: 90,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                  value: 1.0,
                                  strokeWidth: 8,
                                  color: context.appBackgroundColor),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                    begin: 0,
                                    end: controller.compeletionRate / 100),
                                duration: const Duration(milliseconds: 600),
                                builder: (context, value, _) =>
                                    CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 8,
                                  color: AppColors.primary,
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              const Center(
                                  child: Icon(Icons.verified_rounded,
                                      size: 32, color: AppColors.primary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // نوار آتش استریک
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          context.appBackgroundColor,
                          context.appBackgroundColor.withValues(alpha: 0.5)
                        ]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.15),
                                    shape: BoxShape.circle),
                                child: const Icon(
                                    Icons.local_fire_department_rounded,
                                    color: Colors.red,
                                    size: 20),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      toPersianNumber(
                                          '${controller.currentStreak.value} روز متوالی'),
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: context.appTextColor)),
                                  Text(
                                      controller.currentStreak.value > 0
                                          ? 'عالی، روی دور افتادی! 🔥'
                                          : 'امروز اولین تسک رو تیک بزن!',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: context.appMutedTextColor)),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: context.appCardColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4)
                                ]),
                            child: Text(
                                toPersianNumber(
                                    'سطح ${controller.currentLevel.value}'),
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber)),
                          ),
                        ],
                      ),
                    ),
                  ],
                )),
          ),
        ],
      ),
    );
  }

  // =====================================
  // ۳. نمودار میله‌ای (فعالیت هفتگی)
  // =====================================
  Widget _buildBarChartSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04), blurRadius: 16)
          ]),
      child: Obx(() {
        final data = controller.weeklyData;
        // پیدا کردن بیشترین مقدار برای تنظیم سقف نمودار و تشخیص روز پیک
        double maxVal = data.isEmpty ? 5 : data.reduce((a, b) => a > b ? a : b);
        double chartMaxY = maxVal < 5 ? 6 : maxVal + 2;

        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bar_chart_rounded,
                        color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text('توزیع روزهای هفته',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.appTextColor)),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: context.appBackgroundColor,
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(
                      toPersianNumber(
                          'میانگین: ${controller.averageTasksPerDay.value} تسک'),
                      style: TextStyle(
                          fontSize: 10, color: context.appMutedTextColor)),
                )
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
                        getTitlesWidget: (double value, TitleMeta meta) {
                          const days = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
                          int idx = value.toInt();
                          if (idx < 0 || idx >= days.length)
                            return const SizedBox();

                          bool isPeakDay = maxVal > 0 && data[idx] == maxVal;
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
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: data.asMap().entries.map((e) {
                    bool isPeak = maxVal > 0 && e.value == maxVal;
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
                        )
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

  // =====================================
  // ۴. نمودار دایره‌ای (تفکیک موضوعی)
  // =====================================
  Widget _buildCategoryPieChart(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04), blurRadius: 16)
          ]),
      child: Obx(() {
        final stats = controller.categoryStats;

        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pie_chart_rounded,
                        color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text('تفکیک موضوعی دسته‌ها',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.appTextColor)),
                  ],
                ),
                Text(toPersianNumber('${stats.length} دسته فعال'),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 24),
            if (stats.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32.0),
                child: Text(
                  'در این بازه زمانی تسکی برای نمایش وجود ندارد.',
                  style:
                      TextStyle(fontSize: 12, color: context.appMutedTextColor),
                ),
              )
            else ...[
              SizedBox(
                height: 180,
                child: Stack(
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 60,
                        startDegreeOffset: -90,
                        sections: stats.map((item) {
                          return PieChartSectionData(
                            color: Color(item['color']),
                            value: (item['percent'] as int).toDouble(),
                            title: '',
                            radius: 16,
                          );
                        }).toList(),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(toPersianNumber(controller.totalTasks.value),
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: context.appTextColor)),
                          Text('کل تسک‌های بازه',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: context.appMutedTextColor)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // لیست راهنما (Legends)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.8,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: stats.length,
                itemBuilder: (context, index) {
                  final item = stats[index];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                        color: context.appBackgroundColor,
                        borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                      color: Color(item['color']),
                                      shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(item['title'],
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: context.appTextColor,
                                            fontWeight: FontWeight.bold),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                    Text(toPersianNumber('${item['tasks']} تسک'),
                                        style: TextStyle(
                                            fontSize: 9,
                                            color: context.appMutedTextColor)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(toPersianNumber('${item['percent']}٪'),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(item['color']))),
                      ],
                    ),
                  );
                },
              ),
            ]
          ],
        );
      }),
    );
  }

  // =====================================
  // ۵. بینش‌های هوشمند تیک‌دان
  // =====================================
  Widget _buildSmartInsights(BuildContext context) {
    return Obx(() => Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('بینش‌های هوشمند تیک‌دان',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor)),
                const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 16),
            _buildInsightCard(
                context,
                Icons.workspace_premium_rounded,
                'دسته‌بندی طلایی شما',
                toPersianNumber(
                    'بخش «${controller.bestCategoryName.value}» با ${controller.bestCategoryPercent.value}٪ نرخ تکمیل در صدر قرار دارد.'),
                Colors.purple),
            const SizedBox(height: 12),
            _buildInsightCard(
                context,
                Icons.local_fire_department_rounded,
                'تداوم و نظم روزانه',
                controller.currentStreak.value > 0
                    ? toPersianNumber(
                        'شما ${controller.currentStreak.value} روز متوالی است که تسک‌هایتان را پیش می‌برید.')
                    : 'با تکمیل منظم کارهای روزانه، زنجیره موفقیت خود را بسازید.',
                Colors.amber),
          ],
        ));
  }

  Widget _buildInsightCard(BuildContext context, IconData icon, String title,
      String desc, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)
          ]),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor)),
                const SizedBox(height: 4),
                Text(desc,
                    style: TextStyle(
                        fontSize: 11, color: context.appMutedTextColor)),
              ],
            ),
          )
        ],
      ),
    );
  }

  // =====================================
  // ۶. دکمه‌های اشتراک و خروجی
  // =====================================
  Widget _buildActionButtons() {
    return Column(
      children: [
        InkWell(
          onTap: () {
            Get.snackbar(
              'به‌زودی',
              'قابلیت اشتراک‌گذاری تصویری کارنامه در نسخه بعدی اضافه می‌شود.',
              snackPosition: SnackPosition.BOTTOM,
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                AppColors.primary,
                AppColors.primary.withValues(alpha: 0.7)
              ]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.ios_share_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('اشتراک‌گذاری کارنامه موفقیت',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
