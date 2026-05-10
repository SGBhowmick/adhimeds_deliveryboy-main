import 'dart:convert';

import 'package:adhimedsdeliveryboy/activerefreshnotifier.dart';
import 'package:adhimedsdeliveryboy/attachment%20listpage.dart';
import 'package:adhimedsdeliveryboy/navigationpage.dart';
import 'package:adhimedsdeliveryboy/orderapimodel.dart';
import 'package:adhimedsdeliveryboy/packagedetailspage.dart';
import 'package:adhimedsdeliveryboy/qrpaymentimagepage.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActiveOrdersBody extends StatefulWidget {
  @override
  State<ActiveOrdersBody> createState() => _ActiveOrdersBodyState();
}

class _ActiveOrdersBodyState extends State<ActiveOrdersBody> {
  List<Datum> orders = [];
  bool isLoading = true;
  String errorMessage = '';
  String sortBy = 'date_desc';

  @override
  void initState() {
    super.initState();
    fetchOrders();
    Provider.of<OrderRefreshNotifier>(context, listen: false)
        .addListener(_onRefresh);
  }

  void _onRefresh() {
    if (mounted) {
      print("Refreshing active orders via notifier...");
      fetchOrders();
    }
  }

  Future<void> fetchOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? userId = prefs.getInt('userId');
      if (userId == null) {
        throw Exception('User ID not found. Please log in again.');
      }
      final response = await http.post(
        Uri.parse('https://adhimeds.in/api/v2/deliveryorder'),
        headers: {
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          'System-Key':
              '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
        },
        body: jsonEncode({'deliveryboy_id': userId}),
      );

