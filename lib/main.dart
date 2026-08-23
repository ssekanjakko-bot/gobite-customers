import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyD03wRNk-iF3_0esTdYPEn4zzCGyjyYK88",
      authDomain: "gobite-ug.firebaseapp.com",
      projectId: "gobite-ug",
      storageBucket: "gobite-ug.firebasestorage.app",
      messagingSenderId: "479330891516",
      appId: "1:479330891516:web:dff4620fc3344a45b3c979",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GoBite UG',
      theme: ThemeData(scaffoldBackgroundColor: const Color(0xFFFFFBF2)),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  double userLat = 0.317;
  double userLng = 32.633;
  String locationText = "Near 0.317, 32.633";
  bool isGettingLocation = false;
  bool isGpsOn = false;
  List<Map<String, dynamic>> banners = [];
  int bannerIndex = 0;
  PageController bannerController = PageController();
  Timer? bannerTimer;
  List<Map<String, dynamic>> cart = [];

  double distKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    double dLat = (lat2 - lat1) * math.pi / 180;
    double dLon = (lon2 - lon1) * math.pi / 180;
    double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  void initState() {
    super.initState();
    bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (banners.isNotEmpty && bannerController.hasClients) {
        bannerIndex = (bannerIndex + 1) % banners.length;
        bannerController.animateToPage(
          bannerIndex,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    bannerTimer?.cancel();
    bannerController.dispose();
    super.dispose();
  }

  Future<void> enableGPS() async {
    setState(() => isGettingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          locationText = "Location OFF";
          isGettingLocation = false;
        });
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        setState(() {
          locationText = "Permission denied";
          isGettingLocation = false;
        });
        return;
      }
      Position pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() {
        userLat = pos.latitude;
        userLng = pos.longitude;
        locationText = "Near ${userLat.toStringAsFixed(3)}, ${userLng.toStringAsFixed(3)}";
        isGettingLocation = false;
        isGpsOn = true;
      });
    } catch (e) {
      setState(() {
        locationText = "GPS failed";
        isGettingLocation = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F4D2B),
        title: Row(
          children: [
            const Text("GoBite ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            const Text("UG", style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
            const Spacer(),
            InkWell(
              onTap: () => _openCart(),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart, color: Colors.white),
                  Text(" ${cart.fold(0, (s, e) => s + (e['qty'] as int))}", style: const TextStyle(color: Colors.white))
                ],
              ),
            )
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('banners').where('active', isEqualTo: true).limit(7).snapshots(),
              builder: (c, snap) {
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return Container(
                    height: 165,
                    color: Colors.black,
                    child: const Center(
                      child: Text("Order from your\nfavorite restaurants!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                    ),
                  );
                }
                banners = snap.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();
                return SizedBox(
                  height: 165,
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: bannerController,
                        itemCount: banners.length,
                        onPageChanged: (i) => setState(() => bannerIndex = i),
                        itemBuilder: (c, i) => Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(banners[i]['imageUrl'], fit: BoxFit.cover),
                            Container(color: Colors.black.withOpacity(0.25)),
                            Center(
                              child: Text(
                                banners[i]['text']?? 'Order from your favorite restaurants!',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22, shadows: [Shadow(blurRadius: 8)]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            banners.length,
                            (idx) => Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: idx == bannerIndex? Colors.white : Colors.white.withOpacity(0.5)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: Color(0xFF0F4D2B), size: 18),
                        const SizedBox(width: 4),
                        Expanded(child: Text(locationText, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: isGettingLocation? null : enableGPS,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: isGpsOn? Colors.green : const Color(0xFF0F4D2B),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6)),
                    child: Text(isGettingLocation? "Locating..." : isGpsOn? "GPS ON ✓" : "Enable GPS",
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text("Select Restaurant", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('restaurants').where('status', isEqualTo: 'approved').snapshots(),
              builder: (c, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                var allRests = snap.data!.docs.toList();
                allRests.sort((a, b) {
                  var ra = a.data() as Map<String, dynamic>;
                  var rb = b.data() as Map<String, dynamic>;
                  double da = 9999, db = 9999;
                  if (ra['lat']!= null) da = distKm(userLat, userLng, (ra['lat'] as num).toDouble(), (ra['lng'] as num).toDouble());
                  if (rb['lat']!= null) db = distKm(userLat, userLng, (rb['lat'] as num).toDouble(), (rb['lng'] as num).toDouble());
                  return da.compareTo(db);
                });
                var quick = allRests.where((d) => (d.data() as Map)['isQuickBite'] == true).take(4).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.05),
                        itemCount: allRests.length,
                        itemBuilder: (c, i) {
                          var r = allRests[i].data() as Map<String, dynamic>;
                          double dKm = 0;
                          if (r['lat']!= null) dKm = distKm(userLat, userLng, (r['lat'] as num).toDouble(), (r['lng'] as num).toDouble());
                          return InkWell(
                            onTap: () => _openRestaurant(allRests[i].id, r),
                            child: Container(
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFEEEEEE)),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)]),
                              child: Column(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                    child: Image.network(r['coverUrl']?? r['logoUrl']?? 'https://via.placeholder.com/300',
                                        height: 120, width: double.infinity, fit: BoxFit.cover),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
                                    child: Text(r['name']?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), textAlign: TextAlign.center, maxLines: 1),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text("${dKm.toStringAsFixed(1)}km away",
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF0F4D2B), fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Padding(padding: EdgeInsets.fromLTRB(10, 18, 10, 8), child: Text("Quick Bites", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    SizedBox(
                      height: 110,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: quick.length,
                        itemBuilder: (c, i) {
                          var r = quick[i].data() as Map<String, dynamic>;
                          return InkWell(
                            onTap: () {
                              _openRestaurant(quick[i].id, r);
                            },
                            child: Container(
                              width: 110,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                  color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFEEEEEE))),
                              child: Column(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                                    child: Image.network(r['logoUrl']?? r['coverUrl']?? '', height: 70, width: 110, fit: BoxFit.cover),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Text(r['name']?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700), textAlign: TextAlign.center, maxLines: 1),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomSheet: cart.isEmpty
         ? null
          : Container(
              color: const Color(0xFF0F4D2B),
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${cart.fold(0, (s, e) => s + (e['qty'] as int))} items - UGX ${cart.fold(0, (s, e) => s + (e['price'] as int) * (e['qty'] as int))}",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ElevatedButton(
                      onPressed: _openCart,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6B35), shape: const StadiumBorder()),
                      child: const Text("View Cart", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))
                ],
              ),
            ),
    );
  }

  void _openRestaurant(String id, Map<String, dynamic> data) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantPage(restId: id, restData: data, cart: cart, onCartUpdate: (nc) => setState(() => cart = nc))));
  }

  void _openCart() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => CartSheet(cart: cart, restId: cart.isEmpty? null : cart[0]['restId'], onClear: () => setState(() => cart = []), onUpdate: (c) => setState(() => cart = c)));
  }
}

