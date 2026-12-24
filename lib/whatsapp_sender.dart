import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'widgets/common.dart';

const MethodChannel waChannel = MethodChannel('hadiya_lux/whatsapp');

/// يوجّه الطلب إلى واتساب مباشرةً. لا يستخدم قائمة مشاركة Android أو share_plus.
/// عند تعذّر إرفاق الصورة يُرجع failed_image بدلاً من فتح قائمة المشاركة.
Future<String> sendOrderToWhatsapp({
  required String phone,
  required String message,
  String imagePath = '',
  BuildContext? context,
}) async {
  final localFile = await resolveShareFile(imagePath);
  final local = localFile?.path ?? '';
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

  if (Platform.isAndroid) {
    try {
      final res = await waChannel.invokeMethod<String>('sendOrder', {
        'phone': digits,
        'message': message,
        if (local.isNotEmpty) 'imagePath': local,
      });
      if (res == 'ok_image' || res == 'ok_text') return res!;
      if (res == 'no_whatsapp') {
        if (context != null && context.mounted) {
          await openWhatsapp(phone, message, context);
        }
        return 'no_whatsapp';
      }
      if (local.isNotEmpty) return 'failed_image';
    } on MissingPluginException {
      if (local.isNotEmpty) return 'failed_image';
    } catch (_) {
      if (local.isNotEmpty) return 'failed_image';
    }
  } else if (local.isNotEmpty) {
    // لا نفتح قائمة المشاركة على المنصات الأخرى أيضاً.
    return 'failed_image';
  }

  if (context != null && context.mounted) {
    await openWhatsapp(phone, message, context);
  } else {
    await Clipboard.setData(ClipboardData(text: message));
  }
  return 'fallback_text';
}
