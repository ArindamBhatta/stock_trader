

import 'package:flutter/material.dart';

import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/state_views.dart';



/// Composition root: opens the database, builds services and repositories
/// once, and shows a retry screen if the database cannot be opened.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppBootstrap());
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {

  Object? _error;



  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Scaffold(
        body: _error == null
            ? const LoadingView()
            : ErrorStateView(
                message:
                    'Could not open local storage. Free some space on the '
                    'device and try again.\n\nDetails: $_error',
                onRetry: (){},
              ),
      ),
    );
  }
}