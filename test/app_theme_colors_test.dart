import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';

void main() {
  testWidgets('semantic app colors follow the active brightness',
      (tester) async {
    late Color background;
    late Color card;
    late Color text;
    late Color mutedText;

    Future<void> pumpWithBrightness(Brightness brightness) async {
      await tester.pumpWidget(
        Theme(
          data: ThemeData(
            brightness: brightness,
            scaffoldBackgroundColor: brightness == Brightness.dark
                ? AppColors.backgroundDark
                : AppColors.backgroundLight,
            cardColor: brightness == Brightness.dark
                ? AppColors.cardDark
                : AppColors.cardLight,
          ),
          child: Builder(
            builder: (context) {
              background = context.appBackgroundColor;
              card = context.appCardColor;
              text = context.appTextColor;
              mutedText = context.appMutedTextColor;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    }

    await pumpWithBrightness(Brightness.light);
    expect(background, AppColors.backgroundLight);
    expect(card, AppColors.cardLight);
    expect(text, AppColors.textMainLight);
    expect(mutedText, AppColors.textMutedLight);

    await pumpWithBrightness(Brightness.dark);
    expect(background, AppColors.backgroundDark);
    expect(card, AppColors.cardDark);
    expect(text, AppColors.textMainDark);
    expect(mutedText, AppColors.textMutedDark);
  });
}
