import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';
import 'package:tikdone_app/features/auth/views/widgets/amient_glows.dart';
import 'package:tikdone_app/features/auth/views/widgets/auth_card.dart';
import 'package:tikdone_app/features/auth/views/widgets/auth_header.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      body: Stack(
        children: [
          const AmbientGlows(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                children: [
                  const Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: OfflineStatusIcon(
                      offlineMessage:
                          'اتصال اینترنت برقرار نیست. برای ورود یا ثبت‌نام لطفاً به اینترنت متصل شوید.',
                    ),
                  ),
                  AuthHeader(),
                  const SizedBox(height: 32),
                  AuthCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

