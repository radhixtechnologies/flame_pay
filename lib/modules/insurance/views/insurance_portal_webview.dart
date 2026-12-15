import 'package:flutter/material.dart';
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
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () => _webController.reload(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress < 100)
            LinearProgressIndicator(
              value: _progress / 100.0,
              minHeight: 3,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.accentOrange,
            ),
          Expanded(
            child: WebViewWidget(controller: _webController),
          ),
        ],
      ),
    );
  }
}