      if (response.statusCode == 200) {
        final Orderresponse orderResponse =
            orderresponseFromJson(response.body);
        final List<Datum> allOrders = orderResponse.data!;

        setState(() {
          orders = allOrders
              .where((order) => ['2', '3', '4', '5'].contains(order.status))
              .toList();
          _sortOrders();
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Error fetching orders: $e';
      });
    }
  }

  void updateOrderStatus(String orderId, String status,
      [String? method]) async {
    print('Updating order status for Order ID: $orderId, Status: $status');
    try {
      final response = await http.post(
        Uri.parse('https://adhimeds.in/api/v2/deliverystatuschange'),
        headers: {
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          'System-Key':
              '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
        },
        body: jsonEncode({
          'orderid': orderId,
          'status': status,
          'paymentstatus': status == '5' ? 1 : 0,
          if (method != null) 'paymentdetails': method,
        }),
      );

      if (response.statusCode == 200) {
        print(response.body);
        Fluttertoast.showToast(msg: "Delivery Status Updated Succesfully!");
        fetchOrders();
      } else {
        throw Exception('Failed to update order status');
      }
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error: ${e.toString()}',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
      );
    }
  }

  void _sortOrders() {
    if (sortBy == 'date_desc') {
      orders.sort((a, b) {
        final aId = int.tryParse(a.id.toString()) ?? 0;
        final bId = int.tryParse(b.id.toString()) ?? 0;
        return bId.compareTo(aId); // Descending by order id
      });
    } else if (sortBy == 'date_asc') {
      orders.sort((a, b) {
        final aId = int.tryParse(a.id.toString()) ?? 0;
        final bId = int.tryParse(b.id.toString()) ?? 0;
        return aId.compareTo(bId);
      });
    }
  }

  void _onSortChanged(String? value) {
    if (value == null) return;
    setState(() {
      sortBy = value;
      _sortOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
          child:
              CircularProgressIndicator(color: Colors.green, strokeWidth: 2));
    }

    if (errorMessage.isNotEmpty) {
      return Center(child: Text(errorMessage));
    }

    if (orders.isEmpty) {
      return Center(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'images/no.png',
            height: 50,
          ),
          Text('There are no active orders available.'),
        ],
      ));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0),
      child: Column(
        children: [
          Row(
            children: [
              Text('Sort by:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(width: 10),
              DropdownButton<String>(
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(10)),
                value: sortBy,
                items: [
                  DropdownMenuItem(value: 'date_desc', child: Text('latest')),
                  DropdownMenuItem(value: 'date_asc', child: Text('Oldest')),
                ],
                onChanged: _onSortChanged,
              ),
            ],
          ),
          Expanded(
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                return OrderCard(
                    order: orders[index], onUpdateStatus: updateOrderStatus);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final Datum order;
  final Function(String, String, String) onUpdateStatus;

  OrderCard({required this.order, required this.onUpdateStatus});

  void _handleReject(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
            ),
            insetPadding: EdgeInsets.zero,
            backgroundColor: Colors.transparent,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                color: Colors.white,
              ),
              child: Column(
                children: [
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                      color: Colors.grey,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(width: 20),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey,
                          ),
                          child: Center(
                            child: Text(
                              'Delivery Status',
                              style: TextStyle(
                                  fontSize: 22,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        Container(
                          color: Colors.grey,
                          child: IconButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                              },
                              icon: Icon(
                                Icons.close,
                                color: const Color.fromARGB(255, 251, 180, 180),
                              )),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(12)),
                              border: Border.all(
                                color: Colors.grey,
                                width: 1.0,
                              )),
                          child: Text(
                            // `id` is non-nullable, safe to use directly
                            'Order ID: ${order.id}',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(height: 10),
                        Container(
                          padding: EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(12)),
                              border: Border.all(
                                color: Colors.grey,
                                width: 1.0,
                              )),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text("Name:- "),
                                  // FIX: Use null-safe access and provide a default value
                                  Text(order.shippingAddress!.name ?? 'N/A',
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Address:- "),
                                  Expanded(
                                    child: Text(
                                      // FIX: Use null-safe access and provide a default value
                                      (order.shippingAddress!.address ?? 'N/A')
                                          .replaceAll(',', '\n'),
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text("City:- "),
                                  // FIX: Use null-safe access and provide a default value
                                  Text(
                                      order.shippingAddress!.citynew.toString(),
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                              Row(
                                children: [
                                  Text("Country:- "),
                                  // FIX: Use null-safe access and provide a default value
                                  Text(
                                      order.shippingAddress!.country.toString(),
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                              Row(
                                children: [
                                  Text("Phone:- "),
                                  // FIX: Use null-safe access and provide a default value
                                  Text(order.shippingAddress!.phone ?? 'N/A',
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                              Row(
                                children: [
                                  Text("Postal Code:- "),
                                  // FIX: Use null-safe access and provide a default value
                                  Text(
                                      order.shippingAddress!.postalCode ??
                                          'N/A',
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 30),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 20),
                        child: Column(
                          children: [
                            // `deliveryStatus` and `paymentStatus` are nullable, comparison is safe
                            if (order.deliveryStatus.toString() == 'picked_up')
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  backgroundColor: Colors.lightGreen,
                                  minimumSize: Size(double.infinity, 50),
                                ),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  _showVerificationDialog(
                                      context, "Out for Delivery", "4");
                                },
                                child: Text('Out for Delivery',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 18)),
                              )
                            else if (order.paymentStatus.toString() == 'paid')
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  backgroundColor: Colors.green,
                                  minimumSize: Size(double.infinity, 50),
                                ),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  _showVerificationDialog(
                                      context, "Delivered", "5");
                                },
                                child: Text('Delivered',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 18)),
                              )
                            else
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  backgroundColor: Colors.green,
                                  minimumSize: Size(double.infinity, 50),
                                ),
                                onPressed: () {
                                  order.invoiceTotal.toString() != '0.0' &&
                                          order.invoiceTotal.toString() != '0'
                                      ? [
                                          Navigator.of(context).pop(),
                                          _showPaymentDialog(context)
                                        ]
                                      : Fluttertoast.showToast(
                                          msg: 'Invoice not generated yet..!',
                                          toastLength: Toast.LENGTH_SHORT,
                                          gravity: ToastGravity.BOTTOM,
                                          backgroundColor: Colors.redAccent,
                                          textColor: Colors.white,
                                          fontSize: 16.0,
                                        );
                                },
                                child: Text('Pay',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 18)),
                              ),
                            SizedBox(height: 20),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                backgroundColor: Colors.orange, // Returned
                                minimumSize: Size(double.infinity, 50),
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                _showVerificationDialog(
                                    context, "Returned", "0");
                              },
                              child: Text('Returned',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                            SizedBox(height: 20),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                backgroundColor: Colors.red, // Cancelled
                                minimumSize: Size(double.infinity, 50),
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                _showVerificationDialog(
                                    context, "Cancelled", "6");
                              },
                              child: Text('Cancelled',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showVerificationDialog(
      BuildContext context, String statusText, String statusValue) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: double.infinity,
            height: 300,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.blueAccent,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Center(
                    child: Text(
                      'Confirm Status Update',
                      style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                // Confirmation Message
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        'Are you sure you want to mark this order as "$statusText"?',
                        style: TextStyle(fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 20),
                      // Action Buttons for confirming or cancelling
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green, // Confirm
                              minimumSize: Size(120, 50),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              onUpdateStatus(
                                  order.id.toString(), statusValue, '');
                            },
                            child: Text('Confirm',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 18)),
                          ),
                          SizedBox(width: 20),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red, // Cancel
                              minimumSize: Size(120, 50),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            child: Text('Cancel',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 18)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPaymentDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true, // Prevent closing by tapping outside
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent, // Make background transparent
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 38, 162, 173),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(width: 20),
                      Container(
                        decoration: BoxDecoration(),
                        child: Center(
                          child: Text(
                            'Payment Methods',
                            style: TextStyle(
                                fontSize: 22,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      Container(
                        child: IconButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            icon: Icon(
                              Icons.close,
                              color: const Color.fromARGB(255, 251, 180, 180),
                            )),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Image.asset("images/payment_methods.png"),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          backgroundColor: Colors.orange,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();

                          _showCashOnDeliveryConfirmationDialog(context);
                        },
                        icon: const Icon(
                          Icons.money_outlined,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Cash Payment',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          backgroundColor: Colors.orange,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (context) {
                              return QrPaymentPage(
                                totalamount: order.invoiceTotal.toString(),
                                orderId: order.id.toString(),
                                name: order.shippingAddress!.name.toString(),
                                address:
                                    order.shippingAddress!.address.toString(),
                                phone: order.shippingAddress!.phone.toString(),
                              );
                              // return OnlinePaymentPage(
                              //   totalamount: order.invoiceTotal.toString(),
                              //   orderId: order.id.toString(),
                              //   name: order.shippingAddress!.name.toString(),
                              //   address:
                              //       order.shippingAddress!.address.toString(),
                              //   phone: order.shippingAddress!.phone.toString(),
                              // );
                            },
                          ));
                        },
                        icon: const Icon(
                          Icons.qr_code_scanner,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'UPI Payment',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          backgroundColor: Colors.orange,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();

                          _showPayLaterConfirmationDialog(context);
                        },
                        icon: const Icon(
                          Icons.money_outlined,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Pay later (credit payment)',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // ElevatedButton.icon(
                      //   style: ElevatedButton.styleFrom(
                      //     shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(10.0),
                      //     ),
                      //     backgroundColor: Colors.orange,
                      //     minimumSize: const Size.fromHeight(50),
                      //   ),
                      //   onPressed: () {
                      //     Navigator.of(context).pop();
                      //   },
                      //   icon: const Icon(
                      //     Icons.credit_card,
                      //     color: Colors.white,
                      //   ),
                      //   label: const Text(
                      //     'Credit/Debit Card',
                      //     style: TextStyle(color: Colors.white, fontSize: 18),
                      //   ),
                      // ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCashOnDeliveryConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Center(
                    child: Text(
                      'Confirm Payment',
                      style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                // Confirmation Message
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        'Has the payment been received for this order?',
                        style: TextStyle(fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                minimumSize: Size.fromHeight(50),
                                backgroundColor:
                                    Colors.green, // Confirm Payment
                              ),
                              onPressed: () {
                                onUpdateStatus(order.id.toString(), "5",
                                    'cash on delivery');
                                // Pop the confirmation dialog
                                Navigator.of(context).pop();
                              },
                              child: Text('Confirm',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                minimumSize: Size.fromHeight(50),
                                backgroundColor: Colors.red, // Cancel
                              ),
                              onPressed: () {
                                Navigator.of(context)
                                    .pop(); // Close the confirmation dialog
                              },
                              child: Text('Cancel',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPayLaterConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Center(
                    child: Text(
                      'Confirm Payment',
                      style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                // Confirmation Message
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        'Payment for this order will be made later. Are you sure you want to proceed?. The order will be marked as "Credit Payment"and "paid". You can collect the payment later.',
                        style: TextStyle(fontSize: 18),
                        textAlign: TextAlign.justify,
                      ),
                      SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                minimumSize: Size.fromHeight(50),
                                backgroundColor:
                                    Colors.green, // Confirm Payment
                              ),
                              onPressed: () {
                                onUpdateStatus(
                                    order.id.toString(), "5", 'credit payment');
                                // Pop the confirmation dialog
                                Navigator.of(context).pop();
                              },
                              child: Text('Confirm',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                minimumSize: Size.fromHeight(50),
                                backgroundColor: Colors.red, // Cancel
                              ),
                              onPressed: () {
                                Navigator.of(context)
                                    .pop(); // Close the confirmation dialog
                              },
                              child: Text('Cancel',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddressRow(String label, String value) {
    const valueStyle = TextStyle(color: Colors.grey, fontSize: 14);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:- '),
          const Spacer(),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color statusColor = Colors.white;
    final address = order.shippingAddress;

    switch (order.deliveryStatus.toString()) {
      case 'confirmed':
        statusColor = Colors.blue;
        break;
      case 'picked_up':
        statusColor = Colors.yellow;
        break;
      case 'on_the_way':
        statusColor = Colors.orange;
        break;
      case 'delivered':
        statusColor = Colors.green;
        break;
      case 'cancelled':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey.shade300;
    }
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Order Details'),
                  order.invoiceImage.toString() == ''
                      ? SizedBox.shrink()
                      : TextButton.icon(
                          onPressed: () {
                            final List<String> extractedUrls =
                                parseUrlsFromJsonString(order.invoiceImage);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => AttachmentListPage(
                                      fileUrls: extractedUrls)),
                            );
                          },
                          icon: Icon(Icons.attach_file_outlined),
                          label: Text(
                            "View Invoice",
                            style: TextStyle(color: Colors.blue),
                          ))
                ],
              ),
              content: SingleChildScrollView(
                child: Container(
                  width: MediaQuery.of(context).size.width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Order Code',
                                  style: TextStyle(fontSize: 13)),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: EdgeInsets.all(8),
                                // FIX: Provide default value for nullable `code`
                                child: Text(order.code.toString(),
                                    style: TextStyle(color: Colors.grey)),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Order Id', style: TextStyle(fontSize: 13)),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: EdgeInsets.all(8),
                                child: Text(order.id.toString(),
                                    style: TextStyle(color: Colors.grey)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Created Date',
                                  style: TextStyle(fontSize: 13)),
                              // FIX: Provide default value for nullable `date`
                              Text(
                                order.createdAt.toString(),
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Updated Date',
                                  style: TextStyle(fontSize: 13)),
                              // FIX: Provide default value for nullable `date`
                              Text(
                                order.updatedAt.toString(),
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Payment', style: TextStyle(fontSize: 13)),
                              // FIX: Provide default value for nullable `paymentType`
                              Text(order.paymentType!,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Delivery Status',
                                  style: TextStyle(fontSize: 13)),
                              // FIX: Provide default value for nullable `deliveryStatus`
                              Text(order.deliveryStatus.toString(),
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Payment',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Chip(
                                label: Text(
                                  // FIX: Provide default value for nullable `paymentStatus`
                                  order.paymentStatus!,
                                  style: TextStyle(
                                    color: order.paymentStatus == 'paid'
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
                                        : Theme.of(context).colorScheme.onError,
                                  ),
                                ),
                                avatar: Icon(
                                  order.paymentStatus == 'paid'
                                      ? Icons.check_circle
                                      : Icons.cancel_outlined,
                                  color: order.paymentStatus == 'paid'
                                      ? Colors.green
                                      : Theme.of(context).colorScheme.error,
                                  size: 20,
                                ),
                                backgroundColor: order.paymentStatus == 'paid'
                                    ? Colors.greenAccent.shade100
                                    : Colors.redAccent.shade100,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 0),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Payment Method',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                order.paymentDetails.toString() == 'null' ||
                                        order.paymentDetails.toString() == ''
                                    ? 'N/A'
                                    : order.paymentDetails.toString(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding:
                            EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Order Package details",
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            TextButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => Packagedetailspage(
                                      details: order
                                          .orderDetails!, // Use the null-aware operator here
                                    ),
                                  ),
                                );
                              },
                              iconAlignment: IconAlignment.end,
                              icon: Icon(Icons.inventory_2,
                                  color: Colors.blueAccent, size: 20),
                              label: Text(
                                "View",
                                style: TextStyle(
                                  color: Colors.blueAccent,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(bottom: 1.0),
                              child: Text("Address",
                                  style: TextStyle(color: Colors.grey)),
                            ),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  _buildAddressRow(
                                      'Name', address?.name ?? 'N/A'),
                                  _buildAddressRow(
                                      'Address',
                                      (address?.address ?? 'N/A')
                                          .replaceAll(',', ',\n')),
                                  _buildAddressRow(
                                      'City',
                                      address?.citynew?.toString() ??
                                          address?.city?.toString() ??
                                          'N/A'),
                                  _buildAddressRow(
                                      'State',
                                      address?.state?.toString() != "19"
                                          ? address?.state?.toString() ?? 'N/A'
                                          : "kerala"),
                                  _buildAddressRow(
                                      'Country',
                                      address?.country?.toString() != "101"
                                          ? address?.country?.toString() ??
                                              'N/A'
                                          : "India"),
                                  _buildAddressRow(
                                      'Phone', address?.phone ?? 'N/A'),
                                  _buildAddressRow('Postal Code',
                                      address?.postalCode ?? 'N/A'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 15),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8.0, horizontal: 8),
                          child: Row(
                            children: [
                              Text('Total Amount',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              Spacer(),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    if (order.invoiceTotal != null &&
                                        order.invoiceTotal.toString() != '' &&
                                        order.invoiceTotal != 0)
                                      TextSpan(
                                        text: "₹ ",
                                        style: TextStyle(
                                          color: Colors.orange,
                                          fontSize: 26,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    TextSpan(
                                        text: order.invoiceTotal == null ||
                                                order.invoiceTotal.toString() ==
                                                    '' ||
                                                order.invoiceTotal == 0
                                            ? "Invoice Not Generated"
                                            : "${order.invoiceTotal.toString()}",
                                        style: TextStyle(
                                          color: order.invoiceTotal == null ||
                                                  order.invoiceTotal
                                                          .toString() ==
                                                      '' ||
                                                  order.invoiceTotal == 0
                                              ? Colors.red
                                              : Colors.orange,
                                          fontSize:
                                              order.invoiceTotal == null ||
                                                      order.invoiceTotal
                                                              .toString() ==
                                                          '' ||
                                                      order.invoiceTotal == 0
                                                  ? 12
                                                  : 26,
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      order.invoiceTotal == null ||
                              order.invoiceTotal.toString() == '' ||
                              order.invoiceTotal == 0
                          ? Container(
                              margin: EdgeInsets.symmetric(vertical: 8),
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.yellow[100],
                                borderRadius: BorderRadius.circular(8),
                                border:
                                    Border.all(color: Colors.amber, width: 1),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline,
                                      color: Colors.amber[900]),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'If Invoice is not generated, please contact the admin for assistance. \Please verify all order the before proceeding with delivery status updates.',
                                      style: TextStyle(
                                        color: Colors.amber[900],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : SizedBox.shrink(),
                      SizedBox(height: 10),
                      Center(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MapNavigationPage(
                                  data: order,
                                  destination: (() {
                                    return LatLng(
                                      order.shippingAddress!.latitude ?? 0.0,
                                      order.shippingAddress!.longitude ?? 0.0,
                                    );
                                  })(),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.navigation_rounded),
                          label: const Text('Location'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Card(
          color: Colors.white,
          elevation: 10,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            width: MediaQuery.of(context).size.width,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey, width: 0.2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Order Code', style: TextStyle(fontSize: 15)),
                          SizedBox(width: 40),
                          // FIX: Provide default value
                          Text(order.code!,
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                      SizedBox(width: 30),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Date', style: TextStyle(fontSize: 15)),
                          SizedBox(width: 40),
                          Text(order.createdAt.toString(),
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.person_pin_rounded,
                          color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Customer Name', style: TextStyle(fontSize: 15)),
                      SizedBox(width: 10),
                      Text(order.shippingAddress?.name ?? 'N/A',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.phone_android, color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Customer Contact', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 10),
                      Text(order.shippingAddress?.phone.toString() ?? 'N/A',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.money_rounded, color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Payment Status', style: TextStyle(fontSize: 15)),
                      SizedBox(width: 10),
                      Row(
                        children: [
                          // FIX: Provide default value
                          Text(order.paymentStatus!,
                              style: TextStyle(color: Colors.grey)),
                          SizedBox(width: 5),
                          Icon(
                              order.paymentStatus == 'paid'
                                  ? Icons.check_circle
                                  : Icons.cancel_outlined,
                              color: order.paymentStatus == 'paid'
                                  ? Colors.green
                                  : Colors.red),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.calendar_month, color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Total Amount', style: TextStyle(fontSize: 15)),
                      SizedBox(width: 25),
                      // FIX: Provide default value and format
                      Text(
                          order.invoiceTotal == null ||
                                  order.invoiceTotal.toString() == '' ||
                                  order.invoiceTotal == 0
                              ? "Invoice Not Generated"
                              : "₹ ${order.invoiceTotal.toString()}",
                          style: TextStyle(
                              color: order.invoiceTotal == null ||
                                      order.invoiceTotal.toString() == '' ||
                                      order.invoiceTotal == 0
                                  ? Colors.red
                                  : Colors.orange)),
                    ],
                  ),
                  SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text('Delivery Status  :',
                          style: TextStyle(color: Colors.black)),
                      SizedBox(width: 20),
                      InkWell(
                        onTap: () {
                          if (order.deliveryStatus == 'confirmed') {
                            _showVerificationDialog(context, "picked_up", "3");
                          } else {
                            _handleReject(context);
                          }
                        },
                        child: Container(
                          height: 43,
                          width: 140,
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            // FIX: Provide default value
                            child: Text(order.deliveryStatus!,
                                style: TextStyle(color: Colors.black)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
