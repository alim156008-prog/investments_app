import 'package:flutter/material.dart';
import 'screens/investments_list_screen.dart';

void main() => runApp(const InvestmentsApp());

class InvestmentsApp extends StatelessWidget {
  const InvestmentsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Инвестиции',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const InvestmentsListScreen(),
    );
  }
}
