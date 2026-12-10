import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/state_views.dart';

import 'app.dart';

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
  AppDependencies? _dependencies;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    final database = AppDatabase.onDevice();
    try {
      final deps = await AppDependencies.create(database: database);
      if (!mounted) {
        await deps.dispose();
        return;
      }
      setState(() => _dependencies = deps);
    } catch (e, st) {
      developer.log('Startup failed', error: e, stackTrace: st);
      await database.close().catchError((_) {});
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _dependencies?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = _dependencies;
    if (deps != null) return StockTraderApp(dependencies: deps);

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
                onRetry: _start,
              ),
      ),
    );
  }
}
