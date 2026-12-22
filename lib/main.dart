import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
// PASTE YOUR FIREBASE VALUES HERE (from google-services.json)


const options = FirebaseOptions(
  apiKey: kIsWeb
      ? 'AIzaSyAmIozndTGUcDH3_ZgY-gJ6_h-XCTRu6Os'
      : 'AIzaSyCtbHswT0z-2SzaT5aF2EsDT4gZqa9Shy0',
  appId: kIsWeb
      ? '1:685030709059:web:e1be8ec23e5b22533781f6'
      : '1:685030709059:android:44ac02470b385fe53781f6',
  messagingSenderId: '685030709059',
  projectId: 'volthub-ae3d3',
);

final auth = FirebaseAuth.instance;
final db = FirebaseFirestore.instance;
CollectionReference<Map<String, dynamic>> mine(String name) =>
    db.collection('users').doc(auth.currentUser!.uid).collection(name);
typedef Doc = DocumentSnapshot<Map<String, dynamic>>;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: options);
  runApp(MaterialApp(
    title: 'VoltHub',
    debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    ),
    home: StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (_, s) => s.hasData ? const Shell() : const AuthPage(),
    ),
  ));
}

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

// Loads a live Firestore query and handles loading, error and empty states
Widget live(Query<Map<String, dynamic>> q, Widget Function(List<Doc>) build) =>
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: q.snapshots(),
      builder: (_, s) {
        if (s.hasError) return Center(child: Text('Error: ${s.error}'));
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        return build(s.data!.docs);
      },
    );

Widget photo(String url, [double? size]) => Image.network(url,
    width: size, height: size, fit: BoxFit.contain,
    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
    errorBuilder: (_, __, ___) => Icon(Icons.devices, size: size ?? 80));

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthState();
}

class _AuthState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController();
  bool signUp = false, busy = false, show = false;

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      if (signUp) {
        final n = name.text.trim();
        final r = await auth.createUserWithEmailAndPassword(
            email: email.text.trim(), password: pass.text);
        await db.collection('users').doc(r.user!.uid).set(
            {'name': n, 'email': r.user!.email});
      } else {
        await auth.signInWithEmailAndPassword(
            email: email.text.trim(), password: pass.text);
      }
    } on FirebaseException catch (e) {
      if (mounted) toast(context, e.message ?? e.code);
    }
    if (mounted) setState(() => busy = false);
  }

  Widget field(TextEditingController c, String label, IconData icon,
          String? Function(String) check, {bool hide = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: c,
          obscureText: hide && !show,
          validator: (v) => check(v ?? ''),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            fillColor: const Color(0xFFF1F3FA),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            suffixIcon: hide
                ? IconButton(icon: Icon(show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => show = !show))
                : null,
          ),
        ),
      );

  Widget tab(String label, bool value) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => signUp = value),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: signUp == value ? const Color(0xFF283593) : null,
                borderRadius: BorderRadius.circular(14)),
            child: Text(label, textAlign: TextAlign.center, style: TextStyle(
                fontWeight: FontWeight.bold, color: signUp == value ? Colors.white : Colors.black54)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF0D1340), Color(0xFF3949AB)])),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(children: [
                  const Icon(Icons.bolt_rounded, size: 72, color: Colors.amber),
                  const Text('VoltHub', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
                  const Text('Smart tech, delivered to you', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 30, offset: Offset(0, 12))]),
                    child: Form(
                      key: form,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: const Color(0xFFF1F3FA), borderRadius: BorderRadius.circular(18)),
                          child: Row(children: [tab('Login', false), tab('Sign Up', true)]),
                        ),
                        const SizedBox(height: 24),
                        if (signUp)
                          field(name, 'Full name', Icons.person_outline, (v) => v.trim().length < 3 ? 'Enter your name' : null),
                        field(email, 'Email', Icons.email_outlined, (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'Invalid email'),
                        field(pass, 'Password', Icons.lock_outline, (v) => v.length < 6 ? 'At least 6 characters' : null, hide: true),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF283593),
                              padding: const EdgeInsets.all(20),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                          onPressed: busy ? null : submit,
                          child: Text(busy ? 'Please wait...' : signUp ? 'Create Account' : 'Login',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  void initState() {
    super.initState();
    seed().catchError((_) {}); // keeps the Firestore catalog up to date
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(['VoltHub', 'Wishlist', 'Cart', 'Profile'][i]), actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Update products',
            onPressed: () async {
              try {
                await seed();
                if (context.mounted) toast(context, 'Products updated');
              } catch (e) {
                if (context.mounted) toast(context, '$e');
              }
            },
          ),
        ]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: const [Home(), Wishlist(), Cart(), Profile()][i],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.favorite), label: 'Wishlist'),
            NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Cart'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      );
}

