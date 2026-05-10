import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// --- DATA MODELS ---

ActiveApirResponse activeApirResponseFromJson(String str) =>
    ActiveApirResponse.fromJson(json.decode(str));

String activeApirResponseToJson(ActiveApirResponse data) =>
    json.encode(data.toJson());

class ActiveApirResponse {
  int status;
  List<Datum> data;

  ActiveApirResponse({
    required this.status,
    required this.data,
  });

  factory ActiveApirResponse.fromJson(Map<String, dynamic> json) =>
      ActiveApirResponse(
        status: json["status"] ?? 0,
        data: json["data"] != null
            ? List<Datum>.from(json["data"].map((x) => Datum.fromJson(x)))
            : [],
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "data": List<dynamic>.from(data.map((x) => x.toJson())),
      };
}

class Datum {
  int id;
  int combinedOrderId;
  int userId;
  dynamic guestId;
  int sellerId;
  ShippingAddress shippingAddress;
  dynamic additionalInfo;
  String shippingType;
  dynamic deliveryDate;
  int pickupPointId;
  dynamic carrierId;
  String deliveryStatus;
  String status;
  String deliveryBoyStatus;
  String paymentType;
  String paymentStatus;
  dynamic paymentDetails;
  // FIX: Changed to double for currency values to avoid precision errors.
  double grandTotal;
  double couponDiscount;
  String code;
  dynamic trackingCode;
  int date;
  int viewed;
  int deliveryViewed;
  int paymentStatusViewed;
  int commissionCalculated;
  // FIX: Added missing latitude and longitude fields for consistency.
  String? latitude;
  String? longitude;
  DateTime createdAt;
  DateTime updatedAt;

