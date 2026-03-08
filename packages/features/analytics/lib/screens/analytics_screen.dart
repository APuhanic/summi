import 'package:flutter/material.dart';

import '../components/ai_insight_banner.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: const SingleChildScrollView(
        child: Column(
          children: [
            AIInsightBanner(),
          ],
        ),
      ),
    );
  }
}