// Writes starter products to Firestore once, when the collection is empty
Future<void> seed() async {
  const items = [
    ['MacBook Pro 14', 'Laptops', 85000, '14-inch Retina display, fast and light.', 'laptops/apple-macbook-pro-14-inch-space-grey'],
    ['Asus Zenbook Pro Duo', 'Laptops', 72000, 'Dual screen laptop for creators.', 'laptops/asus-zenbook-pro-dual-screen-laptop'],
    ['Dell XPS 13', 'Laptops', 55000, 'Compact premium ultrabook.', 'laptops/new-dell-xps-13-9300-laptop'],
    ['Huawei Matebook X Pro', 'Laptops', 48000, 'Slim laptop with touchscreen.', 'laptops/huawei-matebook-x-pro'],
    ['iPhone 13 Pro', 'Phones', 42000, 'Triple camera and OLED display.', 'smartphones/iphone-13-pro'],
    ['AirPods Max', 'Audio', 24000, 'Over-ear noise cancelling headphones.', 'mobile-accessories/apple-airpods-max-silver'],
    ['HomePod Mini', 'Audio', 5500, 'Compact smart speaker.', 'mobile-accessories/apple-homepod-mini-cosmic-grey'],
    ['Apple Watch Series 4', 'Accessories', 9000, 'Fitness and heart rate tracking.', 'mobile-accessories/apple-watch-series-4-gold'],
    ['Lenovo Yoga 920', 'Laptops', 39000, '2-in-1 convertible laptop.', 'laptops/lenovo-yoga-920'],
    ['iPhone X', 'Phones', 18000, 'OLED display and Face ID.', 'smartphones/iphone-x'],
    ['Samsung Galaxy S10', 'Phones', 16000, 'Bright AMOLED screen.', 'smartphones/samsung-galaxy-s10'],
    ['Oppo F19 Pro Plus', 'Phones', 12000, 'Fast charging and 5G.', 'smartphones/oppo-f19-pro-plus'],
    ['Realme XT', 'Phones', 8000, '64MP camera.', 'smartphones/realme-xt'],
    ['iPad Mini', 'Tablets', 30000, 'Small and powerful tablet.', 'tablets/ipad-mini-2021-starlight'],
    ['Galaxy Tab S8 Plus', 'Tablets', 34000, 'Large screen for work and fun.', 'tablets/samsung-galaxy-tab-s8-plus-grey'],
    ['Beats Flex', 'Audio', 2500, 'Wireless neckband earphones.', 'mobile-accessories/beats-flex-wireless-earphones'],
    ['Amazon Echo Plus', 'Audio', 6000, 'Smart speaker with voice control.', 'mobile-accessories/amazon-echo-plus'],
    ['Wireless Charger', 'Accessories', 2200, 'Wireless charging pad.', 'mobile-accessories/apple-airpower-wireless-charger'],
    ['iPhone Charger', 'Accessories', 900, 'Original style power adapter.', 'mobile-accessories/apple-iphone-charger'],
    ['iPhone 5s', 'Phones', 5000, 'Compact classic iPhone.', 'smartphones/iphone-5s'],
    ['iPhone 6', 'Phones', 6500, 'Slim design with Touch ID.', 'smartphones/iphone-6'],
    ['Oppo A57', 'Phones', 7000, 'Big battery phone.', 'smartphones/oppo-a57'],
    ['Oppo K1', 'Phones', 8500, 'In-display fingerprint.', 'smartphones/oppo-k1'],
    ['Realme C35', 'Phones', 6800, '50MP camera.', 'smartphones/realme-c35'],
    ['Realme X', 'Phones', 9500, 'Pop-up selfie camera.', 'smartphones/realme-x'],
    ['Samsung Galaxy S7', 'Phones', 7500, 'Water resistant phone.', 'smartphones/samsung-galaxy-s7'],
    ['Samsung Galaxy S8', 'Phones', 9800, 'Curved display.', 'smartphones/samsung-galaxy-s8'],
    ['Vivo S1', 'Phones', 8200, 'Triple rear camera.', 'smartphones/vivo-s1'],
    ['Vivo V9', 'Phones', 7800, 'Full view display.', 'smartphones/vivo-v9'],
    ['Vivo X21', 'Phones', 11000, 'Premium Vivo phone.', 'smartphones/vivo-x21'],
    ['Samsung Galaxy Tab', 'Tablets', 14000, 'Everyday tablet for study.', 'tablets/samsung-galaxy-tab-white'],
    ['AirPods', 'Audio', 7500, 'True wireless earbuds.', 'mobile-accessories/apple-airpods'],
    ['MagSafe Battery Pack', 'Accessories', 4500, 'Magnetic power bank.', 'mobile-accessories/apple-magsafe-battery-pack'],
    ['iPhone 12 Silicone Case', 'Accessories', 1200, 'Soft MagSafe case.', 'mobile-accessories/iphone-12-silicone-case-with-magsafe-plum'],
    ['Monopod', 'Accessories', 600, 'Stable photo support.', 'mobile-accessories/monopod'],
    ['Selfie Lamp', 'Accessories', 700, 'Clip-on ring light.', 'mobile-accessories/selfie-lamp-with-iphone'],
    ['Selfie Stick', 'Accessories', 450, 'Extendable selfie stick.', 'mobile-accessories/selfie-stick-monopod'],
    ['Studio Camera Pedestal', 'Accessories', 9500, 'Pedestal for video studios.', 'mobile-accessories/tv-studio-camera-pedestal'],
  ];
  final batch = db.batch();
  for (var n = 0; n < items.length; n++) {
    final p = items[n];
    batch.set(db.collection('products').doc('p$n'), {
      'name': p[0], 'category': p[1], 'price': p[2], 'description': p[3],
      'imageUrl': 'https://cdn.dummyjson.com/product-images/${p[4]}/thumbnail.webp',
    });
  }
  await batch.commit();
}