  Datum({
    required this.id,
    required this.combinedOrderId,
    required this.userId,
    required this.guestId,
    required this.sellerId,
    required this.shippingAddress,
    required this.additionalInfo,
    required this.shippingType,
    required this.deliveryDate,
    required this.pickupPointId,
    required this.carrierId,
    required this.deliveryStatus,
    required this.status,
    required this.deliveryBoyStatus,
    required this.paymentType,
    required this.paymentStatus,
    required this.paymentDetails,
    required this.grandTotal,
    required this.couponDiscount,
    required this.code,
    required this.trackingCode,
    required this.date,
    required this.viewed,
    required this.deliveryViewed,
    required this.paymentStatusViewed,
    required this.commissionCalculated,
    this.latitude,
    this.longitude,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Datum.fromJson(Map<String, dynamic> json) {
    // FIX: This is the most CRITICAL fix. The API sends `shipping_address` as a JSON string,
    // not a JSON object. We must decode it first before parsing.
    final dynamic addressData = json['shipping_address'];
    ShippingAddress parsedAddress;
    if (addressData is String) {
      // If it's a string, decode it. Provide an empty map as a fallback if the string is empty.
      parsedAddress = ShippingAddress.fromJson(
          jsonDecode(addressData.isNotEmpty ? addressData : '{}'));
    } else if (addressData is Map<String, dynamic>) {
      // If it's already an object (for robustness).
      parsedAddress = ShippingAddress.fromJson(addressData);
    } else {
      // Fallback for null or unexpected types.
      parsedAddress = ShippingAddress.fromJson({});
    }

    return Datum(
      id: json["id"],
      combinedOrderId: json["combined_order_id"],
      userId: json["user_id"],
      guestId: json["guest_id"],
      sellerId: json["seller_id"],
      shippingAddress: parsedAddress,
      additionalInfo: json["additional_info"],
      shippingType: json["shipping_type"],
      deliveryDate: json["delivery_date"],
      pickupPointId: json["pickup_point_id"],
      carrierId: json["carrier_id"],
      deliveryStatus: json["delivery_status"],
      status: json["status"],
      deliveryBoyStatus: json["delivery_boy_status"],
      paymentType: json["payment_type"],
      paymentStatus: json["payment_status"],
      paymentDetails: json["payment_details"],
      // FIX: Safely parse numbers that could be int or double from the API.
      grandTotal: (json["grand_total"] as num? ?? 0).toDouble(),
      couponDiscount: (json["coupon_discount"] as num? ?? 0).toDouble(),
      code: json["code"],
      trackingCode: json["tracking_code"],
      date: json["date"],
      viewed: json["viewed"],
      deliveryViewed: json["delivery_viewed"],
      paymentStatusViewed: json["payment_status_viewed"],
      commissionCalculated: json["commission_calculated"],
      latitude: json["latitude"],
      longitude: json["longitude"],
      createdAt: DateTime.parse(json["created_at"]),
      updatedAt: DateTime.parse(json["updated_at"]),
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "combined_order_id": combinedOrderId,
        "user_id": userId,
        "guest_id": guestId,
        "seller_id": sellerId,
        "shipping_address": jsonEncode(shippingAddress.toJson()),
        "additional_info": additionalInfo,
        "shipping_type": shippingType,
        "delivery_date": deliveryDate,
        "pickup_point_id": pickupPointId,
        "carrier_id": carrierId,
        "delivery_status": deliveryStatus,
        "status": status,
        "delivery_boy_status": deliveryBoyStatus,
        "payment_type": paymentType,
        "payment_status": paymentStatus,
        "payment_details": paymentDetails,
        "grand_total": grandTotal,
        "coupon_discount": couponDiscount,
        "code": code,
        "tracking_code": trackingCode,
        "date": date,
        "viewed": viewed,
        "delivery_viewed": deliveryViewed,
        "payment_status_viewed": paymentStatusViewed,
        "commission_calculated": commissionCalculated,
        "latitude": latitude,
        "longitude": longitude,
        "created_at": createdAt.toIso8601String(),
        "updated_at": updatedAt.toIso8601String(),
      };
}

class ShippingAddress {
  String name;
  String email;
  String address;
  dynamic country;
  dynamic state;
  dynamic city;
  dynamic citynew;
  String postalCode;
  String phone;

  ShippingAddress({
    required this.name,
    required this.email,
    required this.address,
    required this.country,
    required this.state,
    required this.city,
    required this.citynew,
    required this.postalCode,
    required this.phone,
  });

  // FIX: Added null fallbacks (`?? ''`) to prevent crashes if the API sends null for a string field.
  factory ShippingAddress.fromJson(Map<String, dynamic> json) =>
      ShippingAddress(
        name: json["name"] ?? '',
        email: json["email"] ?? '',
        address: json["address"] ?? '',
        country: json["country"],
        state: json["state"],
        city: json["city"],
        citynew: json["city_new"] ?? '',
        postalCode: json["postal_code"] ?? '',
        phone: json["phone"] ?? '',
      );

  Map<String, dynamic> toJson() => {
        "name": name,
        "email": email,
        "address": address,
        "country": country,
        "state": state,
        "city": city,
        "city_new": citynew,
        "postal_code": postalCode,
        "phone": phone,
      };
}

// --- ENUMS AND HELPERS (Your existing code is good) ---
enum DeliveryStatus {
  CONFIRMED,
  PENDING,
  DELIVERED,
  CANCELLED,
  RETURNED,
  OUT_FOR_DELIVERY
}

final deliveryStatusValues = EnumValues({
  "pending": DeliveryStatus.PENDING,
  "confirmed": DeliveryStatus.CONFIRMED,
  "picked_up": DeliveryStatus.CONFIRMED, // Good handling of aliases
  "on_the_way": DeliveryStatus.OUT_FOR_DELIVERY,
  "out_for_delivery": DeliveryStatus.OUT_FOR_DELIVERY,
  "delivered": DeliveryStatus.DELIVERED,
  "cancelled": DeliveryStatus.CANCELLED,
  "returned": DeliveryStatus.RETURNED
});

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;
  EnumValues(this.map);
  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}

// --- WIDGET ---

class DashboardCountsFetcher extends StatefulWidget {
  final Function(int pendingCount, int deliveredCount,
      double totalCollectedEarnings, int totalOrdersCount) onDataFetched;

  const DashboardCountsFetcher({super.key, required this.onDataFetched});

  @override
  _DashboardCountsFetcherState createState() => _DashboardCountsFetcherState();
}

class _DashboardCountsFetcherState extends State<DashboardCountsFetcher> {
  @override
  void initState() {
    super.initState();
    fetchDashboardCounts();
  }

  Future<void> fetchDashboardCounts() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId');

    if (userId == null) {
      debugPrint("DashboardCountsFetcher: User ID not found. Aborting fetch.");
      return;
    }

    try {
      final url = Uri.parse('https://adhimeds.in/api/v2/deliveryorder');

      final response = await http.post(
        url,
        body: jsonEncode({'deliveryboy_id': userId}),
        headers: {
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          'System-Key':
              '\$2y\$10\$BO45zUbQshM6XXFcnVSlKuhPqqDTIu15JOAVlkxS/o6K8c32w6wPa',
        },
      );

      if (response.statusCode == 200) {
        final newActiveOrderList = activeApirResponseFromJson(response.body);

        // Your calculation logic is good.
        int pendingDeliveryCount = newActiveOrderList.data
            .where((order) =>
                deliveryStatusValues.map[order.deliveryStatus] ==
                    DeliveryStatus.CONFIRMED ||
                deliveryStatusValues.map[order.deliveryStatus] ==
                    DeliveryStatus.OUT_FOR_DELIVERY)
            .length;

        int deliveredCount = newActiveOrderList.data
            .where((order) =>
                deliveryStatusValues.map[order.deliveryStatus] ==
                DeliveryStatus.DELIVERED)
            .length;

        double totalCollectedEarnings = newActiveOrderList.data
            .where((order) =>
                deliveryStatusValues.map[order.deliveryStatus] ==
                DeliveryStatus.DELIVERED)
            .map((order) => order.grandTotal)
            .fold(0.0, (sum, amount) => sum + amount);

        int totalOrdersCount = newActiveOrderList.data.length;

        // Call the callback to pass data up to the parent widget.
        widget.onDataFetched(pendingDeliveryCount, deliveredCount,
            totalCollectedEarnings, totalOrdersCount);
      } else {
        // Log the error for debugging. The parent widget will handle UI.
        debugPrint(
            'DashboardCountsFetcher failed with status: ${response.statusCode}. Body: ${response.body}');
      }
    } catch (e) {
      // Log the error for debugging.
      debugPrint('DashboardCountsFetcher caught an error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // FIX: This widget's job is to fetch data, not to be visible.
    // It should not render anything or take up any space in the UI.
    // Returning SizedBox.shrink() is the correct way to do this.
    return SizedBox.shrink();
  }
}
