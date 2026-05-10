import 'dart:convert';

import 'package:adhimedsdeliveryboy/dashboarddata.dart' hide Datum;
import 'package:adhimedsdeliveryboy/login.dart';
import 'package:adhimedsdeliveryboy/mydelivery2.dart';
// This import brings in your models and the fixed OrderCard
import 'package:adhimedsdeliveryboy/neworder.dart';
import 'package:adhimedsdeliveryboy/orderapimodel.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late SharedPreferences _prefs;
  String _userName = '';
  String _userId = '';
  String _userEmail = '';
  String avatar = '';
  // 1. Use the strongly-typed list
  List<Datum> orders = [];
  bool isLoading = true;
  String errorMessage = '';

  int pendingCount = 0;
  int deliveredCount = 0;
  double totalCollectedEarnings = 0;
  int totalOrdersCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    fetchOrders();
  }

  Future<void> _loadUserData() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = _prefs.getString('userName') ?? '';
      _userEmail = _prefs.getString('userEmail') ?? '';
      avatar = _prefs.getString('avatar') ?? '';
      _userId = _prefs.getInt('userId').toString();
    });
  }

  void _logOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          content: Text(
            "Are you sure you want to LogOut?",
            style: TextStyle(color: Colors.black, fontSize: 20),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                "CANCEL",
                style:
                    TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: () async {
                await _performLogout(context);
              },
              child: Text(
                "LOGOUT",
                style:
                    TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performLogout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => Login()),
    );
  }

  Future<void> fetchOrders() async {
    setState(() {
      isLoading = true; // Set loading true at the start of fetch
    });
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? userId = prefs.getInt('userId');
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
        print('success');
        print(response.body);

        // Parse the response using your generated function
        final orderResponse = orderresponseFromJson(response.body);
        final List<Datum> allOrders = orderResponse.data!;

        setState(() {
          // Filter using the object's properties
          orders = allOrders.where((order) => order.status == '1').toList();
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

  void updateOrderStatus(String orderId, String status) async {
    print('Updating order status for Order ID: $orderId, Status: $status');
    try {
      final response = await http.post(
        // Note: Using the endpoint from this file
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
        print(response.body);

        Fluttertoast.showToast(
          msg: status == "2" ? "Order accepted" : "Order cancelled",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
        );
        fetchOrders(); // Refresh the list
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
    return WillPopScope(
      onWillPop: () async {
        return true;
      },
      child: Scaffold(
          appBar: AppBar(
              title: Text(
                'Dashboard',
                style: TextStyle(color: Colors.black),
              ),
              leading: Builder(
                builder: (BuildContext context) {
                  return IconButton(
                    icon: Icon(Icons.menu, color: Colors.black),
                    onPressed: () {
                      Scaffold.of(context).openDrawer();
                    },
                  );
                },
              ),
              backgroundColor: Colors.white),
          drawer: Drawer(
            backgroundColor: Colors.white,
            child: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.6),
                          borderRadius: BorderRadius.only(
                            bottomRight: Radius.circular(30),
                          )),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 30,
                          ),
                          Container(
                            decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.green,
                                  width: 3,
                                ),
                                shape: BoxShape.circle),
                            child: CircleAvatar(
                                radius: 35,
                                backgroundColor: Colors.green,
                                backgroundImage: avatar.isNotEmpty
                                    ? NetworkImage(avatar)
                                    : null,
                                child:
                                    avatar.isEmpty ? Icon(Icons.person) : null),
                          ),
                          SizedBox(
                            width: 20,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _userName,
                                style: TextStyle(
                                    fontSize: 20, color: Colors.black),
                              ),
                              Text(
                                "UID: #${_userId}",
                                style: TextStyle(
                                    fontSize: 10, color: Colors.black54),
                              ),
                              Text(
                                _userEmail,
                                style: TextStyle(
                                    fontSize: 10, color: Colors.black),
                              )
                            ],
                          )
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 20,
                    ),
                    ListTile(
                      title: Row(
                        children: [
                          Image.asset(
                            'images/dashboard.png',
                            height: 30,
                            color: Colors.green,
                          ),
                          SizedBox(
                            width: 13,
                          ),
                          Text(
                            'Dashboard',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      onTap: () {
                        // Already on dashboard, maybe just pop the drawer
                        Navigator.of(context).pop();
                      },
                    ),
                    ListTile(
                      title: Row(
                        children: [
                          Image.asset(
                            'images/completed.webp',
                            height: 20,
                            color: Colors.green,
                          ),
                          SizedBox(
                            width: 13,
                          ),
                          Text(
                            'My Orders',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => MyDelivery2()));
                      },
                    ),
                    ListTile(
                      title: Row(
                        children: [
                          Image.asset(
                            'images/logout.webp',
                            height: 20,
                            color: Colors.red,
                          ),
                          SizedBox(
                            width: 13,
                          ),
                          Text(
                            'LogOut',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      onTap: () {
                        _logOut(context);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              DashboardCountsFetcher(
                onDataFetched: (pendingCount, deliveredCount,
                    totalCollectedEarnings, totalOrdersCount) {
                  // Use setState if the widget is already built
                  if (mounted) {
                    setState(() {
                      this.pendingCount = pendingCount;
                      this.deliveredCount = deliveredCount;
                      this.totalCollectedEarnings = totalCollectedEarnings;
                      this.totalOrdersCount = totalOrdersCount;
                    });
                  }
                },
              ),
              Container(
                // Reduced height to be more flexible
                // height: 380,
                width: double.infinity,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(21.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: dashcard(
                                'images/truck.webp',
                                "Completed Delivery",
                                deliveredCount.toString(),
                                Colors.green,
                                Colors.green.withOpacity(0.3)),
                          ),
                          SizedBox(
                            width: 15,
                          ),
                          Expanded(
                            child: dashcard(
                                'images/time.webp',
                                "Pending Delivery",
                                pendingCount.toString(),
                                Colors.pink,
                                Colors.pink.withOpacity(0.2)),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 20,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: dashcard(
                                'images/truck.webp',
                                'Total Collected',
                                "₹${totalCollectedEarnings.toStringAsFixed(2)}",
                                Colors.orange,
                                Colors.orange.withOpacity(0.2)),
                          ),
                          SizedBox(
                            width: 15,
                          ),
                          Expanded(
                            child: dashcard(
                                "images/ro.webp",
                                "Total Orders",
                                totalOrdersCount.toString(),
                                Colors.blue,
                                Colors.blue.withOpacity(0.2)),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  color: Colors.white,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'New Orders',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                          ),
                          SizedBox(height: 10),
                          // 4. The UI now correctly handles the typed list
                          if (isLoading)
                            Padding(
                              padding: const EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                  color: Colors.green),
                            )
                          else if (orders.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(60.0),
                              child: Column(
                                children: [
                                  Image.asset(
                                    'images/no.png',
                                    height: 50,
                                  ),
                                  Text(
                                    'No new orders available',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                ],
                              ),
                            )
                          else
                            Column(
                              children: orders
                                  .map((order) => OrderCard(
                                        order: order,
                                        onUpdateStatus: updateOrderStatus,
                                      ))
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: CustomBottomNavigationBar(
            currentIndex: 0,
            onTap: (int index) {
              if (index == 1) {
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (context) => MyDelivery2()));
              }
            },
          )),
    );
  }

  Widget dashcard(String imagePath, String title, String value, Color icolor,
      Color bcolor) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: bcolor,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 50,
            width: 50,
            child: Image.asset(
              imagePath,
              color: icolor,
            ),
          ),
          SizedBox(height: 5),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black, fontSize: 15),
          ),
          SizedBox(
            height: 5,
          ),
          Text(
            value,
            style: TextStyle(
                color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
