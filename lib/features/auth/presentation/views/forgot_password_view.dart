import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../viewmodels/forgot_password_cubit.dart';
import '../viewmodels/otp_cubit.dart';
import '../widgets/auth_header.dart';
import 'otp_verification_view.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ForgotPasswordCubit>(),
      child: BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
        listener: (context, state) {
          if (state.status == ForgotPasswordStatus.failure &&
              state.errorMessage != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppColors.error,
                ),
              );
          } else if (state.status == ForgotPasswordStatus.otpSent) {
            context.push(
              AppRoutes.otp,
              extra: OtpVerificationArgs(
                flowType: OtpFlowType.forgotPassword,
                identifier: _identifierController.text.trim(),
                subtitle: state.message,
              ),
            );
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: const Text('استعادة كلمة المرور')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 24.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(
                        title: 'نسيت كلمة المرور؟',
                        subtitle:
                            'أدخل بريدك الإلكتروني أو رقم هاتفك وسنرسل لك رمز التحقق لإعادة تعيين كلمة المرور',
                        icon: Icons.lock_reset_rounded,
                      ),
                      SizedBox(height: 28.h),
                      AppTextField(
                        controller: _identifierController,
                        label: 'البريد الإلكتروني أو رقم الهاتف',
                        prefixIcon: Icons.alternate_email_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: AppValidators.phoneOrEmail,
                      ),
                      SizedBox(height: 24.h),
                      AppPrimaryButton(
                        label: 'إرسال رمز الاستعادة',
                        icon: Icons.send_rounded,
                        isLoading: state.status == ForgotPasswordStatus.loading,
                        onPressed: () {
                          if (!_formKey.currentState!.validate()) return;
                          context
                              .read<ForgotPasswordCubit>()
                              .requestOtp(_identifierController.text);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
