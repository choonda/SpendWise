import 'package:flutter/material.dart';

class LiquidBackground extends StatelessWidget {
  final Widget child;

  const LiquidBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Base Background
          Positioned.fill(
            child: Container(
              color: const Color(0xFFFAFAFA),
            ),
          ),
          // Subtle professional blobs
          Positioned(
            top: -50,
            right: -20,
            child: _BlurredBlob(
              color: const Color(0xFF2563EB).withValues(alpha: 0.08),
              size: 400,
            ),
          ),
          Positioned(
            bottom: 50,
            left: -50,
            child: _BlurredBlob(
              color: const Color(0xFF3F3F46).withValues(alpha: 0.05),
              size: 500,
            ),
          ),
          // Content
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class _BlurredBlob extends StatelessWidget {
  final Color color;
  final double size;

  const _BlurredBlob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 120,
              spreadRadius: 60,
            ),
          ],
        ),
      ),
    );
  }
}
