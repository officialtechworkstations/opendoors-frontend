import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/controller/paystack_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Paystackweb extends StatefulWidget {
  const Paystackweb(
      {super.key, this.url, required this.reference, required this.purpose});
  final String? url;
  final String reference;
  final String purpose;
  @override
  State<Paystackweb> createState() => _PaystackwebState();
}

class _PaystackwebState extends State<Paystackweb> {
  WebViewController? _controller;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.url != null) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
            NavigationDelegate(onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          if (uri != null &&
              (uri.queryParameters.containsKey('reference') ||
                  uri.queryParameters.containsKey('trxref'))) {
            _verify();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        }))
        ..loadRequest(Uri.parse(widget.url!));
    }
  }

  Future<void> _verify() async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final controller = Get.find<PaystackController>();
      final deadline = DateTime.now().add(const Duration(minutes: 1));
      Map<String, dynamic> result;
      do {
        // Redirects only trigger verification; the server decides payment state.
        result = await controller.verify(
          purpose: widget.purpose,
          reference: widget.reference,
        );
        if (result['status'] != 'pending' || DateTime.now().isAfter(deadline)) {
          break;
        }
        await Future<void>.delayed(const Duration(seconds: 4));
      } while (mounted);

      if (!mounted) return;
      if (result['status'] == 'success') {
        Get.back(result: true);
      } else {
        setState(() => _error =
            'Payment is still processing. You can retry verification shortly.');
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Payment')),
        body: Column(children: [
          if (_error != null)
            Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
          if (_controller != null)
            Expanded(child: WebViewWidget(controller: _controller!))
          else
            const Expanded(
                child: Center(
                    child:
                        Text('Retry verification of your previous payment.'))),
          SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _verifying ? null : _verify,
                    child: Text(_verifying ? 'Verifying…' : 'Verify payment'),
                  ))),
        ]),
      );
}

Future<bool> openPaystackCheckout(
    {required String purpose, String? amount, String? resourceId}) async {
  final controller = Get.find<PaystackController>();
  try {
    final pending = controller.pendingReference(purpose);
    if (pending != null) {
      final retry = await Get.dialog<bool>(AlertDialog(
        title: const Text('Unverified payment'),
        content: const Text(
            'Verify your previous payment before starting another checkout.'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Close')),
          FilledButton(
              onPressed: () => Get.back(result: true),
              child: const Text('Retry verification'))
        ],
      ));
      if (retry != true) return false;
      return await Get.to<bool>(
              () => Paystackweb(reference: pending, purpose: purpose)) ==
          true;
    }
    final data = await controller.initialize(
        purpose: purpose, amount: amount, resourceId: resourceId);
    return await Get.to<bool>(() => Paystackweb(
            url: data['authorization_url'],
            reference: data['reference'],
            purpose: purpose)) ==
        true;
  } catch (error) {
    Get.snackbar('Payment', error.toString());
    return false;
  }
}
