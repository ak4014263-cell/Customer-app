import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/controllers/forgot_password_controller.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/themes/round_button_fill.dart';
import 'package:customer/themes/text_field_widget.dart';
import 'package:customer/utils/dark_theme_provider.dart';
import 'package:customer/widget/translated_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    final iconColor = ColorFilter.mode(themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600, BlendMode.srcIn);
    return GetX(
        init: ForgotPasswordController(),
        builder: (controller) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    "Forgot Password",
                    style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontSize: 22, fontFamily: AppThemeData.semiBold),
                  ),
                  TranslatedText(
                    controller.otpSent.value
                        ? "Enter the 6-digit code we e-mailed you and choose a new password."
                        : "No worries!! We will e-mail you a code to reset your password",
                    style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500, fontSize: 16, fontFamily: AppThemeData.regular),
                  ),
                  const SizedBox(height: 32),
                  TextFieldWidget(
                    title: 'Email Address',
                    controller: controller.emailEditingController.value,
                    hintText: 'Enter email address',
                    enable: !controller.otpSent.value,
                    prefix: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.asset("assets/icons/ic_mail.svg", colorFilter: iconColor),
                    ),
                  ),
                  if (controller.otpSent.value) ...[
                    TextFieldWidget(
                      title: 'Reset code',
                      controller: controller.otpEditingController.value,
                      hintText: 'Enter 6-digit code',
                      textInputType: TextInputType.number,
                    ),
                    TextFieldWidget(
                      title: 'New Password',
                      controller: controller.newPasswordEditingController.value,
                      hintText: 'Enter new password',
                      obscureText: controller.passwordVisible.value,
                      prefix: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset("assets/icons/ic_lock.svg", colorFilter: iconColor),
                      ),
                      suffix: Padding(
                        padding: const EdgeInsets.all(12),
                        child: InkWell(
                          onTap: () => controller.passwordVisible.value = !controller.passwordVisible.value,
                          child: SvgPicture.asset(
                            controller.passwordVisible.value ? "assets/icons/ic_password_show.svg" : "assets/icons/ic_password_close.svg",
                            colorFilter: iconColor,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: controller.forgotPassword,
                        child: TranslatedText("Resend code", style: TextStyle(color: AppThemeData.primary300, fontFamily: AppThemeData.medium)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  RoundedButtonFill(
                    title: controller.otpSent.value ? "Reset Password" : "Send reset code",
                    color: AppThemeData.primary300,
                    textColor: AppThemeData.grey50,
                    onPress: () async {
                      if (controller.otpSent.value) {
                        controller.resetPassword();
                      } else if (controller.emailEditingController.value.text.trim().isEmpty) {
                        ShowToastDialog.showToast("Please enter a valid email.");
                      } else {
                        controller.forgotPassword();
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        });
  }
}