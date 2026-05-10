import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OrderDetails extends StatefulWidget {
  @override
  State<OrderDetails> createState() => _OrderDetailsState();
}

class _OrderDetailsState extends State<OrderDetails> {
  bool _isLoading = false;
  Map<String, dynamic> _orderDetails = {};

  @override
  void initState() {
    super.initState();
    _fetchOrderDetails();
    _parseShippingAddress();
  }

  Future<void> _fetchOrderDetails() async {
    setState(() {
      _isLoading = true;
    });

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId');

    final response = await http.post(
      Uri.parse('https://adhimeds.in/api/v2/vendororderlist'),
      headers: {
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        'System-Key':
            '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
      },
      body: jsonEncode({'vendorid': userId.toString()}),
    );

    if (response.statusCode == 200) {
      print(response.body);

      final Map<String, dynamic> responseData = jsonDecode(response.body);
      final List<dynamic> data = responseData['data'];

      setState(() {
        _orderDetails = data.isNotEmpty ? data[0] : {};
        _isLoading = false;
      });
    } else {
      print('Failed to fetch order details: ${response.statusCode}');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic> _parseShippingAddress() {
    if (_orderDetails.containsKey('shipping_address')) {
      final String shippingAddressJson =
          _orderDetails['shipping_address'] ?? '{}';
      return jsonDecode(shippingAddressJson);
    }
    return {};
  }

  Future<void> _updateOrderStatus(String status) async {
    final response = await http.post(
      Uri.parse('https://adhimeds.in/api/v2/orderstatuschange'),
      headers: {
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        'System-Key':
            '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
      },
      body: jsonEncode({
        'orderid': _orderDetails['id'],
        'status': status.toString(),
      }),
    );

    if (response.statusCode == 200) {
      print(response.body);

      _fetchOrderDetails();
    } else {
      print('Failed to update order status: ${response.statusCode}');
    }
  }

  Future<void> _showStatusPopup(BuildContext context) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Status'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                GestureDetector(
                  onTap: () {
                    _updateOrderStatus('2');
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Accept'),
                  ),
                ),
                SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    _updateOrderStatus('3');
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Picked Up'),
                  ),
                ),
                SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    _updateOrderStatus('4');
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('On The Way'),
                  ),
                ),
                SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    _updateOrderStatus('5');
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Delivered'),
                  ),
                ),
                SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    _updateOrderStatus('6');
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Reject'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Color containerColor;
    switch (_orderDetails['delivery_status']) {
      case 'confirmed':
        containerColor = Colors.blue;
        break;
      case 'picked_up':
        containerColor = Colors.orange;
        break;
      case 'on_the_way':
        containerColor = Colors.yellow;
        break;
      case 'delivered':
        containerColor = Colors.green;
        break;
      case 'cancelled':
        containerColor = Colors.red;
        break;
      default:
        containerColor = Colors.grey;
    }

    print('Delivery Status: ${_orderDetails['delivery_status']}');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Order Details',
          style: TextStyle(color: Color.fromARGB(255, 100, 16, 44)),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
              color: Color.fromARGB(255, 100, 16, 44),
              strokeWidth: 2,
            ))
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
                                      _orderDetails['code'] ?? '',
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
                                      _orderDetails['date'].toString(),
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
                                              _orderDetails['payment_status'],
                                              style:
                                                  TextStyle(color: Colors.grey),
                                            ),
                                            SizedBox(
                                              width: 10,
                                            ),
                                            _orderDetails['payment_status'] ==
                                                    'paid'
                                                ? Icon(Icons.check_circle,
                                                    color: Colors.green,
                                                    size: 20)
                                                : Icon(Icons.cancel,
                                                    color: Colors.red,
                                                    size: 20),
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
                                    _buildAddressText('Name: ',
                                        _parseShippingAddress()['name']),
                                    _buildAddressText('Email: ',
                                        _parseShippingAddress()['email']),
                                    _buildAddressText('Address: ',
                                        _parseShippingAddress()['address']),
                                    _buildAddressText('City: ',
                                        _parseShippingAddress()['city']),
                                    _buildAddressText('Country: ',
                                        _parseShippingAddress()['country']),
                                    _buildAddressText('Phone: ',
                                        _parseShippingAddress()['phone']),
                                    _buildAddressText('Post Code: ',
                                        _parseShippingAddress()['postal_code']),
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
                                      _orderDetails['shipping_type'],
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
                                      _orderDetails['payment_type'],
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    SizedBox(
                                      height: 10,
                                    ),
                                    Text(
                                      _orderDetails['grand_total'].toString(),
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      '',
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
                                GestureDetector(
                                  onTap: () {
                                    _showStatusPopup(context);
                                  },
                                  child: Row(
                                    children: [
                                      Text('Delivery Status'),
                                      SizedBox(
                                        width: 20,
                                      ),
                                      Container(
                                        height: 40,
                                        width: 150,
                                        color: containerColor,
                                        child: Center(
                                          child: Text(
                                              _orderDetails['delivery_status']),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: 10,
                                ),
                                // GestureDetector(
                                //       onTap: () {
                                //                         _showStatusPopup1(context);
                                //                       },
                                //   child: Row(
                                //     children: [
                                //       Text('Payment Status'),
                                //       SizedBox(width: 20,),
                                //       Container(height: 40, width: 150, color: Colors.green,
                                //       child: Center(
                                //         child: Text(_orderDetails['payment_status']),
                                //       ),),
                                //     ],
                                //   ),
                                // ),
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
