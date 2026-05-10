import 'package:adhimedsdeliveryboy/activeorder.dart';
import 'package:adhimedsdeliveryboy/bar.dart';
import 'package:adhimedsdeliveryboy/home.dart';
import 'package:adhimedsdeliveryboy/neworder.dart';
import 'package:flutter/material.dart';

class MyDelivery2 extends StatefulWidget {
  const MyDelivery2({Key? key}) : super(key: key);

  @override
  State<MyDelivery2> createState() => _MyDelivery2State();
}

class _MyDelivery2State extends State<MyDelivery2> {
  int selectedIndex = 0;

  void selectIndex(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  Widget getBody() {
    switch (selectedIndex) {
      case 0:
        return NewOrdersBody();
      case 1:
        return ActiveOrdersBody();

      default:
        return NewOrdersBody();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Orders'),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          centerTitle: true,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(13.0),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size.fromHeight(50),
                        elevation: 4,
                        backgroundColor:
                            selectedIndex == 0 ? Colors.orange : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: selectedIndex != 0
                            ? BorderSide(color: Colors.grey)
                            : BorderSide.none,
                      ),
                      onPressed: () {
                        selectIndex(0);
                      },
                      child: Text(
                        "New Orders",
                        style: TextStyle(
                          color:
                              selectedIndex == 0 ? Colors.white : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size.fromHeight(50),
                        elevation: 4,
                        backgroundColor:
                            selectedIndex == 1 ? Colors.orange : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: selectedIndex != 1
                            ? BorderSide(color: Colors.grey)
                            : BorderSide.none,
                      ),
                      onPressed: () {
                        selectIndex(1);
                      },
                      child: Text(
                        "Active",
                        style: TextStyle(
                          color:
                              selectedIndex == 1 ? Colors.white : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: getBody(),
            ),
          ],
        ),
        bottomNavigationBar: CustomBottomNavigationBar(
          currentIndex: 1,
          onTap: (int index) {
            if (index == 0) {
              Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (context) => HomeScreen()));
            }
          },
        ));
  }
}
