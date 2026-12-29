import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/features/home/presentation/screens/main_menu_shell.dart';

@RoutePage(name: 'MainMenuRoute')
class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return const MainMenuShell();
  }
}
