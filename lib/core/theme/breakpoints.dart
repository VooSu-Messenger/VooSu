abstract final class AppBreakpoints {
  static const desktop = 900.0;

  static bool isWide(double width) => width >= desktop;
}
