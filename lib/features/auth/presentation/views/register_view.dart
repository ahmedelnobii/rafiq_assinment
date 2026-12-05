import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../data/models/auth_request_models.dart';
import '../viewmodels/otp_cubit.dart';
import '../viewmodels/register_cubit.dart';
import '../widgets/auth_header.dart';
import 'otp_verification_view.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _locationController = TextEditingController(text: 'صنعاء');
  final _dobController = TextEditingController(text: '1995-01-01');
  final _nationalityController = TextEditingController(text: 'يمني');

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _locationController.dispose();
    _dobController.dispose();
    _nationalityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1998, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 12, now.month, now.day),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      _dobController.text = '$y-$m-$d';
    }
  }

  void _submit(BuildContext context, RegisterState state) {
    if (!_formKey.currentState!.validate()) return;
    context.read<RegisterCubit>().register(
          RegisterRequestModel(
            fullName: _nameController.text,
            phoneNumber: _phoneController.text,
            email: _emailController.text,
            password: _passwordController.text,
            location: _locationController.text,
            gender: state.gender,
            dateOfBirth: _dobController.text,
            nationality: _nationalityController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RegisterCubit>(),
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.status == RegisterStatus.failure &&
              state.errorMessage != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppColors.error,
                ),
              );
            context.read<RegisterCubit>().resetStatus();
          } else if (state.status == RegisterStatus.otpSent &&
              state.otpResponse != null) {
            final otpResponse = state.otpResponse!;
            context.read<RegisterCubit>().resetStatus();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(otpResponse.message),
                  backgroundColor: AppColors.primary,
                ),
              );
            context.push(
              AppRoutes.otp,
              extra: OtpVerificationArgs(
                flowType: OtpFlowType.register,
                identifier: otpResponse.phoneNumber.isNotEmpty
                    ? otpResponse.phoneNumber
                    : _phoneController.text.trim(),
                subtitle: otpResponse.message,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state.status == RegisterStatus.loading;
          return Scaffold(
            appBar: AppBar(title: const Text('إنشاء حساب جديد')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(
                        title: 'انضم إلى رفيق',
                        subtitle:
                            'أدخل بياناتك وسنرسل لك كود تحقق لتفعيل حسابك فوراً',
                        icon: Icons.person_add_alt_1_rounded,
                      ),
                      SizedBox(height: 22.h),
                      AppTextField(
                        controller: _nameController,
                        label: 'الاسم الكامل',
                        prefixIcon: Icons.badge_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'الاسم الكامل'),
                      ),
                      SizedBox(height: 14.h),
                      AppTextField(
                        controller: _phoneController,
                        label: 'رقم الهاتف',
                        hint: '777123456',
                        prefixIcon: Icons.phone_android_rounded,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        validator: AppValidators.phoneNumber,
                      ),
                      SizedBox(height: 14.h),
                      AppTextField(
                        controller: _emailController,
                        label: 'البريد الإلكتروني',
                        hint: 'user@example.com',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: AppValidators.email,
                      ),
                      SizedBox(height: 14.h),
                      AppTextField(
                        controller: _passwordController,
                        label: 'كلمة المرور',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: state.obscurePassword,
                        textInputAction: TextInputAction.next,
                        validator: AppValidators.password,
                        suffixIcon: IconButton(
                          icon: Icon(
                            state.obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textSecondary,
                            size: 20.sp,
                          ),
                          onPressed: () => context
                              .read<RegisterCubit>()
                              .togglePasswordVisibility(),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _locationController,
                              label: 'المدينة',
                              prefixIcon: Icons.location_city_rounded,
                              validator: (v) =>
                                  AppValidators.requiredField(v, 'المدينة'),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: AppTextField(
                              controller: _nationalityController,
                              label: 'الجنسية',
                              prefixIcon: Icons.public_rounded,
                              validator: (v) =>
                                  AppValidators.requiredField(v, 'الجنسية'),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      AppTextField(
                        controller: _dobController,
                        label: 'تاريخ الميلاد',
                        prefixIcon: Icons.calendar_today_rounded,
                        readOnly: true,
                        onTap: _pickDate,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'تاريخ الميلاد'),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'الجنس',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('ذكر')),
                              selected: state.gender == 'male',
                              onSelected: (_) =>
                                  context.read<RegisterCubit>().selectGender('male'),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('أنثى')),
                              selected: state.gender == 'female',
                              onSelected: (_) => context
                                  .read<RegisterCubit>()
                                  .selectGender('female'),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      AppPrimaryButton(
                        label: 'إرسال كود التحقق',
                        icon: Icons.verified_user_outlined,
                        isLoading: isLoading,
                        onPressed: () => _submit(context, state),
                      ),
                      SizedBox(height: 16.h),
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
