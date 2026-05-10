import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class OrderDetails extends StatefulWidget {
  final Map<String, dynamic> orderDetails;

  const OrderDetails({Key? key, required this.orderDetails}) : super(key: key);

  @override
  State<OrderDetails> createState() => _OrderDetailsState();
}

class _OrderDetailsState extends State<OrderDetails> {
  Map<String, dynamic> _shippingAddress = {};
  bool _loading = false;
  final Map<int, String> statusLabels = {
    0: 'Pending',
    1: 'Confirmed',
    2: 'Picked Up',
    3: 'On The Way',
    4: 'Delivered',
    5: 'Cancel',
  };
  void _showPaymentStatusDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Payment Status'),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                _buildPaymentStatusOption('Paid', '1'),
                _buildPaymentStatusOption('Unpaid', '0'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentStatusOption(String status, String code) {
    return ListTile(
      title: Text(status),
      onTap: () {
        _updatePaymentStatus(code);
        Navigator.of(context).pop();
      },
    );
  }

  Future<void> _updatePaymentStatus(String statusCode) async {
    final response = await http.post(
      Uri.parse('https://adhimeds.in/api/v2/orderstatuschange'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        'System-Key':
            '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
      },
      body: jsonEncode(<String, dynamic>{
        'orderid': widget.orderDetails['code'],
        'status': widget.orderDetails['delivery_status'],
        'paymentstatus': statusCode,
      }),
    );

    if (response.statusCode == 200) {
      print(response.body);

      setState(() {
        widget.orderDetails['payment_status'] = statusCode;
      });
    } else {
      throw Exception('Failed to update payment status');
    }
  }

  @override
  void initState() {
    super.initState();
    _parseShippingAddress();
  }

  void _parseShippingAddress() {
    final String shippingAddressString =
        widget.orderDetails['shipping_address'];
    final Map<String, dynamic> shippingAddress =
        json.decode(shippingAddressString);
    setState(() {
      _shippingAddress = shippingAddress;
    });
  }

  void _showDeliveryStatusDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Delivery Status'),
          content: SingleChildScrollView(
            child: ListBody(
              children: statusLabels.entries.map((entry) {
                return _buildStatusOption(entry.value, entry.key);
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusOption(String status, int code) {
    return ListTile(
      title: Text(status),
      onTap: () {
        _updateDeliveryStatus(code);
        Navigator.of(context).pop();
      },
    );
  }

  Future<void> _updateDeliveryStatus(int statusCode) async {
    final response = await http.post(
      Uri.parse('https://adhimeds.in/api/v2/orderstatuschange'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        'System-Key':
            '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
      },
      body: jsonEncode(<String, dynamic>{
        'orderid': widget.orderDetails['code'],
        'status': statusCode.toString(),
        'paymentstatus': '0',
      }),
    );

    if (response.statusCode == 200) {
      print(response.body);

      setState(() {
        widget.orderDetails['delivery_status'] =
            statusLabels[statusCode] ?? 'Unknown';
      });
    } else {
      throw Exception('Failed to update delivery status');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Order Details',
          style: TextStyle(color: Color.fromARGB(255, 100, 16, 44)),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    SizedBox(
                      height: 20,
                    ),
                    Container(
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey, width: 0.5),
                          borderRadius: BorderRadius.circular(8)),
                      height: 550,
                      width: 340,
                      child: Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order Code',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      widget.orderDetails['code'],
                                      style: TextStyle(
                                          color: Colors.red, fontSize: 13),
                                    ),
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Text(
                                      'Order Date',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      widget.orderDetails['date'].toString(),
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Payment Status',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600)),
                                        SizedBox(width: 10),
                                        Row(
                                          children: [
                                            Text(
                                              widget.orderDetails[
                                                          'payment_status'] ==
                                                      '1'
                                                  ? 'Paid'
                                                  : 'Unpaid',
                                              style:
                                                  TextStyle(color: Colors.grey),
                                            ),
                                            SizedBox(
                                              width: 10,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Text(
                                      'Shipping Address',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    _buildAddressText(
                                        'Name: ', _shippingAddress['name']),
                                    _buildAddressText(
                                        'Email: ', _shippingAddress['email']),
                                    _buildAddressText('Address: ',
                                        _shippingAddress['address']),
                                    _buildAddressText(
                                        'City: ', _shippingAddress['city_new']),
                                    _buildAddressText('Country: ',
                                        _shippingAddress['country']),
                                    _buildAddressText(
                                        'Phone: ', _shippingAddress['phone']),
                                    _buildAddressText('Post Code: ',
                                        _shippingAddress['postal_code']),
                                  ],
                                ),
                                Spacer(),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Shipping Method',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      widget.orderDetails['shipping_type'],
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    SizedBox(
                                      height: 20,
                                    ),
                                    Text(
                                      'Payment Method',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      widget.orderDetails['payment_type'],
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Text(
                                      'Total Amount',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      widget.orderDetails['grand_total']
                                          .toString(),
                                      style: TextStyle(
                                          color: Colors.red, fontSize: 25),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 20,
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text('Delivery Status'),
                                    SizedBox(
                                      width: 20,
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        _showDeliveryStatusDialog();
                                      },
                                      child: Container(
                                        height: 40,
                                        width: 150,
                                        color: Colors.green,
                                        child: Center(
                                          child: Text(widget
                                              .orderDetails['delivery_status']),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(
                                  height: 10,
                                ),
                                Row(
                                  children: [
                                    Text('Payment Status'),
                                    SizedBox(width: 20),
                                    GestureDetector(
                                      onTap: () {
                                        _showPaymentStatusDialog();
                                      },
                                      child: Container(
                                        height: 40,
                                        width: 150,
                                        color: widget.orderDetails[
                                                    'payment_status'] ==
                                                '1'
                                            ? Colors.green
                                            : Colors.red,
                                        // Change color to green if paid, red if unpaid
                                        child: Center(
                                          child: Text(
                                            widget.orderDetails[
                                                        'payment_status'] ==
                                                    '1'
                                                ? 'Paid'
                                                : 'Unpaid',
                                            style:
                                                TextStyle(color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 20,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

Widget _buildAddressText(String label, String? value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(color: Colors.grey),
      ),
      Text(
        value != null ? value.replaceAll(',', '\n') : 'N/A',
        style: TextStyle(color: Colors.grey),
      ),
    ],
  );
}
