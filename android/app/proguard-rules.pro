# These rules are specifically for the Razorpay SDK
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

-keepattributes JavascriptInterface
-keepattributes *Annotation*

-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}

-optimizations !code/simplification/arithmetic

-keep public class * extends com.razorpay.CheckoutActivitys