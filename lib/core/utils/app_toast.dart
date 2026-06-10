import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

class AppToast {
  static const _duration = Duration(seconds: 3);
  static const _animDuration = Duration(milliseconds: 300);
  static const _style = ToastificationStyle.flatColored;
  static const _alignment = Alignment.bottomCenter;

  static void success(BuildContext context, String message, {String? description}) {
    toastification.show(
      context: context,
      type: ToastificationType.success,
      style: _style,
      title: Text(message),
      description: description != null ? Text(description) : null,
      autoCloseDuration: _duration,
      alignment: _alignment,
      animationDuration: _animDuration,
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  static void error(BuildContext context, String message, {String? description}) {
    toastification.show(
      context: context,
      type: ToastificationType.error,
      style: _style,
      title: Text(message),
      description: description != null ? Text(description) : null,
      autoCloseDuration: const Duration(seconds: 4),
      alignment: _alignment,
      animationDuration: _animDuration,
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  static void info(BuildContext context, String message, {String? description}) {
    toastification.show(
      context: context,
      type: ToastificationType.info,
      style: _style,
      title: Text(message),
      description: description != null ? Text(description) : null,
      autoCloseDuration: _duration,
      alignment: _alignment,
      animationDuration: _animDuration,
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  static void warning(BuildContext context, String message, {String? description}) {
    toastification.show(
      context: context,
      type: ToastificationType.warning,
      style: _style,
      title: Text(message),
      description: description != null ? Text(description) : null,
      autoCloseDuration: _duration,
      alignment: _alignment,
      animationDuration: _animDuration,
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }
}
