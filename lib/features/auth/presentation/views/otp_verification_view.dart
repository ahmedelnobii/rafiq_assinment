import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../viewmodels/auth_session_cubit.dart';
import '../viewmodels/otp_cubit.dart';
import '../widgets/auth_header.dart';
import 'reset_password_view.dart';

class OtpVerificationArgs {
  const OtpVerificationArgs({
    required this.flowType,
    required this.identifier,
    this.subtitle,
  });

  final OtpFlowType flowType;
  final String identifier;
  final String? subtitle;
}

class OtpVerificationView extends StatefulWidget {
  const OtpVerificationView({required this.args, super.key});

  final OtpVerificationArgs args;

  @override
  State<OtpVerificationView> createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<OtpVerificationView> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<OtpCubit>(),
      child: BlocConsumer<OtpCubit, OtpState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status ||
            prev.infoMessage != curr.infoMessage ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.status == OtpStatus.failure && state.errorMessage != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppColors.error,
                ),
              );
            context.read<OtpCubit>().clearMessages();
          } else if (state.infoMessage != null &&
              state.status != OtpStatus.verified) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.infoMessage!),
                  backgroundColor: AppColors.primary,
                ),
              );
            context.read<OtpCubit>().clearMessages();
          } else if (state.status == OtpStatus.verified) {
            if (widget.args.flowType == OtpFlowType.register &&
                state.authResponse != null) {
              context
                  .read<AuthSessionCubit>()
                  .setAuthenticated(state.authResponse!.user);
            } else if (widget.args.flowType == OtpFlowType.forgotPassword &&
                state.resetToken != null) {
              context.pushReplacement(
                AppRoutes.resetPassword,
                extra: ResetPasswordArgs(
                  resetToken: state.resetToken!,
                  phoneOrEmail: widget.args.identifier,
                ),
              );
            }
          }
        },
        builder: (context, state) {
          final isLoading = state.status == OtpStatus.verifying;
          return Scaffold(
            appBar: AppBar(title: const Text('التحقق من الرمز')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 24.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthHeader(
                        title: 'أدخل رمز التحقق (OTP)',
                        subtitle: widget.args.subtitle ??
                            'تم إرسال رمز التحقق المكون من 6 أرقام إلى ${widget.args.identifier}',
                        icon: Icons.mark_email_read_outlined,
                      ),
                      SizedBox(height: 28.h),
                      AppTextField(
                        controller: _otpController,
                        label: 'رمز التحقق',
                        hint: '123456',
                        prefixIcon: Icons.pin_outlined,
                        keyboardType: TextInputType.number,
                        validator: AppValidators.otp,
                      ),
                      SizedBox(height: 24.h),
                      AppPrimaryButton(
                        label: 'تأكيد الرمز',
                        icon: Icons.check_circle_outline_rounded,
                        isLoading: isLoading,
                        onPressed: () {
                          if (!_formKey.currentState!.validate()) return;
                          context.read<OtpCubit>().verify(
                                flowType: widget.args.flowType,
                                identifier: widget.args.identifier,
                                otp: _otpController.text,
                              );
                        },
                      ),
                      SizedBox(height: 18.h),
                      Center(
                        child: TextButton(
                          onPressed: state.canResend
                              ? () => context.read<OtpCubit>().resend(
                                    flowType: widget.args.flowType,
                                    identifier: widget.args.identifier,
                                  )
                              : null,
                          child: Text(
                            state.secondsRemaining > 0
                                ? 'إعادة إرسال الرمز بعد ${state.secondsRemaining} ثانية'
                                : 'إعادة إرسال رمز التحقق',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: state.canResend
                                  ? AppColors.primary
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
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
