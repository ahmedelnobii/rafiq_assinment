import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/viewmodels/auth_session_cubit.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthSessionCubit, AuthSessionState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage && curr.errorMessage != null,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
        }
      },
      builder: (context, state) {
        final user = state.user;
        return Scaffold(
          appBar: AppBar(title: const Text('حسابي')),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(18.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.all(20.r),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30.r,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        child: Icon(
                          Icons.person_rounded,
                          size: 34.sp,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.fullName.isNotEmpty == true
                                  ? user!.fullName
                                  : 'مستخدم رفيق',
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            if (user?.email.isNotEmpty == true)
                              Text(
                                user!.email,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            if (user?.phone.isNotEmpty == true)
                              Text(
                                user!.phone,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18.h),
                if (user != null)
                  Card(
                    child: Column(
                      children: [
                        if (user.phone.isNotEmpty)
                          _ProfileInfoTile(
                            icon: Icons.phone_android_rounded,
                            label: 'رقم الهاتف',
                            value: user.phone,
                          ),
                        if (user.email.isNotEmpty)
                          _ProfileInfoTile(
                            icon: Icons.email_outlined,
                            label: 'البريد الإلكتروني',
                            value: user.email,
                          ),
                        if (user.city != null && user.city!.isNotEmpty)
                          _ProfileInfoTile(
                            icon: Icons.location_on_outlined,
                            label: 'المدينة',
                            value: user.city!,
                          ),
                        if (user.nationality != null &&
                            user.nationality!.isNotEmpty)
                          _ProfileInfoTile(
                            icon: Icons.public_rounded,
                            label: 'الجنسية',
                            value: user.nationality!,
                          ),
                        if (user.dateOfBirth != null &&
                            user.dateOfBirth!.isNotEmpty)
                          _ProfileInfoTile(
                            icon: Icons.calendar_today_outlined,
                            label: 'تاريخ الميلاد',
                            value: user.dateOfBirth!,
                            showDivider: false,
                          ),
                      ],
                    ),
                  ),
                SizedBox(height: 24.h),
                SizedBox(
                  height: 50.h,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.error.withValues(alpha: 0.55),
                      disabledForegroundColor: Colors.white,
                    ),
                    onPressed: state.isLoggingOut
                        ? null
                        : () => context.read<AuthSessionCubit>().logout(),
                    icon: state.isLoggingOut
                        ? SizedBox(
                            width: 18.w,
                            height: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.logout_rounded),
                    label: const Text('تسجيل الخروج'),
                  ),
                ),
                if (user == null) ...[
                  SizedBox(height: 12.h),
                  AppPrimaryButton(
                    label: 'تحديث الجلسة',
                    onPressed: () =>
                        context.read<AuthSessionCubit>().checkSession(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: AppColors.primary, size: 22.sp),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              color: AppColors.textSecondary,
            ),
          ),
          trailing: Text(
            value,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1, indent: 54),
      ],
    );
  }
}
