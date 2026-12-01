import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';

/// Shared section header with a colored vertical accent bar and optional badge/trailing widget.
class HomeSectionHeader extends StatelessWidget {
  final String title;
  final Color accentColor;
  final Widget? badge;
  final Widget? trailing;

  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.accentColor,
    this.badge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.appTextColor,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              badge!,
            ],
          ],
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
