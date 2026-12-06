import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';

/// Base Shimmer wrapper that automatically adapts its colors to Light and Dark themes.
class AppShimmer extends StatelessWidget {
  final Widget child;

  const AppShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final baseColor = isDark
        ? const Color(0xFF273449)
        : const Color(0xFFE2E8F0);
    final highlightColor = isDark
        ? const Color(0xFF3B4C66)
        : const Color(0xFFF8FAFC);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: const Duration(milliseconds: 1300),
      child: child,
    );
  }
}

/// Rectangular rounded placeholder used inside shimmer skeletons.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Circular placeholder used inside shimmer skeletons.
class ShimmerCircle extends StatelessWidget {
  final double size;

  const ShimmerCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Shimmer skeleton for circular avatars while network images load.
class AvatarShimmer extends StatelessWidget {
  final double size;

  const AvatarShimmer({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ShimmerCircle(size: size),
    );
  }
}

/// Shimmer skeleton matching the Home page active and completed task sections.
class HomeTasksShimmer extends StatelessWidget {
  const HomeTasksShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppShimmer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  ShimmerBox(width: 4, height: 18, borderRadius: 4),
                  SizedBox(width: 8),
                  ShimmerBox(width: 110, height: 16, borderRadius: 8),
                  SizedBox(width: 8),
                  ShimmerCircle(size: 22),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(4, (index) => const _TaskCardShimmer()),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.appCardColor.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: AppShimmer(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    ShimmerCircle(size: 20),
                    SizedBox(width: 8),
                    ShimmerBox(width: 135, height: 14, borderRadius: 8),
                    SizedBox(width: 8),
                    ShimmerBox(width: 24, height: 18, borderRadius: 10),
                  ],
                ),
                const ShimmerCircle(size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TaskCardShimmer extends StatelessWidget {
  const _TaskCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: AppShimmer(
        child: Row(
          children: [
            const ShimmerBox(width: 24, height: 24, borderRadius: 8),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ShimmerBox(width: 170, height: 14, borderRadius: 8),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      ShimmerBox(width: 64, height: 18, borderRadius: 8),
                      SizedBox(width: 6),
                      ShimmerBox(width: 48, height: 18, borderRadius: 8),
                      SizedBox(width: 6),
                      ShimmerBox(width: 44, height: 14, borderRadius: 6),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer skeleton matching the Home page horizontal top-categories slider.
class HomeCategoriesSliderShimmer extends StatelessWidget {
  const HomeCategoriesSliderShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      clipBehavior: Clip.none,
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        return Container(
          width: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const ShimmerBox(width: 36, height: 36, borderRadius: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBox(width: 78, height: 13, borderRadius: 6),
                    SizedBox(height: 6),
                    ShimmerBox(width: 56, height: 10, borderRadius: 6),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Shimmer skeleton for the Categories summary ribbon.
class CategoriesSummaryShimmer extends StatelessWidget {
  const CategoriesSummaryShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              ShimmerCircle(size: 10),
              SizedBox(width: 8),
              ShimmerBox(width: 96, height: 12, borderRadius: 6),
            ],
          ),
          Row(
            children: const [
              ShimmerCircle(size: 16),
              SizedBox(width: 6),
              ShimmerBox(width: 92, height: 12, borderRadius: 6),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shimmer skeleton matching the CategoriesPage vertical list of CategoryCards.
class CategoriesListShimmer extends StatelessWidget {
  const CategoriesListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShimmerBox(width: 52, height: 52, borderRadius: 16),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          ShimmerBox(width: 130, height: 15, borderRadius: 8),
                          SizedBox(height: 8),
                          ShimmerBox(width: 84, height: 20, borderRadius: 12),
                        ],
                      ),
                    ),
                    const ShimmerCircle(size: 20),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    ShimmerBox(width: 70, height: 11, borderRadius: 6),
                    ShimmerBox(width: 32, height: 12, borderRadius: 6),
                  ],
                ),
                const SizedBox(height: 8),
                const ShimmerBox(height: 6, borderRadius: 10),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Shimmer skeleton matching the CategoryWorkspacePage tasks list.
class CategoryWorkspaceTasksShimmer extends StatelessWidget {
  const CategoryWorkspaceTasksShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        5,
        (index) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: AppShimmer(
            child: Row(
              children: [
                const ShimmerBox(width: 24, height: 24, borderRadius: 8),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBox(width: 180, height: 14, borderRadius: 8),
                      SizedBox(height: 6),
                      ShimmerBox(width: 96, height: 10, borderRadius: 6),
                    ],
                  ),
                ),
                const ShimmerCircle(size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shimmer skeleton matching horizontal category chips in quick-add bottom sheet.
class CategoryChipsShimmer extends StatelessWidget {
  const CategoryChipsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: AppShimmer(
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            return ShimmerBox(
              width: index.isEven ? 96 : 82,
              height: 44,
              borderRadius: 14,
            );
          },
        ),
      ),
    );
  }
}

/// Shimmer skeleton matching the AnalyticsPage cards (hero, bar chart, pie chart, insights).
class AnalyticsShimmer extends StatelessWidget {
  const AnalyticsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero card skeleton
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AppShimmer(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        ShimmerBox(width: 110, height: 22, borderRadius: 12),
                        SizedBox(height: 12),
                        ShimmerBox(width: 82, height: 34, borderRadius: 10),
                        SizedBox(height: 8),
                        ShimmerBox(width: 120, height: 12, borderRadius: 6),
                      ],
                    ),
                    const ShimmerCircle(size: 88),
                  ],
                ),
                const SizedBox(height: 20),
                const ShimmerBox(height: 60, borderRadius: 16),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Bar chart card skeleton
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AppShimmer(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    ShimmerBox(width: 130, height: 16, borderRadius: 8),
                    ShimmerBox(width: 84, height: 22, borderRadius: 12),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 160,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const [
                      ShimmerBox(width: 16, height: 70, borderRadius: 8),
                      ShimmerBox(width: 16, height: 115, borderRadius: 8),
                      ShimmerBox(width: 16, height: 90, borderRadius: 8),
                      ShimmerBox(width: 16, height: 145, borderRadius: 8),
                      ShimmerBox(width: 16, height: 100, borderRadius: 8),
                      ShimmerBox(width: 16, height: 60, borderRadius: 8),
                      ShimmerBox(width: 16, height: 125, borderRadius: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Pie chart card skeleton
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.appCardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AppShimmer(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    ShimmerBox(width: 145, height: 16, borderRadius: 8),
                    ShimmerBox(width: 72, height: 14, borderRadius: 8),
                  ],
                ),
                const SizedBox(height: 24),
                const ShimmerCircle(size: 150),
                const SizedBox(height: 24),
                Row(
                  children: const [
                    Expanded(child: ShimmerBox(height: 52, borderRadius: 16)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 52, borderRadius: 16)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: const [
                    Expanded(child: ShimmerBox(height: 52, borderRadius: 16)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 52, borderRadius: 16)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Insights skeleton
        ...List.generate(
          2,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.appCardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: AppShimmer(
              child: Row(
                children: [
                  const ShimmerBox(width: 48, height: 48, borderRadius: 16),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        ShimmerBox(width: 120, height: 14, borderRadius: 8),
                        SizedBox(height: 8),
                        ShimmerBox(height: 11, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
