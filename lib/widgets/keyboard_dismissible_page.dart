import 'package:flutter/material.dart';

class KeyboardDismissiblePage extends StatelessWidget {
  final Widget child;

  const KeyboardDismissiblePage({Key? key, required this.child})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: child,
    );
  }
}