class RestaurantPage extends StatefulWidget {
  final String restId;
  final Map<String, dynamic> restData;
  final List<Map<String, dynamic>> cart;
  final Function(List<Map<String, dynamic>>) onCartUpdate;
  const RestaurantPage({super.key, required this.restId, required this.restData, required this.cart, required this.onCartUpdate});
  @override
  State<RestaurantPage> createState() => _RestaurantPageState();
}

class _RestaurantPageState extends State<RestaurantPage> {
  late List<Map<String, dynamic>> cart;
  @override
  void initState() {
    super.initState();
    cart = List.from(widget.cart);
  }

  void addToCart(String menuId, String name, int price) {
    if (cart.isNotEmpty && cart[0]['restId']!= widget.restId) {
      showDialog(
          context: context,
          builder: (_) => AlertDialog(
                title: const Text("Clear cart?"),
                content: const Text("Cart has other restaurant items."),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                  TextButton(
                      onPressed: () {
                        setState(() => cart = []);
                        Navigator.pop(context);
                        _doAdd(menuId, name, price);
                      },
                      child: const Text("Clear"))
                ],
              ));
      return;
    }
    _doAdd(menuId, name, price);
  }

  void _doAdd(String menuId, String name, int price) {
    var ex = cart.indexWhere((c) => c['menuId'] == menuId);
    if (ex >= 0) {
      cart[ex]['qty']++;
    } else {
      cart.add({'restId': widget.restId, 'menuId': menuId, 'name': name, 'price': price, 'qty': 1});
    }
    setState(() {});
    widget.onCartUpdate(cart);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$name added")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF2),
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: TextButton(onPressed: () => Navigator.pop(context), child: const Text("← Back", style: TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.w600))),
        title: Text(widget.restData['name']?? ''),
        actions: [Padding(padding: const EdgeInsets.only(right: 12), child: Row(children: [const Icon(Icons.shopping_cart, color: Colors.black), Text(" ${cart.fold(0, (s, e) => s + (e['qty'] as int))}")]))],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(widget.restData['coverUrl']?? widget.restData['logoUrl']?? '', height: 210, width: double.infinity, fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.restData['name']?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("${widget.restData['category']?? 'Fast food'} • ${widget.restData['area']?? 'Wakiso'}",
                      style: const TextStyle(fontSize: 12, color: Colors.grey))
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Quick Bites", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 10),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('restaurants').doc(widget.restId).collection('menu').snapshots(),
                    builder: (c, snap) {
                      if (!snap.hasData) return const CircularProgressIndicator();
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.85),
                        itemCount: snap.data!.docs.length,
                        itemBuilder: (c, i) {
                          var m = snap.data!.docs[i].data() as Map<String, dynamic>;
                          return Container(
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                            child: Column(
                              children: [
                                ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                    child: Image.network(m['imageUrl']?? '', height: 110, width: double.infinity, fit: BoxFit.cover)),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    children: [
                                      Text(m['name']?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                      Text("UGX ${m['price']}", style: const TextStyle(color: Color(0xFFFF6B35), fontWeight: FontWeight.w800, fontSize: 13)),
                                      const SizedBox(height: 4),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: () => addToCart(snap.data!.docs[i].id, m['name'], (m['price'] as num).toInt()),
                                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F4D2B)),
                                          child: const Text("Add to Cart", style: TextStyle(color: Colors.white, fontSize: 12)),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class CartSheet extends StatefulWidget {
  final List<Map<String, dynamic>> cart;
  final String? restId;
  final VoidCallback onClear;
  final Function(List<Map<String, dynamic>>) onUpdate;
  const CartSheet({super.key, required this.cart, this.restId, required this.onClear, required this.onUpdate});
  @override
  State<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<CartSheet> {
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addrCtrl = TextEditingController();
  String msg = "";
  @override
  Widget build(BuildContext context) {
    int total = widget.cart.fold(0, (s, e) => s + (e['price'] as int) * (e['qty'] as int));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 14, right: 14, top: 14),
      child: SingleChildScrollView(
        child: Column(
          children: [
            const Text("Cart", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
           ...widget.cart.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text("${e['name']} x${e['qty']}"), Text("UGX ${(e['price'] as int) * (e['qty'] as int)}")]))),
            TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: "Your Name", border: OutlineInputBorder())),
            const SizedBox(height: 6),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(hintText: "Phone", border: OutlineInputBorder())),
            const SizedBox(height: 6),
            TextField(controller: addrCtrl, decoration: const InputDecoration(hintText: "Address", border: OutlineInputBorder())),
            const SizedBox(height: 10),
            Text("Total: UGX $total", style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.isEmpty || phoneCtrl.text.isEmpty || addrCtrl.text.isEmpty) {
                    setState(() => msg = "Fill all fields");
                    return;
                  }
                  var restSnap = await FirebaseFirestore.instance.collection('restaurants').doc(widget.restId).get();
                  await FirebaseFirestore.instance.collection('orders').add({
                    'restId': widget.restId,
                    'restName': restSnap.data()?['name'],
                    'customerName': nameCtrl.text,
                    'customerPhone': phoneCtrl.text,
                    'customerAddress': addrCtrl.text,
                    'items': widget.cart,
                    'total': total,
                    'status': 'new',
                    'createdAt': FieldValue.serverTimestamp()
                  });
                  setState(() => msg = "✅ Order placed!");
                  widget.onClear();
                  Future.delayed(const Duration(milliseconds: 1200), () {
                    if (mounted) Navigator.pop(context);
                  });
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F4D2B)),
                child: const Text("Place Order", style: TextStyle(color: Colors.white)),
              ),
            ),
            Text(msg, style: const TextStyle(color: Colors.green)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}