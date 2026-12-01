import 'package:flutter/material.dart';

class CollapsibleHeaderPage extends StatelessWidget {
  final Widget content;
  final bool showBackButton;

  const CollapsibleHeaderPage({
    Key? key,
    required this.content,
    this.showBackButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFF0066CC),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Stack(
                  children: [
                    if (showBackButton)
                      Positioned(
                        left: 16,
                        top: 16,
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    Center(
                      child: Image.asset(
                        'assets/images/logo_splash.png',
                        width: 150,
                      ),
                    ),
                  ],
                ),
              ),
              content,
            ],
          ),
        ),
      ),
    );
  }
}
