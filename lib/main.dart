import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/auto_uploader_dialog.dart';
import 'screens/fetch_screen.dart';
import 'screens/flights_screen.dart';
import 'screens/login_screen.dart';
import 'screens/queue_screen.dart';
import 'screens/review_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';
import 'widgets/top_bar.dart';

void main() {
  runApp(UploaderApp(state: AppState()));
}

class UploaderApp extends StatelessWidget {
  const UploaderApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skyforest Skyport DJI Uploader',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) => state.session == null ? LoginScreen(state: state) : Shell(state: state),
      ),
    );
  }
}

/// The top bar plus the page it shows. Only the submit steps, the queue and settings exist.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (state.page) {
      AppPage.flights => FlightsScreen(state: state),
      AppPage.fetch => FetchScreen(state: state),
      AppPage.review => ReviewScreen(state: state),
      AppPage.queue => QueueScreen(state: state),
      AppPage.settings => SettingsScreen(state: state),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              state: state,
              onAutoUploaderTap: () => showAutoUploaderGuide(context, state),
            ),
            if (state.notice != null)
              Container(
                width: double.infinity,
                color: AppColors.warnGround,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                child: Text(state.notice!, style: const TextStyle(color: AppColors.warnInk, fontWeight: FontWeight.w600)),
              ),
            Expanded(child: Padding(padding: const EdgeInsets.all(20), child: body)),
          ],
        ),
      ),
    );
  }
}
