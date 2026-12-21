import 'package:kopa/component/adaptive/app_spinner.dart';
import 'dart:async';
import 'dart:convert';

import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/repository/scraper_repository.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/theme/app_colors.dart';

enum DbuWebviewOperation {
  fullImport('full_import'),
  standings('standings');

  final String wireValue;

  const DbuWebviewOperation(this.wireValue);
}

class DbuWebviewPage extends StatefulWidget {
  final DbuWebviewOperation operation;

  const DbuWebviewPage({
    super.key,
    this.operation = DbuWebviewOperation.fullImport,
  });

  @override
  State<DbuWebviewPage> createState() => _DbuWebviewPageState();
}

class _DbuWebviewPageState extends State<DbuWebviewPage> {
  late final WebViewController controller;
  String? _scraperScript;
  bool _isLoadingScraper = true;
  bool _isScraping = false;
  String? _loadError;
  Map<String, dynamic>? _poolSyncContext;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'DbuChannel',
        onMessageReceived: (JavaScriptMessage message) async {
          if (!mounted) return;

          final String rawJson = message.message;
          Map<String, dynamic>? decoded;
          try {
            decoded = jsonDecode(rawJson) as Map<String, dynamic>;
          } catch (_) {
            if (widget.operation == DbuWebviewOperation.fullImport) {
              context.pop(rawJson);
            }
            return;
          }

          if (decoded['operation'] == 'pool_context') {
            _poolSyncContext = (decoded['context'] as Map<dynamic, dynamic>)
                .cast<String, dynamic>();
            final poolId = _poolSyncContext?['dbuPoolId'];
            await controller.loadRequest(
              Uri.parse(
                'https://www.dbu.dk/resultater/pulje/$poolId/stilling',
              ),
            );
            return;
          }

          if (decoded['operation'] == 'dbu_debug') {
            debugPrint('DBU scraper debug: ${jsonEncode(decoded)}');
            unawaited(
              ScraperRepository.uploadDbuDebug(decoded).catchError((error) {
                debugPrint('DBU scraper debug upload failed: $error');
              }),
            );
            return;
          }

          final scraperError = decoded['error']?.toString().trim();
          if (widget.operation == DbuWebviewOperation.fullImport &&
              scraperError != null &&
              scraperError.isNotEmpty) {
            AppAnalytics.logEvent('dbu_calendar_import_failure');
            setState(() {
              _isScraping = false;
              _loadError = scraperError;
            });
            return;
          }

          if (widget.operation == DbuWebviewOperation.fullImport &&
              !_hasFullImportResult(decoded)) {
            debugPrint('DBU scraper returned without import context: $rawJson');
            if (mounted) {
              setState(() => _isScraping = false);
            }
            return;
          }

          AppAnalytics.logEvent(
            widget.operation == DbuWebviewOperation.fullImport
                ? 'dbu_calendar_import_success'
                : 'dbu_pool_scrape_success',
            parameters: widget.operation == DbuWebviewOperation.fullImport
                ? null
                : {'operation': widget.operation.wireValue},
          );
          if (mounted) context.pop(rawJson);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) async {
            final script = _scraperScript;
            if (script == null) {
              return;
            }

            if (!_shouldRunScraperOnUrl(url)) {
              if (mounted) {
                setState(() => _isScraping = false);
              }
              return;
            }

            try {
              final loginFormVisible =
                  await controller.runJavaScriptReturningResult(
                '''
                    !!document.querySelector(
                      '#loginForm, input[type="password"], '
                      + 'input[name*="Password"], input[id*="Password"]'
                    )
                    ''',
              );
              final requiresLogin = loginFormVisible == true ||
                  loginFormVisible.toString() == 'true';

              if (mounted) {
                setState(() => _isScraping = !requiresLogin);
              }

              if (requiresLogin) {
                return;
              }

              final contextJson =
                  jsonEncode(_poolSyncContext).replaceAll('</', r'<\/');
              await controller.runJavaScript(
                "window.KopaDbuOperation = '${widget.operation.wireValue}';"
                'window.KopaDbuContext = $contextJson;\n'
                '$script',
              );
            } catch (e) {
              debugPrint('Error extracting DBU context: $e');
              if (mounted) {
                setState(() => _isScraping = false);
              }
            }
          },
        ),
      );

    _loadScraperAndOpenDbu();
  }

  bool _shouldRunScraperOnUrl(String rawUrl) {
    final url = Uri.tryParse(rawUrl);
    if (url == null) {
      return false;
    }

    final host = url.host.toLowerCase();
    final path = url.path.toLowerCase();
    if (widget.operation == DbuWebviewOperation.standings) {
      return (host == 'mit.dbu.dk' && path.startsWith('/myteam/')) ||
          (host == 'www.dbu.dk' && path.startsWith('/resultater/pulje/'));
    }

    return host == 'mit.dbu.dk' && path.startsWith('/myteam/');
  }

  bool _hasFullImportResult(Map<String, dynamic> data) {
    final hasPublicFallback = data['publicFallback'] == true &&
        data['publicClubName']?.toString().trim().isNotEmpty == true &&
        data['publicTeamLabel']?.toString().trim().isNotEmpty == true;
    final hasDbuIds = data['dbuTeamId'] != null && data['dbuPoolId'] != null;

    return hasPublicFallback || hasDbuIds;
  }

  Future<void> _loadScraperAndOpenDbu() async {
    try {
      final manifest = await ScraperRepository.getDbuScraper();
      if (!mounted) return;
      setState(() {
        _scraperScript = manifest.script;
        _isLoadingScraper = false;
        _isScraping = false;
      });
      await controller.loadRequest(
        Uri.parse('https://mit.dbu.dk/MyTeam/MyTeams.aspx#'),
      );
    } catch (e) {
      AppAnalytics.logEvent('dbu_calendar_import_failure');
      if (!mounted) return;
      setState(() {
        _isLoadingScraper = false;
        _isScraping = false;
        _loadError = AppLocalizations.of(context)!.uiCouldNotFetchTheDbuImport;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      appBar: AppBar(
        backgroundColor: AppColors.of(context).background,
        title: Text(switch (widget.operation) {
          DbuWebviewOperation.fullImport =>
            AppLocalizations.of(context)!.uiDbuLogin,
          DbuWebviewOperation.standings =>
            AppLocalizations.of(context)!.uiSyncStandings,
        }),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          if (_loadError == null) WebViewWidget(controller: controller),
          if (_isLoadingScraper || _isScraping) const _BlockingLoader(),
          if (_loadError != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _loadError!,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BlockingLoader extends StatelessWidget {
  const _BlockingLoader();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Stack(
      children: [
        ModalBarrier(
          dismissible: false,
          color: AppColors.of(context).black.withValues(alpha: 0.4),
        ),
        Center(
          child: Material(
            color: colors.surface,
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 28, vertical: 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSpinner.large(),
                  SizedBox(height: 16),
                  Text(AppLocalizations.of(context)!.uiLoading),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
