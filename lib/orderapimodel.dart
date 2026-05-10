// To parse this JSON data, do
//
//     final orderresponse = orderresponseFromJson(jsonString);

import 'dart:convert';

Orderresponse orderresponseFromJson(String str) =>
    Orderresponse.fromJson(json.decode(str));

String orderresponseToJson(Orderresponse data) => json.encode(data.toJson());

/// A robust parser that handles values which could be int, double, or String.
/// Returns null if the value is null or cannot be parsed.
double? _parseDouble(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is double) {
    return value;
  }
  if (value is int) {
    return value.toDouble();
  }
  if (value is String) {
    // Use tryParse for safety, as it returns null on failure instead of crashing.
    return double.tryParse(value);
  }
  // Return null for any other unexpected type
  return null;
}

class Orderresponse {
  int? status;
  List<Datum>? data;

  Orderresponse({
    this.status,
    this.data,
  });

  factory Orderresponse.fromJson(Map<String, dynamic> json) => Orderresponse(
        status: json["status"],
        data: json["data"] == null
            ? []
            : List<Datum>.from(json["data"]!.map((x) => Datum.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "data": data == null
            ? []
            : List<dynamic>.from(data!.map((x) => x.toJson())),
      };
}

class Datum {
  int? id;
  int? combinedOrderId;
  int? userId;
  dynamic guestId;
  int? sellerId;
  ShippingAddress? shippingAddress;
  List<OrderDetail>? orderDetails;
  double? invoiceTotal;
  String? invoiceImage;
  dynamic additionalInfo;
  String? shippingType;
  dynamic deliveryDate;
  int? pickupPointId;
  dynamic carrierId;
  String? deliveryStatus;
  String? status;
  String? deliveryBoyStatus;
  String? paymentType;
  String? paymentStatus;
  dynamic paymentDetails;
  double? grandTotal;
  double? couponDiscount;
  String? code;
  dynamic trackingCode;
  String? date;
  int? viewed;
  int? deliveryViewed;
  int? paymentStatusViewed;
  double? commissionCalculated;
  DateTime? createdAt;
  DateTime? updatedAt;

  Datum({
    this.id,
    this.combinedOrderId,
    this.userId,
    this.guestId,
    this.sellerId,
    this.shippingAddress,
    this.orderDetails,
    this.additionalInfo,
    this.shippingType,
    this.deliveryDate,
    this.invoiceTotal,
    this.invoiceImage,
    this.pickupPointId,
    this.carrierId,
    this.deliveryStatus,
    this.status,
    this.deliveryBoyStatus,
    this.paymentType,
    this.paymentStatus,
    this.paymentDetails,
    this.grandTotal,
    this.couponDiscount,
    this.code,
    this.trackingCode,
    this.date,
    this.viewed,
    this.deliveryViewed,
    this.paymentStatusViewed,
    this.commissionCalculated,
    this.createdAt,
    this.updatedAt,
  });

  factory Datum.fromJson(Map<String, dynamic> json) {
    ShippingAddress? parsedShippingAddress;
    final shippingAddressData = json["shipping_address"];

    if (shippingAddressData != null) {
      if (shippingAddressData is String && shippingAddressData.isNotEmpty) {
        try {
          parsedShippingAddress =
              ShippingAddress.fromJson(jsonDecode(shippingAddressData));
        } catch (e) {
          print("Error decoding shipping_address string: $e");
          parsedShippingAddress = null;
        }
      } else if (shippingAddressData is Map<String, dynamic>) {
        parsedShippingAddress = ShippingAddress.fromJson(shippingAddressData);
      }
    }

    return Datum(
      id: json["id"],
      combinedOrderId: json["combined_order_id"],
      userId: json["user_id"],
      guestId: json["guest_id"],
      sellerId: json["seller_id"],
      shippingAddress: parsedShippingAddress,
      orderDetails: json["order_details"] == null
          ? []
          : List<OrderDetail>.from(
              json["order_details"]!.map((x) => OrderDetail.fromJson(x))),
      additionalInfo: json["additional_info"],
      shippingType: json["shipping_type"],
      invoiceTotal: _parseDouble(json["invoice_total"]), // USE HELPER
      invoiceImage: json["invoice_image"],
      deliveryDate: json["delivery_date"],
      pickupPointId: json["pickup_point_id"],
      carrierId: json["carrier_id"],
      deliveryStatus: json["delivery_status"],
      status: json["status"],
      deliveryBoyStatus: json["delivery_boy_status"],
      paymentType: json["payment_type"],
      paymentStatus: json["payment_status"],
      paymentDetails: json["payment_details"],
      grandTotal: _parseDouble(json["grand_total"]), // USE HELPER
      couponDiscount: _parseDouble(json["coupon_discount"]), // USE HELPER
      code: json["code"],
      trackingCode: json["tracking_code"],
      date: json["date"]?.toString(),
      viewed: json["viewed"],
      deliveryViewed: json["delivery_viewed"],
      paymentStatusViewed: json["payment_status_viewed"],
      commissionCalculated:
          _parseDouble(json["commission_calculated"]), // USE HELPER
      createdAt: json["created_at"] == null
          ? null
          : DateTime.parse(json["created_at"]),
      updatedAt: json["updated_at"] == null
          ? null
          : DateTime.parse(json["updated_at"]),
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "combined_order_id": combinedOrderId,
        "user_id": userId,
        "guest_id": guestId,
        "seller_id": sellerId,
        "shipping_address": shippingAddress?.toJson(),
        "order_details": orderDetails == null
            ? []
            : List<dynamic>.from(orderDetails!.map((x) => x.toJson())),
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
        "invoice_total": invoiceTotal,
        "invoice_image": invoiceImage,
        "coupon_discount": couponDiscount,
        "code": code,
        "tracking_code": trackingCode,
        "date": date,
        "viewed": viewed,
        "delivery_viewed": deliveryViewed,
        "payment_status_viewed": paymentStatusViewed,
        "commission_calculated": commissionCalculated,
        "created_at": createdAt?.toIso8601String(),
        "updated_at": updatedAt?.toIso8601String(),
      };
}

class OrderDetail {
  int? id;
  int? orderId;
  int? sellerId;
  int? productId;
  dynamic variation;
  double? price;
  double? tax;
  double? shippingCost;
  int? quantity;
  String? paymentStatus;
  String? deliveryStatus;
  String? shippingType;
  dynamic pickupPointId;
  dynamic productReferralCode;
  int? earnPoint;
  DateTime? createdAt;
  DateTime? updatedAt;
  String? productName;

  OrderDetail({
    this.id,
    this.orderId,
    this.sellerId,
    this.productId,
    this.variation,
    this.price,
    this.tax,
    this.shippingCost,
    this.quantity,
    this.paymentStatus,
    this.deliveryStatus,
    this.shippingType,
    this.pickupPointId,
    this.productReferralCode,
    this.earnPoint,
    this.createdAt,
    this.updatedAt,
    this.productName,
  });

  factory OrderDetail.fromJson(Map<String, dynamic> json) => OrderDetail(
        id: json["id"],
        orderId: json["order_id"],
        sellerId: json["seller_id"],
        productId: json["product_id"],
        variation: json["variation"],
        price: _parseDouble(json["price"]), // USE HELPER
        tax: _parseDouble(json["tax"]), // USE HELPER
        shippingCost: _parseDouble(json["shipping_cost"]), // USE HELPER
        quantity: json["quantity"],
        paymentStatus: json["payment_status"],
        deliveryStatus: json["delivery_status"],
        shippingType: json["shipping_type"],
        pickupPointId: json["pickup_point_id"],
        productReferralCode: json["product_referral_code"],
        earnPoint: json["earn_point"],
        createdAt: json["created_at"] == null
            ? null
            : DateTime.parse(json["created_at"]),
        updatedAt: json["updated_at"] == null
            ? null
            : DateTime.parse(json["updated_at"]),
        productName: json["product_name"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "order_id": orderId,
        "seller_id": sellerId,
        "product_id": productId,
        "variation": variation,
        "price": price,
        "tax": tax,
        "shipping_cost": shippingCost,
        "quantity": quantity,
        "payment_status": paymentStatus,
        "delivery_status": deliveryStatus,
        "shipping_type": shippingType,
        "pickup_point_id": pickupPointId,
        "product_referral_code": productReferralCode,
        "earn_point": earnPoint,
        "created_at": createdAt?.toIso8601String(),
        "updated_at": updatedAt?.toIso8601String(),
        "product_name": productName,
      };
}

class ShippingAddress {
  String? name;
  String? email;
  String? address;
  dynamic country;
  dynamic state;
  dynamic city;
  dynamic citynew;
  String? postalCode;
  String? phone;
  String? latLang;
  double? latitude;
  double? longitude;

  ShippingAddress(
      {this.name,
      this.email,
      this.address,
      this.country,
      this.state,
      this.city,
      this.citynew,
      this.postalCode,
      this.phone,
      this.latLang,
      this.latitude,
      this.longitude});

  factory ShippingAddress.fromJson(Map<String, dynamic> json) =>
      ShippingAddress(
        name: json["name"],
        email: json["email"],
        address: json["address"],
        country: json["country"],
        state: json["state"],
        city: json["city"],
        citynew: json["city_new"],
        postalCode: json["postal_code"],
        phone: json["phone"],
        latLang: json["lat_lang"],
        latitude: _parseDouble(json["latitude"]), // USE HELPER
        longitude: _parseDouble(json["longitude"]), // USE HELPER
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
        "lat_lang": latLang,
        "latitude": latitude,
        "longitude": longitude
      };
}

// EnumValues class is not used by the model but can be left in
class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}
