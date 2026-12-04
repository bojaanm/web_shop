import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'cart.dart';
import 'main.dart';
import 'models.dart';
import 'package:url_launcher/url_launcher.dart';

final db = FirebaseFirestore.instance;

Future<void> googleLogin() =>
    FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());

Widget productImage(String url, {double? h}) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
        height: h,
        width: double.infinity,
        child: url.isEmpty
            ? Container(
                color: sand,
                child: const Icon(Icons.image_outlined,
                    size: 48, color: terracotta))
            : Image.network(url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    color: sand,
                    child: const Icon(Icons.broken_image_outlined)))));

class Shell extends StatelessWidget {
  final Widget child;
  const Shell(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: cream,
          surfaceTintColor: cream,
          toolbarHeight: 72,
          title: InkWell(
              onTap: () => context.go('/'),
              child: Text('Verivo',
                  style: GoogleFonts.fraunces(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: terracotta))),
          actions: [
            StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (_, s) => s.data == null
                  ? TextButton.icon(
                      onPressed: googleLogin,
                      icon: const Icon(Icons.login),
                      label: const Text('Google prijava'))
                  : PopupMenuButton<String>(
                      icon: CircleAvatar(
                          backgroundImage: s.data!.photoURL != null
                              ? NetworkImage(s.data!.photoURL!)
                              : null,
                          child: s.data!.photoURL == null
                              ? const Icon(Icons.person)
                              : null),
                      onSelected: (v) => v == 'admin'
                          ? context.go('/admin')
                          : FirebaseAuth.instance.signOut(),
                      itemBuilder: (_) => [
                            PopupMenuItem(
                                enabled: false,
                                child: Text(s.data!.displayName ??
                                    s.data!.email ??
                                    '')),
                            const PopupMenuItem(
                                value: 'admin', child: Text('Admin panel')),
                            const PopupMenuItem(
                                value: 'out', child: Text('Odjava')),
                          ]),
            ),
            ListenableBuilder(
              listenable: Cart.i,
              builder: (_, __) => IconButton(
                  onPressed: () => context.go('/korpa'),
                  icon: Badge(
                      isLabelVisible: Cart.i.count > 0,
                      label: Text('${Cart.i.count}'),
                      child: const Icon(Icons.shopping_bag_outlined))),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: child)),
      );
}

// ---------------------------------------------------------------- SHOP
class ShopPage extends StatefulWidget {
  const ShopPage({super.key});
  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  String q = '', cat = '', sort = 'novo';
  RangeValues range = const RangeValues(0, 1000);
  bool onlyStock = false;

  @override
  Widget build(BuildContext context) =>
      Shell(StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('products').snapshots(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          var list = snap.data!.docs
              .map(Product.fromDoc)
              .where((p) => p.active)
              .toList();
          final maxP = list
              .fold<double>(100, (m, p) => p.price > m ? p.price : m)
              .ceilToDouble();
          list = list
              .where((p) =>
                  (cat.isEmpty || p.category == cat) &&
                  p.name.toLowerCase().contains(q.toLowerCase()) &&
                  p.price >= range.start &&
                  p.price <= (range.end >= 1000 ? maxP : range.end) &&
                  (!onlyStock || p.stock > 0))
              .toList();
          if (sort == 'jeftino')
            list.sort((a, b) => a.price.compareTo(b.price));
          if (sort == 'skupo') list.sort((a, b) => b.price.compareTo(a.price));
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(
                child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                  color: sand, borderRadius: BorderRadius.circular(28)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Odjeća za svakoga',
                        style: GoogleFonts.fraunces(
                            fontSize: 38, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    const Text('Plaćanje pouzećem, dostava 12 KM.',
                        style: TextStyle(fontSize: 17)),
                  ]),
            )),
            SliverToBoxAdapter(
                child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      ChoiceChip(
                          label: const Text('Sve'),
                          selected: cat.isEmpty,
                          onSelected: (_) => setState(() => cat = '')),
                      for (final c in categories)
                        ChoiceChip(
                            label: Text(c),
                            selected: cat == c,
                            onSelected: (_) => setState(() => cat = c)),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                              width: 260,
                              child: TextField(
                                  decoration: const InputDecoration(
                                      hintText: 'Pretraga...',
                                      prefixIcon: Icon(Icons.search)),
                                  onChanged: (v) => setState(() => q = v))),
                          DropdownButton<String>(
                              value: sort,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                    value: 'novo',
                                    child: Text('Sortiraj: zadano')),
                                DropdownMenuItem(
                                    value: 'jeftino', child: Text('Cijena ↑')),
                                DropdownMenuItem(
                                    value: 'skupo', child: Text('Cijena ↓')),
                              ],
                              onChanged: (v) => setState(() => sort = v!)),
                          SizedBox(
                              width: 300,
                              child: Row(children: [
                                const Text('Cijena'),
                                Expanded(
                                    child: RangeSlider(
                                        values: RangeValues(
                                            range.start.clamp(0, maxP),
                                            range.end.clamp(0, maxP)),
                                        min: 0,
                                        max: maxP,
                                        activeColor: terracotta,
                                        labels: RangeLabels(
                                            '${range.start.round()}',
                                            '${range.end.round()}'),
                                        onChanged: (r) =>
                                            setState(() => range = r))),
                              ])),
                          FilterChip(
                              label: const Text('Samo na stanju'),
                              selected: onlyStock,
                              onSelected: (v) => setState(() => onlyStock = v)),
                        ]),
                  ]),
            )),
            if (list.isEmpty)
              const SliverFillRemaining(
                  hasScrollBody: false,
                  child:
                      Center(child: Text('Nema artikala za zadate filtere.')))
            else
              SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 280,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 0.72),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _Tile(list[i]),
                  )),
          ]);
        },
      ));
}

