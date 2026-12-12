import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_action_buttons.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_bar_chart_section.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_category_pie_chart.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_header.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_hero_card.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_smart_insights.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_state_widgets.dart';
import 'package:tikdone_app/features/analytics/views/widgets/analytics_time_range_selector.dart';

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
                const AnalyticsHeader(),
                const SizedBox(height: 20),
                const AnalyticsTimeRangeSelector(),
                const SizedBox(height: 24),
                controller.obx(
                  (state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnalyticsHeroCard(),
                      SizedBox(height: 24),
                      AnalyticsBarChartSection(),
                      SizedBox(height: 24),
                      AnalyticsCategoryPieChart(),
                      SizedBox(height: 24),
                      AnalyticsSmartInsights(),
                      SizedBox(height: 32),
                      AnalyticsActionButtons(),
                    ],
                  ),
                  onLoading: const AnalyticsShimmer(),
                  onError: (error) => AnalyticsErrorState(
                    error: error,
                    onRetry: () => controller.fetchAnalyticsData(),
                  ),
                  onEmpty: const AnalyticsEmptyState(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
