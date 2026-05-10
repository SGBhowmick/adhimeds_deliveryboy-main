# adhimedsdeliveryboy

Adhimeds Delivery is a dedicated logistics application designed for delivery personnel within the Adhimeds B2B ecosystem. It streamlines the last-mile distribution of pharmaceutical products from vendors to healthcare providers and end-users.

🚀 Key Features
* Delivery Agent Profile: personalized dashboard for drivers to manage credentials, vehicle details, and performance stats.
* Order Assignment: Real-time notifications for new delivery tasks with detailed pick-up and drop-off information.
* Route Optimization: Integrated mapping services to provide the fastest and most efficient delivery paths.
* Status Tracking: Dynamic updates (Out for Delivery, Arrived, Delivered) to keep the vendor and customer informed.
* Digital Proof of Delivery: Features for capturing digital signatures or photo confirmation upon successful delivery.
* Earnings & History: Transparent log of completed deliveries and daily/weekly earning reports.

🛠 Tech Stack
 Framework: Flutter

* State Management: BLoC (Business Logic Component) for handling real-time data streams and UI states.
* Geolocation: Google Maps API / Apple Maps for live tracking and navigation.
* Notifications: Firebase Cloud Messaging (FCM) for instant order alerts.

📁 Project Architecture
 Following a modular structure to ensure high performance while the app runs in the background:

* Presentation Layer: UI screens for the map view, order lists, and profile settings.
* Domain Layer: Business logic for calculating delivery windows and managing driver states.
* Data Layer: API integrations for GPS coordinates and order status synchronization.
