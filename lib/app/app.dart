import 'package:flutter/material.dart';

import 'router.dart';
import '../features/saved/saved_session.dart';
import '../core/theme/app_theme.dart';

class StudyHubApp extends StatefulWidget {
  const StudyHubApp({super.key});

  @override
  State<StudyHubApp> createState() => _StudyHubAppState();
}

class _StudyHubAppState extends State<StudyHubApp> {
  late final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SavedSession(
    child: MaterialApp.router(
      title: 'Codess Cafe | Study Hub',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      routerConfig: _router,
    ),
  );
}
