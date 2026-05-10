import 'dart:convert';
import 'package:adhimedsdeliveryboy/activerefreshnotifier.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class QrPaymentPage extends StatefulWidget {
  final String totalamount;
  final String orderId;
  final String name;
  final String address;
  final String phone;

  const QrPaymentPage({
    super.key,
    required this.totalamount,
    required this.orderId,
    required this.name,
    required this.address,
    required this.phone,
  });

  @override
  State<QrPaymentPage> createState() => _QrPaymentPageState();
}

class _QrPaymentPageState extends State<QrPaymentPage> {
  bool _loading = true;
  bool _isLoading = false;

  String get totalAmount => widget.totalamount;
  String get orderId => widget.orderId;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    });
  }

  Future<void> _handlePayment() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    bool isUpdateSuccessful = false;

    try {
      final apiResponse = await http.post(
        Uri.parse('https://adhimeds.in/api/v2/deliverystatuschange'),
        headers: {
          "Content-Type": "application/json",
          "X-Requested-With": "XMLHttpRequest",
          'System-Key':
              '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
        },
        body: jsonEncode({
          "orderid": orderId,
          "paymentstatus": 1,
          "status": "5",
          "paymentdetails": "upi payment",
        }),
      );

      if (apiResponse.statusCode == 200) {
        debugPrint("API Update Success: ${apiResponse.body}");
        isUpdateSuccessful = true;

        if (mounted) {
          Provider.of<OrderRefreshNotifier>(context, listen: false).refresh();
        }
      } else {
        throw Exception(
            'Failed to update order status. Code: ${apiResponse.statusCode}, Body: ${apiResponse.body}');
      }
    } catch (e) {
      debugPrint("Error during API update: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }

    if (isUpdateSuccessful && mounted) {
      Fluttertoast.showToast(
        msg: "Payment Successful & Order Updated!",
        backgroundColor: Colors.green,
        textColor: Colors.white,
      );

      Navigator.of(context).pop(); // close QR page
      Navigator.of(context).pop(); // close previous page if needed
    }
  }

  void _showConfirmationDialog(
      String title, String message, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: title == 'Confirm Payment'
                  ? Colors.green
                  : Colors.redAccent.shade100,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context); // close dialog
              onConfirm(); // do actual action
            },
            child: Text(title == 'Confirm Payment' ? 'Confirm' : 'Yes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text(
            'QR Payment',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SizedBox.expand(
          child: Card(
            color: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Order ID:',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 10),
                        Text(orderId, style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // QR loader animation
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: _loading
                          ? const SizedBox(
                              key: ValueKey(1),
                              height: 250,
                              width: 250,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Colors.green,
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : ClipRRect(
                              key: const ValueKey(2),
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'images/qr.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Total Amount:',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          Text("₹ ${totalAmount}",
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      offset: Offset(1, 1),
                                    ),
                                  ],
                                  color: Colors.green)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Table(
                            columnWidths: {
                              0: IntrinsicColumnWidth(),
                              // label column
                              1: IntrinsicColumnWidth(), // value column
                            },
                            defaultVerticalAlignment:
                                TableCellVerticalAlignment.middle,
                            children: [
                              TableRow(
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      'Customer Name:',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      widget.name,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                              TableRow(
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      'Address:',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      widget.address,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                              TableRow(
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      'Phone:',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 6),
                                    child: Text(
                                      widget.phone,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Done button
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        fixedSize: Size.fromWidth(
                            MediaQuery.of(context).size.width * 0.8),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () {
                              _showConfirmationDialog(
                                'Confirm Payment',
                                'Are you sure the payment is completed?',
                                _handlePayment,
                              );
                            },
                      icon: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(_isLoading ? 'Processing...' : 'Done'),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        fixedSize: Size.fromWidth(
                            MediaQuery.of(context).size.width * 0.8),
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        _showConfirmationDialog(
                          'Cancel Payment',
                          'Do you really want to cancel this payment?',
                          () => Navigator.pop(context), // only one pop
                        );
                      },
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
