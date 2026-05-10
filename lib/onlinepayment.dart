import 'dart:convert';
import 'package:adhimedsdeliveryboy/activerefreshnotifier.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class OnlinePaymentPage extends StatefulWidget {
  final String totalamount;
  final String orderId;
  final String name;
  final String address;
  final String phone;

  OnlinePaymentPage(
      {super.key,
      required this.totalamount,
      required this.orderId,
      required this.name,
      required this.address,
      required this.phone});

  @override
  State<OnlinePaymentPage> createState() => _OnlinePaymentPageState();
}

class _OnlinePaymentPageState extends State<OnlinePaymentPage> {
  late Razorpay _razorpay;
  bool _isLoading = false;
  double totalAmount = 0.0;
  String orderId = '';
  String name = '';
  String address = '';
  String phone = '';

  @override
  void initState() {
    super.initState();
    orderId = widget.orderId;
    totalAmount = double.tryParse(widget.totalamount) ?? 0.0;
    name = widget.name;
    address = widget.address;
    phone = widget.phone;
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (!mounted) return;

    final currentContext = context;

    setState(() {
      _isLoading = true;
    });

    print("Payment Success: ${response.paymentId}. Updating order status...");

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
          "status": "4",
        }),
      );

      if (apiResponse.statusCode == 200) {
        print("API Update Success: ${apiResponse.body}");
        isUpdateSuccessful = true;

        Provider.of<OrderRefreshNotifier>(currentContext, listen: false)
            .refresh();
      } else {
        throw Exception(
            'Failed to update order status. Code: ${apiResponse.statusCode}, Body: ${apiResponse.body}');
      }
    } catch (e) {
      print("Error during API update: $e");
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
          textColor: Colors.white);

      Navigator.of(currentContext).pop();
      Navigator.of(currentContext).pop();
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print("Payment Error: ${response.code} - ${response.message}");
    if (mounted) {
      Navigator.pop(context);
    }
    Fluttertoast.showToast(
      msg: "Payment Failed: ${response.message}",
      backgroundColor: Colors.red,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print("External Wallet: ${response.walletName}");
  }

  void _startPayment() {
    if (totalAmount <= 0) {
      Fluttertoast.showToast(
          msg: "Amount must be greater than zero.",
          backgroundColor: Colors.red);
      return;
    }

    var options = {
      // Use your actual Razorpay key
      'key': 'rzp_live_P2M97h8B58VDPz',
      // 'key': 'rzp_test_GxPUNLgqXLfHAq',
      'amount': (totalAmount * 100).toInt(),
      'name': 'Adhimeds Delivery App',
      'description': 'Payment for Order ID: $orderId',
      'prefill': {
        'name': name,
        'contact': phone,
      },
      'notes': {
        'shipping_address': address,
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Razorpay Error: ${e.toString()}');
      Fluttertoast.showToast(
        msg: "Error initiating payment.",
        backgroundColor: Colors.red,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        title: Text(
          'Confirm Payment',
          style: TextStyle(fontFamily: 'Montserrat'),
        ),
        backgroundColor: const Color.fromARGB(255, 220, 231, 247),
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset("images/paymentimage.png"),
                    SizedBox(height: 20),
                    Card(
                      color: const Color.fromARGB(255, 220, 231, 247),
                      elevation: 4.0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.receipt_long,
                                    color: Colors.green.shade700, size: 28),
                                const SizedBox(width: 8),
                                Text(
                                  'Order Details',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(color: Colors.grey.shade300),
                            const SizedBox(height: 15),
                            _buildDetailRow('Order ID', orderId),
                            _buildDetailRow('Customer Name', name),
                            _buildDetailRow('Phone Number', phone),
                            _buildAddressSection('Delivery Address', address),
                            const SizedBox(height: 15),
                            _buildDottedSeparator(),
                            const SizedBox(height: 15),
                            _buildTotalRow('Total Amount',
                                '₹${totalAmount.toStringAsFixed(2)}'),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size.fromHeight(50),
                        backgroundColor: Colors.green,
                        padding:
                            EdgeInsets.symmetric(vertical: 15, horizontal: 30),
                        textStyle: TextStyle(fontSize: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _startPayment,
                      child: Center(
                        child: Text(
                          'PAY NOW',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Montserrat',
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 100),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 15,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 15,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.green.shade700,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDottedSeparator() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashHeight = 1.0;
        const dashSpace = 3.0;
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: dashHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.grey.shade400),
              ),
            );
          }),
        );
      },
    );
  }
}
