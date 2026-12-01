import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:tikdone_app/features/search/search_task_widget.dart';
import '../../../core/styles/text_styles.dart';
import '../../../core/values/dimens.dart';

class SearchView extends StatelessWidget {
  const SearchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      appBar: AppBar(
        title: Text(
          'جستجو',
          style: AppTextStyles.titleOfAppBar.copyWith(
            color: context.appTextColor,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () {
            Get.back();
          },
          color: context.appTextColor,
          icon: Icon(
            FluentIcons.arrow_left_24_regular,
            size: 22,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'جستجو ماموریت',
                    icon: IconButton(
                      onPressed: () {},
                      icon: Icon(
                        FluentIcons.search_24_regular,
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 6.0,
                ),
                const Divider(
                  color: Colors.grey,
                ),
                const SizedBox(
                  height: 6.0,
                ),
                const Text(
                  'نتایج جستجو',
                  style: TextStyle(color: Colors.grey, fontSize: 12.0),
                ),
                const SizedBox(
                  height: 12.0,
                ),
                SizedBox(
                  width: AppDimens.infinity,
                  child: ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) => const SearchTaskWidget(),
                    separatorBuilder: (context, index) => const Divider(),
                    itemCount: 13,
                    shrinkWrap: true,
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
