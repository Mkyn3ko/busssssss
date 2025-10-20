import 'package:flutter/material.dart';

class MediumCardScalton extends StatelessWidget {
  const MediumCardScalton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 254,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}