class ProductTile extends StatelessWidget {
  final Doc p;
  const ProductTile(this.p, {super.key});
  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Details(p))),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Center(child: photo(p['imageUrl']))),
              Text(p['name'], maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${p['price']} EGP', style: const TextStyle(
                  color: Colors.indigo, fontSize: 16, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
      );
}

Widget grid(Iterable<Doc> list) => GridView.extent(
      maxCrossAxisExtent: 220,
      childAspectRatio: 0.8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [for (final p in list) ProductTile(p)],
    );

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String search = '', category = 'All';
  bool cheapFirst = true;
  double maxPrice = 100000;

  @override
  Widget build(BuildContext context) => live(db.collection('products'), (all) {
        if (all.isEmpty) {
          return const Center(child: FilledButton(onPressed: seed, child: Text('Load products into Firebase')));
        }
        final cats = ['All', ...{for (final p in all) p['category'] as String}];
        final list = all.where((p) =>
            (category == 'All' || p['category'] == category) &&
            (p['price'] as num) <= maxPrice &&
            (p['name'] as String).toLowerCase().contains(search.toLowerCase())).toList()
          ..sort((a, b) => (a['price'] as num).compareTo(b['price'] as num) * (cheapFirst ? 1 : -1));
        return ListView(padding: const EdgeInsets.all(12), children: [
          TextFormField(
            initialValue: search,
            decoration: InputDecoration(
              hintText: 'Search products',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                  icon: Icon(cheapFirst ? Icons.arrow_upward : Icons.arrow_downward),
                  onPressed: () => setState(() => cheapFirst = !cheapFirst)),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => search = v),
          ),
          Wrap(spacing: 8, children: [
            for (final c in cats)
              ChoiceChip(label: Text(c), selected: c == category, onSelected: (_) => setState(() => category = c)),
          ]),
          Text('Max price: ${maxPrice.round()} EGP'),
          Slider(value: maxPrice, max: 100000, divisions: 100, onChanged: (v) => setState(() => maxPrice = v)),
          if (list.isEmpty) const Center(child: Text('No products found')),
          grid(list),
        ]);
      });
}

