import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class commonUtils {

  static double screenSize(
    BuildContext context,
    bool isHeight,
    double percentage,
  ) {
    percentage = percentage / 100;
    if (isHeight)
      return MediaQuery.of(context).size.height * (percentage);
    else
      return MediaQuery.of(context).size.width * (percentage);
  }

  static void toast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.black,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  static bool isNotNullOrEmpty(String? text) {
    return text != null && text.trim().isNotEmpty;
  }
  static bool isNullOrEmpty(String? text) {
    return text == null || text.isEmpty;
  }
}
