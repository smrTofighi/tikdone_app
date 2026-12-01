import 'package:cupertino_ui/cupertino_ui.dart';

extension SizedBoxExtension on double {
  SizedBox get height => SizedBox(
        height: toDouble(),
      );
  SizedBox get width => SizedBox(
        width: toDouble(),
      );
}