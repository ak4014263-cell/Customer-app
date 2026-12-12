import 'dart:io';

import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/services/api_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Downloads the GST tax invoice (PDF) of an order from the backend and opens the share sheet,
/// so it can be saved, printed or sent from there.
class InvoiceDownload {
  static Future<void> share(String? orderId) async {
    if (orderId == null || orderId.isEmpty) return;
    ShowToastDialog.showLoader("Preparing invoice");
    try {
      final res = await ApiService().get('/orders/$orderId/invoice');
      ShowToastDialog.closeLoader();
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
        ShowToastDialog.showToast("Invoice is not available for this order");
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/invoice-$orderId.pdf');
      await file.writeAsBytes(res.bodyBytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path, mimeType: 'application/pdf')], subject: 'Tangzo invoice $orderId'),
      );
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Could not download the invoice");
    }
  }
}