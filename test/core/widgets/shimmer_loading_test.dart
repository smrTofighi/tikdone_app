import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';

void main() {
  Widget wrap(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  testWidgets('shimmer widgets render Shimmer placeholders in light and dark mode',
      (tester) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(
        wrap(
          Column(
            children: const [
              HomeTasksShimmer(),
              SizedBox(height: 110, child: HomeCategoriesSliderShimmer()),
              CategoriesSummaryShimmer(),
              SizedBox(height: 400, child: CategoriesListShimmer()),
              CategoryWorkspaceTasksShimmer(),
              CategoryChipsShimmer(),
              AnalyticsShimmer(),
              AvatarShimmer(size: 64),
            ],
          ),
          brightness: brightness,
        ),
      );
      expect(find.byType(Shimmer), findsWidgets);
    }
  });
}
