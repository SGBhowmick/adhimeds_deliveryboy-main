import 'dart:convert';

import 'package:adhimedsdeliveryboy/orderapimodel.dart'; // Make sure this path is correct
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NewOrdersBody extends StatefulWidget {
  @override
  _NewOrdersBodyState createState() => _NewOrdersBodyState();
}

class _NewOrdersBodyState extends State<NewOrdersBody> {
  List<Datum> orders = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? userId = prefs.getInt('userId');
      if (userId == null) {
        throw Exception("User ID not found in SharedPreferences.");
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
        // Now using the new, robust model
        final orderResponse = orderresponseFromJson(response.body);
        if (mounted) {
          setState(() {
            orders = orderResponse.data!
                .where((order) => order.status == '1')
                .toList();
            isLoading = false;
          });
        }
      } else {
        throw Exception('Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = 'Error fetching orders: $e';
        });
      }
    }
  }

  void updateOrderStatus(String orderId, String status) async {
    print('Updating order status for Order ID: $orderId, Status: $status');
    try {
      final response = await http.post(
        Uri.parse('https://adhimeds.in/api/v2/orderstatuschange'),
        headers: {
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          'System-Key':
              '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
        },
        body: jsonEncode({
          'orderid': orderId,
          'status': status,
        }),
      );

      if (response.statusCode == 200) {
        Fluttertoast.showToast(
          msg: status == "2" ? "Order accepted" : "Order cancelled",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
        );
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
          SizedBox(height: 10),
          Text('currently no new orders available'),
        ],
      ));
    }

    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: RefreshIndicator(
        onRefresh: fetchOrders,
        child: ListView.builder(
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return OrderCard(order: order, onUpdateStatus: updateOrderStatus);
          },
        ),
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final Datum order;
  final Function(String, String) onUpdateStatus;

  OrderCard({required this.order, required this.onUpdateStatus});

  void _handleAccept() {
    onUpdateStatus(order.id.toString(), "2");
  }

  void _handleReject(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Cancel Order'),
          content: Text('Are you sure you want to reject this order?'),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
                onUpdateStatus(order.id.toString(), "6");
              },
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime dateTime) {
    return DateFormat('dd-MM-yyyy').format(dateTime);
  }

  String _formattime(DateTime dateTime) {
    return DateFormat("hh:mm a").format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                'Order Details',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              content: SingleChildScrollView(
                child: Container(
                  width: MediaQuery.of(context).size.width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text('Order Code',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ),
                      Text(
                        order.code.toString(),
                        style: TextStyle(color: Colors.grey),
                      ),
                      SizedBox(height: 10),

                      // Date
                      Row(
                        children: [
                          Text(
                            'Date: ',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const Spacer(),
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _formatDate(order.createdAt!),
                              style:
                                  TextStyle(color: Colors.black, fontSize: 12),
                            ),
                          ),
                          SizedBox(width: 10),
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _formattime(order.createdAt!),
                              style:
                                  TextStyle(color: Colors.black, fontSize: 12),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text('Payment Type',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium),
                              ),
                              Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    order.paymentType ?? 'N/A',
                                    style: TextStyle(
                                        color: Colors.grey, fontSize: 12),
                                  )),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text('Delivery Status',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium),
                              ),
                              Container(
                                padding: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  order.deliveryStatus ?? 'N/A',
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 10),

                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Payment',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              Row(
                                children: [
                                  Text(order.paymentStatus ?? 'N/A',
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
                          Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Shipment',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              Text(
                                order.shippingType!,
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),

                      SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                            color: Colors.grey[200],
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 8.0, bottom: 4.0),
                              child: Text("Address",
                                  style: TextStyle(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.bold)),
                            ),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8)),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Name: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      // FIX: Direct, safe access
                                      Text(
                                        order.shippingAddress!.name ?? 'N/A',
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Address: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      Expanded(
                                        child: Text(
                                          textAlign: TextAlign.right,
                                          order.shippingAddress!.address
                                                  ?.replaceAll(',', ',\n') ??
                                              'N/A',
                                          style: TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "City: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      Text(
                                        order.shippingAddress!.citynew
                                                    .toString() !=
                                                'null'
                                            ? 'N/A'
                                            : order.shippingAddress!.city
                                                .toString(),
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "State: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      // FIX: Direct, safe access
                                      Text(
                                        order.shippingAddress!.state
                                                    .toString() !=
                                                '19'
                                            ? order.shippingAddress!.state
                                                .toString()
                                            : "Kerala",
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Country: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      // FIX: Direct, safe access
                                      Text(
                                        order.shippingAddress!.country
                                                    .toString() !=
                                                '101'
                                            ? order.shippingAddress!.country
                                                .toString()
                                            : "India",
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Phone: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      Text(
                                        order.shippingAddress!.phone ?? 'N/A',
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Postal Code: ",
                                        style:
                                            TextStyle(color: Colors.blueGrey),
                                      ),
                                      // FIX: Direct, safe access
                                      Text(
                                        order.shippingAddress!.postalCode ??
                                            'N/A',
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 15),

                      Row(
                        children: [
                          Text('Total Amount',
                              style: Theme.of(context).textTheme.bodyMedium),
                          Spacer(),
                          RichText(
                            text: TextSpan(
                              children: [
                                if (order.invoiceTotal.toString() != '' &&
                                    order.invoiceTotal != 0.0)
                                  TextSpan(
                                    text: "₹ ",
                                    style: TextStyle(
                                      color: Colors.orange,
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                TextSpan(
                                    text: order.invoiceTotal.toString() == '' ||
                                            order.invoiceTotal == 0.0
                                        ? "Invoice Not Generated"
                                        : "${order.invoiceTotal.toString()}",
                                    style: TextStyle(
                                      color:
                                          order.invoiceTotal.toString() == '' ||
                                                  order.invoiceTotal == 0.0
                                              ? Colors.red
                                              : Colors.orange,
                                      fontSize:
                                          order.invoiceTotal.toString() == '' ||
                                                  order.invoiceTotal == 0.0
                                              ? 12
                                              : 26,
                                    )),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      order.invoiceTotal.toString() == '' ||
                              order.invoiceTotal == 0.0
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
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Card(
          color: Colors.white,
          elevation: 10,
          child: Container(
            width: MediaQuery.of(context).size.width,
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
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
                          Row(
                            children: [
                              Text('Order Code',
                                  style: TextStyle(fontSize: 15)),
                            ],
                          ),
                          SizedBox(width: 40),
                          Text(order.code.toString(),
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                      SizedBox(width: 30),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('Date', style: TextStyle(fontSize: 15)),
                            ],
                          ),
                          SizedBox(width: 40),
                          Text(
                              order.createdAt != null
                                  ? _formatDate(order.createdAt!)
                                  : 'N/A',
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
                      Text(order.shippingAddress!.name.toString(),
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.money_rounded, color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Payment Status', style: TextStyle(fontSize: 15)),
                      SizedBox(width: 10),
                      Row(
                        children: [
                          Text(order.paymentStatus.toString(),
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
                  Row(
                    children: [
                      Icon(Icons.account_balance_wallet,
                          color: Colors.grey, size: 20),
                      SizedBox(width: 10),
                      Text('Total Amount', style: TextStyle(fontSize: 15)),
                      SizedBox(width: 25),
                      Text(
                          order.invoiceTotal.toString() == '' ||
                                  order.invoiceTotal == 0
                              ? "Invoice Not Generated"
                              : "₹ ${order.invoiceTotal.toString()}",
                          style: TextStyle(
                              color: order.invoiceTotal.toString() == '' ||
                                      order.invoiceTotal == 0
                                  ? Colors.red
                                  : Colors.orange)),
                    ],
                  ),
                  SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _handleAccept,
                          child: Container(
                            height: 43,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text('ACCEPT',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _handleReject(context),
                          child: Container(
                            height: 43,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text('REJECT',
                                  style: TextStyle(color: Colors.white)),
                            ),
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