class _Tile extends StatelessWidget {
  final Product p;
  const _Tile(this.p);
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go('/artikal/${p.id}'),
        child: Card(
            child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: productImage(p.image)),
                      const SizedBox(height: 10),
                      Text(p.category,
                          style:
                              const TextStyle(fontSize: 12, color: terracotta)),
                      Text(p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text(km(p.price),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 17)),
                        const Spacer(),
                        if (p.stock == 0)
                          const Text('Nema na stanju',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.red)),
                      ]),
                    ]))),
      );
}

// ---------------------------------------------------------------- DETALJI
class ProductPage extends StatefulWidget {
  final String id;
  const ProductPage(this.id, {super.key});
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  int qty = 1;
  @override
  Widget build(BuildContext context) =>
      Shell(StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: db.collection('products').doc(widget.id).snapshots(),
        builder: (_, s) {
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          if (!s.data!.exists)
            return const Center(child: Text('Artikal nije pronađen.'));
          final p = Product.fromDoc(s.data!);
          final image = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, minWidth: 280),
              child: productImage(p.image, h: 420));
          final info = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, minWidth: 280),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton.icon(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Nazad u shop')),
                    Text(p.category, style: const TextStyle(color: terracotta)),
                    Text(p.name,
                        style: GoogleFonts.fraunces(
                            fontSize: 34, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(km(p.price),
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Text(p.desc,
                        style: const TextStyle(fontSize: 16, height: 1.5)),
                    const SizedBox(height: 12),
                    Text(
                        p.stock > 0
                            ? 'Na stanju: ${p.stock}'
                            : 'Trenutno nema na stanju',
                        style: TextStyle(
                            color: p.stock > 0
                                ? Colors.green.shade700
                                : Colors.red)),
                    const SizedBox(height: 20),
                    if (p.stock > 0)
                      Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                  onPressed: qty > 1
                                      ? () => setState(() => qty--)
                                      : null,
                                  icon:
                                      const Icon(Icons.remove_circle_outline)),
                              Text('$qty',
                                  style: const TextStyle(fontSize: 18)),
                              IconButton(
                                  onPressed: qty < p.stock
                                      ? () => setState(() => qty++)
                                      : null,
                                  icon: const Icon(Icons.add_circle_outline)),
                            ]),
                            FilledButton.icon(
                                onPressed: () {
                                  Cart.i.add(p, qty);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Dodano u korpu')));
                                },
                                icon: const Icon(Icons.add_shopping_cart),
                                label: const Text('U korpu')),
                            // OutlinedButton(onPressed: () => _reserve(context, p, qty), child: const Padding(
                            //     padding: EdgeInsets.all(14), child: Text('Rezerviši'))),
                          ]),
                  ]));
          return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child:
                  Wrap(spacing: 32, runSpacing: 24, children: [image, info]));
        },
      ));

  //Bivša funkcija za rezervaciju artikala, sada je uklonjena jer se prelazi na sistem narudžbi i plaćanja. Rezervacije više nisu podržane u ovoj verziji aplikacije.

  // Future<void> _reserve(BuildContext context, Product p, int qty) async {
  //   final name = TextEditingController(), phone = TextEditingController(), email = TextEditingController();
  //   final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
  //     title: Text('Rezervacija: ${p.name} × $qty'),
  //     content: SizedBox(width: 360, child: Column(mainAxisSize: MainAxisSize.min, children: [
  //       TextField(controller: name, decoration: const InputDecoration(labelText: 'Ime i prezime')),
  //       const SizedBox(height: 8),
  //       TextField(controller: phone, decoration: const InputDecoration(labelText: 'Telefon')),
  //       const SizedBox(height: 8),
  //       TextField(controller: email, decoration: const InputDecoration(labelText: 'E-mail')),
  //     ])),
  //     actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Odustani')),
  //       FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Rezerviši'))],
  //   ));
  //   if (ok != true || name.text.isEmpty || phone.text.isEmpty) return;
  //   final b = db.batch();
  //   b.set(db.collection('reservations').doc(), {
  //     'productId': p.id, 'productName': p.name, 'qty': qty, 'name': name.text, 'phone': phone.text,
  //     'email': email.text, 'status': 'aktivna', 'createdAt': FieldValue.serverTimestamp()});
  //   b.update(db.collection('products').doc(p.id), {'stock': p.stock - qty}); // rezervisano = skinuto sa zalihe
  //   if (email.text.contains('@')) {
  //     b.set(db.collection('mail').doc(), {'to': email.text, 'message': {
  //       'subject': 'Rezervacija – Topli dom',
  //       'html': '<p>Poštovani ${name.text}, rezervisali ste <b>${p.name} × $qty</b>. Kontaktiraćemo vas uskoro.</p>'}});
  //   }
  //   await b.commit();
  //   if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rezervacija poslana!')));
  // }
}

