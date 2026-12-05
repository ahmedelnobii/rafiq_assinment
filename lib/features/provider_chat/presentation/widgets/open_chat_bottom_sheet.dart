import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/chat_channels.dart';
import '../../../../core/widgets/app_widgets.dart';

class OpenChatBottomSheet extends StatefulWidget {
  const OpenChatBottomSheet({
    required this.onOpenChat,
    super.key,
  });

  final void Function(String channel, int? providerId) onOpenChat;

  @override
  State<OpenChatBottomSheet> createState() => _OpenChatBottomSheetState();
}

class _OpenChatBottomSheetState extends State<OpenChatBottomSheet> {
  ChatChannelType _selected = ChatChannelType.support;
  final _providerIdController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _providerIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 18.h,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'بدء محادثة جديدة',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'اختر القسم المناسب للتواصل المباشر',
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 16.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: ChatChannelType.values.map((channel) {
                final selected = _selected == channel;
                return ChoiceChip(
                  avatar: Icon(
                    channel.icon,
                    size: 16.sp,
                    color: selected ? AppColors.primaryDark : AppColors.textSecondary,
                  ),
                  label: Text(channel.labelAr),
                  selected: selected,
                  onSelected: (_) => setState(() => _selected = channel),
                );
              }).toList(),
            ),
            if (_selected.requiresProviderId) ...[
              SizedBox(height: 16.h),
              AppTextField(
                controller: _providerIdController,
                label: 'معرف مزود الخدمة (Provider ID)',
                hint: 'مثال: 1',
                prefixIcon: Icons.tag_rounded,
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'يرجى إدخال معرف مزود الخدمة';
                  }
                  if (int.tryParse(val.trim()) == null) {
                    return 'يجب أن يكون رقماً صحيحاً';
                  }
                  return null;
                },
              ),
            ],
            SizedBox(height: 20.h),
            AppPrimaryButton(
              label: 'فتح المحادثة',
              icon: Icons.chat_rounded,
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                final providerId = _selected.requiresProviderId
                    ? int.tryParse(_providerIdController.text.trim())
                    : null;
                Navigator.of(context).pop();
                widget.onOpenChat(_selected.key, providerId);
              },
            ),
          ],
        ),
      ),
    );
  }
}
