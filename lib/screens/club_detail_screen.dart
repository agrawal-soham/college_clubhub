import 'package:flutter/material.dart';

class ClubDetailScreen extends StatelessWidget {
  const ClubDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Club Details"),
      ),
      body: const Center(
        child: Text("Club Detail Screen"),
      ),
    );
  }
}