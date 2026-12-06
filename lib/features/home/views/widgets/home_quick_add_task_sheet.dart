import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/custom_snackbar.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/values/icons.dart';
import 'package:tikdone_app/core/widgets/loading.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';

/// Bottom sheet opened from HomeEmptyState so users can create a task for today
/// with title, description, category selection, optional due time, alarm/reminder, and priority.
class HomeQuickAddTaskSheet extends StatefulWidget {
  const HomeQuickAddTaskSheet({super.key});

  static Future<void> show(BuildContext context) {
    return Get.bottomSheet(
      const HomeQuickAddTaskSheet(),
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }

  @override
  State<HomeQuickAddTaskSheet> createState() => _HomeQuickAddTaskSheetState();
}

class _HomeQuickAddTaskSheetState extends State<HomeQuickAddTaskSheet> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  String? _selectedCategoryId;
  TimeOfDay? _selectedTime;
  bool _enableAlarm = false;
  String _reminderPreset = 'on_time';
  int _priority = 0;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<CategoriesViewModel>()) {
      final categoriesVM = Get.find<CategoriesViewModel>();
      if (categoriesVM.allCategories.isNotEmpty) {
        _selectedCategoryId = categoriesVM.allCategories.first.id;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Color _resolveAccentColor(List<CategoryModel> categories) {
    if (_selectedCategoryId != null) {
      for (final cat in categories) {
        if (cat.id == _selectedCategoryId) {
          return ThemeHelper.parsePrimaryColor(cat.theme);
        }
      }
    }
    return AppColors.primary;
  }

  TimeOfDay _defaultFutureTimeToday() {
    final now = DateTime.now();
    final candidate = now.add(const Duration(hours: 1));
    if (candidate.day == now.day) {
      return TimeOfDay(hour: candidate.hour, minute: candidate.minute);
    }
    return const TimeOfDay(hour: 23, minute: 55);
  }

  DateTime? _computedAlarmDateTime() {
    if (!_enableAlarm || _selectedTime == null) return null;
    final now = DateTime.now();
    final due = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    if (_reminderPreset == '10m') {
      return due.subtract(const Duration(minutes: 10));
    } else if (_reminderPreset == '30m') {
      return due.subtract(const Duration(minutes: 30));
    }
    return due;
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return toPersianNumber('$h:$m');
  }

  String _formatDateTimeClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return toPersianNumber('$h:$m');
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? _defaultFutureTimeToday(),
      confirmText: 'تایید ساعت',
      cancelText: 'انصراف',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeVM = Get.find<HomeViewModel>();

    // GetModalBottomSheetRoute already wraps the sheet in viewInsets.bottom padding,
    // so we must NOT add MediaQuery.of(context).viewInsets.bottom again here.
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Obx(() {
          final categories = homeVM.availableCategories;
          if (_selectedCategoryId == null && categories.isNotEmpty) {
            _selectedCategoryId = categories.first.id;
          }
          final accentColor = _resolveAccentColor(categories);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _buildHeader(context, accentColor),
                const SizedBox(height: 18),
                _buildInputFields(context, accentColor),
                const SizedBox(height: 18),
                _buildCategorySelector(context, categories, accentColor),
                const SizedBox(height: 18),
                _buildScheduleAndAlarmCard(context, accentColor),
                const SizedBox(height: 18),
                _buildPriorityRow(context),
                const SizedBox(height: 22),
                _buildSubmitButton(context, homeVM, accentColor),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color accentColor) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.add_task_rounded, color: accentColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'افزودن تسک جدید برای امروز',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.appTextColor,
                ),
              ),
              Text(
                'عنوان، دسته‌بندی و زمان یادآور را مشخص کنید',
                style: TextStyle(
                  fontSize: 11,
                  color: context.appMutedTextColor,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.close_rounded, color: context.appMutedTextColor),
        ),
      ],
    );
  }

  Widget _buildInputFields(BuildContext context, Color accentColor) {
    return Column(
      children: [
        TextField(
          controller: _titleController,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: context.appTextColor,
          ),
          cursorColor: accentColor,
          decoration: InputDecoration(
            hintText: 'عنوان کار؛ مثلاً بازبینی قرارداد...',
            hintStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.normal,
              color: context.appMutedTextColor,
            ),
            filled: true,
            fillColor: context.appBackgroundColor,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: accentColor, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descController,
          maxLines: 3,
          minLines: 2,
          style: TextStyle(fontSize: 13, color: context.appTextColor),
          cursorColor: accentColor,
          decoration: InputDecoration(
            hintText: 'توضیحات یا یادداشت (اختیاری)...',
            hintStyle: TextStyle(
              fontSize: 12,
              color: context.appMutedTextColor,
            ),
            filled: true,
            fillColor: context.appBackgroundColor.withValues(alpha: 0.7),
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: accentColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector(
    BuildContext context,
    List<CategoryModel> categories,
    Color accentColor,
  ) {
    if (!Get.isRegistered<CategoriesViewModel>()) {
      return const SizedBox.shrink();
    }

    return GetBuilder<CategoriesViewModel>(
      builder: (catVM) {
        final bool isLoadingCategories = catVM.status.isLoading;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.category_rounded, size: 18, color: accentColor),
                const SizedBox(width: 6),
                Text(
                  'دسته‌بندی',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (isLoadingCategories && categories.isEmpty)
              const CategoryChipsShimmer()
            else if (categories.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.appBackgroundColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'هنوز دسته‌بندی نساخته‌اید. ابتدا یک دسته‌بندی بسازید.',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.appMutedTextColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        Get.back();
                        Get.toNamed(AppPages.createCategory);
                      },
                      child: const Text(
                        'ساخت دسته',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isSelected = _selectedCategoryId == cat.id;
                    final catColor = ThemeHelper.parsePrimaryColor(cat.theme);
                    final catIcon = AppIcons.getIconFromCode(cat.icon);

                    return InkWell(
                      onTap: () => setState(() => _selectedCategoryId = cat.id),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? catColor.withValues(alpha: 0.14)
                              : context.appBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? catColor : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              catIcon,
                              size: 16,
                              color: isSelected
                                  ? catColor
                                  : context.appMutedTextColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat.title,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? catColor
                                    : context.appTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildScheduleAndAlarmCard(BuildContext context, Color accentColor) {
    final alarmTime = _computedAlarmDateTime();
    final bool isAlarmInPast =
        alarmTime != null && !alarmTime.isAfter(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appBackgroundColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'زمان انجام (امروز)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor,
                      ),
                    ),
                    Text(
                      _selectedTime != null
                          ? 'امروز، ساعت ${_formatTime(_selectedTime!)}'
                          : 'امروز (بدون ساعت مشخص)',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.appMutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (_selectedTime != null && !_enableAlarm)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _selectedTime = null),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: context.appMutedTextColor,
                  ),
                ),
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _selectedTime != null ? 'تغییر ساعت' : 'انتخاب ساعت',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(
            height: 1,
            color: context.appMutedTextColor.withValues(alpha: 0.15),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: Colors.amber,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'آلارم و یادآور',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: context.appTextColor,
                    ),
                  ),
                ],
              ),
              Switch(
                value: _enableAlarm,
                activeThumbColor: accentColor,
                onChanged: (val) {
                  setState(() {
                    _enableAlarm = val;
                    if (val && _selectedTime == null) {
                      _selectedTime = _defaultFutureTimeToday();
                    }
                  });
                },
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetChip('on_time', 'در زمان سررسید'),
                        const SizedBox(width: 8),
                        _buildPresetChip('10m', '۱۰ دقیقه قبل'),
                        const SizedBox(width: 8),
                        _buildPresetChip('30m', '۳۰ دقیقه قبل'),
                      ],
                    ),
                  ),
                  if (alarmTime != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          isAlarmInPast
                              ? Icons.warning_amber_rounded
                              : Icons.alarm_on_rounded,
                          size: 14,
                          color: isAlarmInPast
                              ? Colors.redAccent
                              : Colors.amber.shade700,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isAlarmInPast
                                ? 'ساعت آلارم (${_formatDateTimeClock(alarmTime)}) گذشته است؛ ساعت جدیدی انتخاب کنید.'
                                : 'آلارم در ساعت ${_formatDateTimeClock(alarmTime)} امروز فعال می‌شود',
                            style: TextStyle(
                              fontSize: 11,
                              color: isAlarmInPast
                                  ? Colors.redAccent
                                  : context.appMutedTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            crossFadeState: _enableAlarm
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String key, String label) {
    final isSelected = _reminderPreset == key;
    return InkWell(
      onTap: () => setState(() => _reminderPreset = key),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.amber.withValues(alpha: 0.18)
              : context.appCardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.amber.shade700 : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.amber.shade800 : context.appTextColor,
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityRow(BuildContext context) {
    const items = [
      _PriorityOption(
        level: 1,
        title: 'فوری',
        color: Colors.red,
        icon: Icons.keyboard_double_arrow_up_rounded,
      ),
      _PriorityOption(
        level: 2,
        title: 'معمولی',
        color: Colors.blue,
        icon: Icons.drag_handle_rounded,
      ),
      _PriorityOption(
        level: 3,
        title: 'کم‌اهمیت',
        color: Colors.grey,
        icon: Icons.keyboard_double_arrow_down_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.flag_rounded, size: 17, color: Colors.red),
            const SizedBox(width: 6),
            Text(
              'سطح اولویت (اختیاری)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: context.appTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: items.map((item) {
            final isSelected = _priority == item.level;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: item.level != 3 ? 8 : 0),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _priority = isSelected ? 0 : item.level;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? item.color.withValues(alpha: 0.12)
                          : context.appBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? item.color.withValues(alpha: 0.6)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 14,
                          color: isSelected ? item.color : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? item.color
                                : context.appMutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _submitTask(HomeViewModel homeVM) async {
    FocusScope.of(context).unfocus();
    final created = await homeVM.createTodayTask(
      context,
      title: _titleController.text,
      description: _descController.text,
      categoryId: _selectedCategoryId ?? '',
      priority: _priority,
      dueTime: _selectedTime,
      enableAlarm: _enableAlarm,
      reminderPreset: _reminderPreset,
    );

    if (created && mounted) {
      Navigator.of(context).pop();
      final targetCtx = Get.context;
      if (targetCtx != null &&
          targetCtx.mounted &&
          Overlay.maybeOf(targetCtx) != null) {
        CustomSnackbar.showSuccess(
          targetCtx,
          'تسک جدید برای امروز با موفقیت ثبت شد.',
        );
      }
    }
  }

  Widget _buildSubmitButton(
    BuildContext context,
    HomeViewModel homeVM,
    Color accentColor,
  ) {
    final isSubmitting = homeVM.isCreatingQuickTask.value;
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accentColor, accentColor.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isSubmitting ? null : () => _submitTask(homeVM),
          child: Center(
            child: isSubmitting
                ? const Loading(color: Colors.white)
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.task_alt_rounded, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'ثبت و ذخیره تسک',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _PriorityOption {
  final int level;
  final String title;
  final Color color;
  final IconData icon;

  const _PriorityOption({
    required this.level,
    required this.title,
    required this.color,
    required this.icon,
  });
}
