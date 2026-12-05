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
import '../widgets/auth_header.dart';

class ResetPasswordArgs {
  const ResetPasswordArgs({
    required this.resetToken,
    required this.phoneOrEmail,
  });

  final String resetToken;
  final String phoneOrEmail;
}

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({required this.args, super.key});

  final ResetPasswordArgs args;

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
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
          } else if (state.status == ForgotPasswordStatus.passwordReset) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content:
                      Text(state.message ?? 'تم تغيير كلمة المرور بنجاح'),
                  backgroundColor: AppColors.primary,
                ),
              );
            context.go(AppRoutes.login);
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: const Text('كلمة المرور الجديدة')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 24.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(
                        title: 'تعيين كلمة مرور جديدة',
                        subtitle:
                            'اختر كلمة مرور قوية مكونة من 6 أحرف على الأقل',
                        icon: Icons.password_rounded,
                      ),
                      SizedBox(height: 28.h),
                      AppTextField(
                        controller: _passwordController,
                        label: 'كلمة المرور الجديدة',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscure,
                        validator: AppValidators.password,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20.sp,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      SizedBox(height: 16.h),
                      AppTextField(
                        controller: _confirmController,
                        label: 'تأكيد كلمة المرور',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscure,
                        validator: (v) => AppValidators.confirmPassword(
                          v,
                          _passwordController.text,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      AppPrimaryButton(
                        label: 'حفظ كلمة المرور',
                        icon: Icons.check_rounded,
                        isLoading: state.status == ForgotPasswordStatus.loading,
                        onPressed: () {
                          if (!_formKey.currentState!.validate()) return;
                          context.read<ForgotPasswordCubit>().resetPassword(
                                resetToken: widget.args.resetToken,
                                phoneOrEmail: widget.args.phoneOrEmail,
                                newPassword: _passwordController.text,
                                confirmPassword: _confirmController.text,
                              );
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
