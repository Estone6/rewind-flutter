import 'package:flutter/material.dart';

abstract final class C {
  static const page = Color(0xFFF3F4F6);
  static const ink = Color(0xFF16181D);
  static const soft = Color(0xFF626772);
  static const line = Color(0xFFD9DCE3);
  static const tape = Color(0xFFFFCF1F);
  static const red = Color(0xFFF0412E);
}

abstract final class T {
  static const title = TextStyle(
    fontFamily: 'Bricolage',
    fontWeight: FontWeight.w600,
    fontSize: 44,
    height: 1.04,
    letterSpacing: -1.6,
    color: C.ink,
  );
  static const body = TextStyle(
    fontFamily: 'Host',
    fontWeight: FontWeight.w400,
    fontSize: 17,
    height: 1.3,
    letterSpacing: -.2,
    color: C.soft,
  );
  static const strong = TextStyle(
    fontFamily: 'Host',
    fontWeight: FontWeight.w600,
    fontSize: 17,
    height: 1.2,
    letterSpacing: -.3,
    color: C.ink,
  );
}
