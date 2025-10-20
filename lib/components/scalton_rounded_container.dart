import 'package:flutter/material.dart';

class ScaltonRoundedContainer extends StatelessWidget {
  final double radious;
  const ScaltonRoundedContainer({super.key, required this.radious});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(radious),
      ),
    );
  }
}