// ---------------------------------------------------------------- KORPA
class CartPage extends StatelessWidget {
  const CartPage({super.key});
  @override
  Widget build(BuildContext context) => Shell(ListenableBuilder(
        listenable: Cart.i,
        builder: (_, __) {
          final c = Cart.i;
          if (c.items.isEmpty) {
            return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Vaša korpa je prazna.',
                  style: TextStyle(fontSize: 20)),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Nazad u shop'))
            ]));
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('Korpa',
                style: GoogleFonts.fraunces(
                    fontSize: 32, fontWeight: FontWeight.w700)),
            for (final i in c.items.values)
              Card(
                  child: ListTile(
                      leading:
                          SizedBox(width: 56, child: productImage(i.image)),
                      title: Text(i.name),
                      subtitle: Text(km(i.price)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            onPressed: () => c.setQty(i.id, i.qty - 1),
                            icon: const Icon(Icons.remove)),
                        Text('${i.qty}'),
                        IconButton(
                            onPressed: () => c.setQty(i.id, i.qty + 1),
                            icon: const Icon(Icons.add)),
                        IconButton(
                            onPressed: () => c.setQty(i.id, 0),
                            icon: const Icon(Icons.delete_outline)),
                      ]))),
            const SizedBox(height: 12),
            _Totals(),
            const SizedBox(height: 12),
            Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                    onPressed: () => context.go('/checkout'),
                    child: const Text('Nastavi na plaćanje'))),
          ]);
        },
      ));
}

class _Totals extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              const Text('Artikli'),
              const Spacer(),
              Text(km(Cart.i.subtotal))
            ]),
            Row(children: [
              const Text('Dostava'),
              const Spacer(),
              Text(km(shippingFee))
            ]),
            const Divider(),
            Row(children: [
              const Text('Ukupno (pouzećem)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(km(Cart.i.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 18))
            ]),
          ])));
}

// ---------------------------------------------------------------- CHECKOUT

