import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/theme/app_colors.dart';

class InsurancePortalWebView extends StatefulWidget {
  final String url;
  final String title;

  const InsurancePortalWebView({
    super.key,
    required this.url,
    this.title = 'Cyrus Insurance Portal',
  });

  @override
  State<InsurancePortalWebView> createState() => _InsurancePortalWebViewState();
}

class _InsurancePortalWebViewState extends State<InsurancePortalWebView> {
  late final WebViewController _webController;
  int _progress = 0;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (_) {
            if (mounted && _loadError != null) {
              setState(() => _loadError = null);
            }
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _loadError = '${error.description} (Code: ${error.errorCode})';
              });
            }
          },
          onPageFinished: (url) async {
            if (url.contains('Cyrus_Insurance.aspx')) {
              await _webController.runJavaScript('''
                (function() {
                  var f = document.getElementById('retForm');
                  if (f) { f.submit(); }
                })();
              ''');
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _openInExternalBrowser() async {
    final uri = Uri.parse(widget.url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: AppColors.primaryBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new_rounded, color: Colors.white),
            tooltip: 'Open in Browser',
            onPressed: _openInExternalBrowser,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () {
              setState(() => _loadError = null);
              _webController.reload();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress < 100 && _loadError == null)
            LinearProgressIndicator(
              value: _progress / 100.0,
              minHeight: 3,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.accentOrange,
            ),
          Expanded(
            child: _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.security_update_warning_rounded, size: 52, color: AppColors.accentOrange),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to load Insurance Portal in WebView',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navyText),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$_loadError\n\nPlease verify your device Date & Time is set to Automatic, or open the portal in your browser.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() => _loadError = null);
                                  _webController.reload();
                                },
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: _openInExternalBrowser,
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue, foregroundColor: Colors.white),
                                icon: const Icon(Icons.open_in_new_rounded),
                                label: const Text('Open in Browser'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : WebViewWidget(controller: _webController),
          ),
        ],
      ),
    );
  }
}