class Details extends StatelessWidget {
  final Doc p;
  const Details(this.p, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(p['name']), actions: [
          StreamBuilder<Doc>(
            stream: mine('favorites').doc(p.id).snapshots(),
            builder: (_, s) {
              final fav = s.data?.exists ?? false;
              return IconButton(
                icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: Colors.red),
                onPressed: () => fav
                    ? mine('favorites').doc(p.id).delete()
                    : mine('favorites').doc(p.id).set({'productId': p.id}),
              );
            },
          ),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(height: 280, child: photo(p['imageUrl'])),
          const SizedBox(height: 16),
          Text(p['name'], style: Theme.of(context).textTheme.headlineSmall),
          Text('${p['price']} EGP', style: const TextStyle(fontSize: 22, color: Colors.indigo)),
          const SizedBox(height: 8),
          Text(p['description']),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Add to Cart'),
            onPressed: () {
              mine('cart').doc(p.id).set({
                'name': p['name'], 'price': p['price'], 'qty': FieldValue.increment(1),
              }, SetOptions(merge: true));
              toast(context, 'Added to cart');
            },
          ),
        ]),
      );
}

class Wishlist extends StatelessWidget {
  const Wishlist({super.key});
  @override
  Widget build(BuildContext context) => live(mine('favorites'), (favs) {
        if (favs.isEmpty) return const Center(child: Text('Your wishlist is empty'));
        final ids = favs.map((f) => f.id).toSet();
        return live(db.collection('products'), (all) =>
            ListView(padding: const EdgeInsets.all(12), children: [grid(all.where((p) => ids.contains(p.id)))]));
      });
}

class Cart extends StatelessWidget {
  const Cart({super.key});

  Future<void> order(BuildContext context, List<Doc> items, num total) async {
    var address = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delivery address'),
        content: TextField(onChanged: (v) => address = v),
        actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Place order'))],
      ),
    );
    if (ok != true || !context.mounted) return;
    if (address.trim().isEmpty) return toast(context, 'Address is required');
    final batch = db.batch();
    batch.set(mine('orders').doc(), {
      'items': [for (final d in items) d.data()],
      'total': total, 'address': address.trim(), 'date': Timestamp.now(),
    });
    for (final d in items) {
      batch.delete(d.reference);
    }
    await batch.commit();
    if (context.mounted) toast(context, 'Order placed');
  }

  @override
  Widget build(BuildContext context) => live(mine('cart'), (items) {
        if (items.isEmpty) return const Center(child: Text('Your cart is empty'));
        final total = items.fold<num>(0, (t, d) => t + d['price'] * d['qty']);
        return Column(children: [
          Expanded(
            child: ListView(children: [
              for (final d in items)
                ListTile(
                  title: Text(d['name']),
                  subtitle: Text('${d['price']} EGP'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () => d['qty'] > 1
                            ? d.reference.update({'qty': FieldValue.increment(-1)})
                            : d.reference.delete()),
                    Text('${d['qty']}'),
                    IconButton(icon: const Icon(Icons.add), onPressed: () => d.reference.update({'qty': FieldValue.increment(1)})),
                    IconButton(icon: const Icon(Icons.delete), onPressed: () => d.reference.delete()),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(onPressed: () => order(context, items, total), child: Text('Checkout: $total EGP')),
          ),
        ]);
      });
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        StreamBuilder<Doc>(
          stream: db.collection('users').doc(auth.currentUser!.uid).snapshots(),
          builder: (_, s) => ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(s.data?.data()?['name'] ?? ''),
            subtitle: Text(auth.currentUser?.email ?? ''),
            trailing: IconButton(icon: const Icon(Icons.logout), onPressed: auth.signOut),
          ),
        ),
        const Text('Order History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Expanded(
          child: live(mine('orders').orderBy('date', descending: true), (orders) => orders.isEmpty
              ? const Center(child: Text('No orders yet'))
              : ListView(children: [
                  for (final o in orders)
                    ExpansionTile(
                      title: Text('${o['total']} EGP'),
                      subtitle: Text('${(o['date'] as Timestamp).toDate().toString().substring(0, 16)} - ${o['address']}'),
                      children: [for (final x in o['items']) ListTile(title: Text(x['name']), trailing: Text('x${x['qty']}'))],
                    ),
                ])),
        ),
      ]);
}