bool acceptedTerms = false; //prihvatanje uslova kupovine i politike privatnosti

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _k = GlobalKey<FormState>();
  final f = {
    for (final k in ['name', 'phone', 'email', 'address', 'city', 'note'])
      k: TextEditingController()
  };
  bool busy = false;

  Widget _f(String k, String label, {bool req = true, int lines = 1}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
              controller: f[k],
              maxLines: lines,
              decoration: InputDecoration(labelText: label),
              validator: (v) => req && (v == null || v.trim().isEmpty)
                  ? 'Obavezno polje'
                  : (k == 'email' && !v!.contains('@')
                      ? 'Neispravan e-mail'
                      : null)));

  Future<void> _submit() async {
    if (!_k.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final c = Cart.i;
      final ref = db.collection('orders').doc();
      final items = c.items.values.map((e) => e.toJson()).toList();
      final b = db.batch();
      b.set(ref, {
        'customer': {for (final e in f.entries) e.key: e.value.text.trim()},
        'items': items,
        'subtotal': c.subtotal,
        'shipping': shippingFee,
        'total': c.total,
        'payment': 'pouzeće',
        'status': 'novo',
        'createdAt': FieldValue.serverTimestamp()
      });
      for (final i in c.items.values) {
        final snap = await db.collection('products').doc(i.id).get();
        final stock = (snap.data()?['stock'] ?? 0) as int;
        if (stock < i.qty)
          throw 'Artikal "${i.name}" više nije dostupan u traženoj količini.';
        b.update(snap.reference, {'stock': stock - i.qty});
      }
      final rows = items
          .map((i) =>
              '<li>${i['name']} × ${i['qty']} – ${km(i['price'] * i['qty'])}</li>')
          .join();
      b.set(db.collection('mail').doc(), {
        'to': f['email']!.text.trim(),
        'message': {
          'subject':
              'Potvrda narudžbe #${ref.id.substring(0, 6).toUpperCase()} – Topli dom',
          'html':
              '<h2>Hvala na narudžbi!</h2><ul>$rows</ul><p>Dostava: ${km(shippingFee)}<br><b>Ukupno za plaćanje pouzećem: ${km(c.total)}</b></p>'
        }
      });
      await b.commit();
      c.clear();
      if (mounted) context.go('/hvala/${ref.id}');
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Shell(ListView(padding: const EdgeInsets.all(16), children: [
        Text('Završi narudžbu',
            style: GoogleFonts.fraunces(
                fontSize: 32, fontWeight: FontWeight.w700)),
        const Text('Bez registracije. Plaćanje pouzećem.'),
        const SizedBox(height: 16),
        Wrap(spacing: 24, runSpacing: 16, children: [
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, minWidth: 280),
              child: Form(
                  key: _k,
                  child: Column(children: [
                    _f('name', 'Ime i prezime'),
                    _f('phone', 'Telefon'),
                    _f('email', 'E-mail (za potvrdu)'),
                    _f('address', 'Adresa'),
                    _f('city', 'Grad'),
                    _f('note', 'Napomena', req: false, lines: 2),
                  ]))),
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360, minWidth: 280),
              child: Column(children: [
                _Totals(),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    final url = Uri.parse(
                      'https://docs.google.com/document/d/1cN7bvOZTbUnvjccfKfeSrS9Ftx4oHM1tVTRPAB_z8n8/edit?usp=sharing',
                    );

                    await launchUrl(
                      url,
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  child: const Text('Pročitaj uslove kupovine'),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: acceptedTerms,
                  onChanged: (value) {
                    setState(() {
                      acceptedTerms = value ?? false;
                    });
                  },
                  title: const Text(
                    'Slažem se sa uslovima kupovine i politikom privatnosti',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy || Cart.i.items.isEmpty || !acceptedTerms
                        ? null
                        : _submit,
                    child: busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Naruči'),
                  ),
                ),
              ])),
        ]),
      ]));
}

class ThanksPage extends StatelessWidget {
  final String id;
  const ThanksPage(this.id, {super.key});
  @override
  Widget build(BuildContext context) => Shell(Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.favorite, size: 64, color: terracotta),
        Text('Hvala na narudžbi!',
            style: GoogleFonts.fraunces(
                fontSize: 34, fontWeight: FontWeight.w700)),
        Text('Broj narudžbe: ${id.substring(0, 6).toUpperCase()}'),
        const Text('Potvrdu smo poslali na vaš e-mail.'),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Nastavi kupovinu')),
      ])));
}
