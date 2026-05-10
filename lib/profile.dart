
// import 'package:adhimedsdelivery/bar.dart';
// import 'package:adhimedsdelivery/home.dart';
// import 'package:adhimedsdelivery/mydelivery2.dart';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';

// class ProfilePage extends StatefulWidget {
//   const ProfilePage({super.key});

//   @override
//   State<ProfilePage> createState() => _ProfilePageState();
// }

// class _ProfilePageState extends State<ProfilePage> {
//    late SharedPreferences _prefs;
//   String _userName = '';
//   String _userEmail = '';
//   String avatar ='';

//   @override
//   void initState() {
//     super.initState();
//     _loadUserData();
//   }

//   Future<void> _loadUserData() async {
//     _prefs = await SharedPreferences.getInstance();
//     setState(() {
//       _userName = _prefs.getString('userName') ?? '';
//       _userEmail = _prefs.getString('userEmail') ?? '';
//       avatar=_prefs.getString('avatar') ?? '';
//     });
//   }
//    final List<Map<String, dynamic>> items = [

//     {"icon": Icons.exit_to_app, "text": "Logout"},
//   ];
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text('Profile'),
//         centerTitle: true,
//       //  title: Text('Manage Account',style: TextStyle(color: Colors.green),),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(8.0),
//         child: SingleChildScrollView(
//           child: Column(
//             children: [
//           SizedBox(height: 20,),
//           Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: Container(
//               height: 100,
//               width: 410,
//               child: Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: Row(
//                   children: [
//                           Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   SizedBox(height: 15,),
//                   Text(_userName,style: TextStyle(fontSize: 20,fontWeight: FontWeight.w400),),
//                   Text(_userEmail,style: TextStyle(fontSize: 15),),
                          
//                 ],
//                           ),
//                           Spacer(),
//                           Container(
//                             height: 40,
//                             width: 40,
//                             child: Image.network(avatar),
//                           )
//                   ],
//                 ),
//               ),
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(10),
//                 color: const Color.fromARGB(255, 179, 226, 180)
                
//               ),
//             ),
            
//           ),
//           SizedBox(height: 20,),
//           Container(
//             height: 500,
//             child: ListView.builder(
//             itemCount: items.length,
//             itemBuilder: (BuildContext context, int index) {
//               return ListTile(
//                 leading: Icon(items[index]["icon"]),
//                 title: Text(items[index]["text"]),
//                 trailing: Icon(Icons.arrow_forward),
//                 onTap: () {
//                   // Handle onTap action here
//                   print("Tapped on ${items[index]["text"]}");
//                 },
//               );
//             },
//                   ),
//           ),
              
//             ],
//           ),
//         ),
//       ),
//          bottomNavigationBar:  CustomBottomNavigationBar(
//             currentIndex: 2,
//             onTap: (int index) {
//               if (index == 0) {
//                 Navigator.pushReplacement(
//                   context,
//                   MaterialPageRoute(builder: (context) => HomeScreen())
//                 );
//               } else if (index == 1) {
//                 Navigator.pushReplacement(
//                   context,
//                   MaterialPageRoute(builder: (context) => MyDelivery2()),
//                 );
//               } else if (index == 3) {
//                 // Navigator.pushReplacement(
//                 //   context,
//                 //   MaterialPageRoute(
//                 //     builder: (context) => CartPage()
//                 //   ),
//                 // );
//               }
//             },
//       )
//     );
//   }
// }