import 'package:flutter/material.dart';

class ClubListScreen extends StatelessWidget {
  const ClubListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Clubs"),
      ),
      body: const Center(
        child: Text("Club List Screen"),
      ),
    );
  }
}