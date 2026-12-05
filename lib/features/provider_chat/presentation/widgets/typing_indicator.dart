import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';

class TypingIndicatorBar extends StatefulWidget {
  const TypingIndicatorBar({
    this.senderName,
    super.key,
  });

  final String? senderName;

  @override
  State<TypingIndicatorBar> createState() => _TypingIndicatorBarState();
}

class _TypingIndicatorBarState extends State<TypingIndicatorBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.senderName != null && widget.senderName!.isNotEmpty
        ? '${widget.senderName} يكتب الآن'
        : 'يكتب الآن';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      color: AppColors.chatCanvas,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (index) {
                        final phase = (_controller.value - index * 0.2) % 1.0;
                        final scale = phase < 0.5 ? 1.0 + phase : 2.0 - phase;
                        return Container(
                          margin: EdgeInsets.symmetric(horizontal: 2.w),
                          width: 6.w * scale.clamp(0.7, 1.25),
                          height: 6.w * scale.clamp(0.7, 1.25),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        );
                      }),
                    );
                  },
                ),
                SizedBox(width: 8.w),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
