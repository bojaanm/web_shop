import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'models.dart';
import 'pages.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

const orderStatuses = [
  'novo',
  'potvrđeno',
  'poslano',
  'isporučeno',
  'otkazano'
];

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});
  @override
  Widget build(BuildContext context) => Shell(StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (_, a) {
          final u = a.data;
          if (u == null) {
            return Center(
                child: FilledButton.icon(
                    onPressed: googleLogin,
                    icon: const Icon(Icons.login),
                    label: const Text('Prijava Google računom')));
          }
          return StreamBuilder<DocumentSnapshot>(
            stream: db.collection('admins').doc(u.uid).snapshots(),
            builder: (_, s) {
              if (!s.hasData)
                return const Center(child: CircularProgressIndicator());
              if (!s.data!.exists) {
                return Center(
                    child: SelectableText(
                        'Nemate admin pristup.\nDodajte dokument admins/${u.uid} u Firestore.',
                        textAlign: TextAlign.center));
              }
              return DefaultTabController(
                  length: 3,
                  child: Column(children: [
                    const TabBar(tabs: [
                      Tab(text: 'Narudžbe'),
                      Tab(text: 'Artikli'),
                      //Tab(text: 'Rezervacije')
                    ]),
                    const Expanded(
                        child: TabBarView(children: [
                      _Orders(),
                      _Products(),
                      // _Reservations()
                    ])),
                  ]));
            },
          );
        },
      ));
}

class _Orders extends StatelessWidget {
  const _Orders();
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (_, s) {
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final d in s.data!.docs) _orderCard(d),
          ]);
        },
      );

  Widget _orderCard(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data(), c = Map<String, dynamic>.from(m['customer']);
    final date = (m['createdAt'] as Timestamp?)?.toDate();
    return Card(
        child: ExpansionTile(
      title: Text(
          '#${d.id.substring(0, 6).toUpperCase()} · ${c['name']} · ${km(m['total'])}'),
      subtitle: Text('${date ?? ''}  ·  ${m['status']}'),
      childrenPadding: const EdgeInsets.all(16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            '${c['phone']} · ${c['email']}\n${c['address']}, ${c['city']}\nNapomena: ${c['note']}'),
        const SizedBox(height: 8),
        for (final i in m['items'])
          Text('• ${i['name']} × ${i['qty']} – ${km(i['price'] * i['qty'])}'),
        const SizedBox(height: 8),
        DropdownButton<String>(
          value: m['status'],
          items: [
            for (final s in orderStatuses)
              DropdownMenuItem(value: s, child: Text(s))
          ],
          onChanged: (v) async {
            final b = db.batch();
            b.update(d.reference, {'status': v});
            if (c['email'] != null && c['email'].toString().contains('@')) {
              b.set(db.collection('mail').doc(), {
                'to': c['email'],
                'message': {
                  'subject':
                      'Status narudžbe #${d.id.substring(0, 6).toUpperCase()}: $v',
                  'html': '<p>Status vaše narudžbe je sada: <b>$v</b>.</p>'
                }
              });
            }
            if (v == 'otkazano' && m['status'] != 'otkazano') {
              for (final i in m['items']) {
                b.update(db.collection('products').doc(i['id']),
                    {'stock': FieldValue.increment(i['qty'])});
              }
            }
            await b.commit();
          },
        ),
      ],
    ));
  }
}

// bivša funkcija za rezervaciju artikala, sada je uklonjena jer se prelazi na sistem narudžbi i plaćanja. Rezervacije više nisu podržane u ovoj verziji aplikacije.
// class _Reservations extends StatelessWidget {
//   const _Reservations();
//   @override
//   Widget build(BuildContext context) =>
//       StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//         stream: db
//             .collection('reservations')
//             .orderBy('createdAt', descending: true)
//             .snapshots(),
//         builder: (_, s) {
//           if (!s.hasData)
//             return const Center(child: CircularProgressIndicator());
//           return ListView(padding: const EdgeInsets.all(12), children: [
//             for (final d in s.data!.docs)
//               Card(
//                   child: ListTile(
//                 title:
//                     Text('${d['productName']} × ${d['qty']} · ${d['status']}'),
//                 subtitle: Text('${d['name']} · ${d['phone']} · ${d['email']}'),
//                 trailing: d['status'] != 'aktivna'
//                     ? null
//                     : Row(mainAxisSize: MainAxisSize.min, children: [
//                         TextButton(
//                             onPressed: () =>
//                                 d.reference.update({'status': 'prodano'}),
//                             child: const Text('Prodano')),
//                         TextButton(
//                             onPressed: () async {
//                               final b = db.batch();
//                               b.update(d.reference, {'status': 'otkazana'});
//                               b.update(
//                                   db.collection('products').doc(d['productId']),
//                                   {'stock': FieldValue.increment(d['qty'])});
//                               await b.commit();
//                             },
//                             child: const Text('Otkaži')),
//                       ]),
//               )),
//           ]);
//         },
//       );
// }

class _Products extends StatelessWidget {
  const _Products();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context, null),
            icon: const Icon(Icons.add),
            label: const Text('Novi artikal')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('products').snapshots(),
          builder: (_, s) {
            if (!s.hasData)
              return const Center(child: CircularProgressIndicator());
            return ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                children: [
                  for (final d in s.data!.docs.map(Product.fromDoc))
                    Card(
                        child: ListTile(
                      leading:
                          SizedBox(width: 56, child: productImage(d.image)),
                      title: Text(d.name),
                      subtitle: Text(
                          '${km(d.price)} · zaliha ${d.stock} · ${d.category}${d.active ? '' : ' · SKRIVEN'}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _edit(context, d)),
                        IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                db.collection('products').doc(d.id).delete()),
                      ]),
                    )),
                ]);
          },
        ),
      );

  Future<void> _edit(BuildContext context, Product? p) async {
    final name = TextEditingController(text: p?.name),
        desc = TextEditingController(text: p?.desc),
        price = TextEditingController(text: p?.price.toString()),
        stock = TextEditingController(text: p?.stock.toString()),
        image = TextEditingController(text: p?.image);
    String cat =
        p?.category.isNotEmpty == true ? p!.category : categories.first;
    bool active = p?.active ?? true;
    PlatformFile? picked;
    bool saving = false;
    await showDialog(
        context: context,
        builder: (c) => StatefulBuilder(
            builder: (c, set) => AlertDialog(
                  title: Text(p == null ? 'Novi artikal' : 'Uredi artikal'),
                  content: SizedBox(
                      width: 420,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        TextField(
                            controller: name,
                            decoration:
                                const InputDecoration(labelText: 'Naziv')),
                        const SizedBox(height: 8),
                        TextField(
                            controller: desc,
                            maxLines: 3,
                            decoration:
                                const InputDecoration(labelText: 'Opis')),
                        const SizedBox(height: 8),
                        TextField(
                            controller: price,
                            decoration: const InputDecoration(
                                labelText: 'Cijena (KM)')),
                        const SizedBox(height: 8),
                        TextField(
                            controller: stock,
                            decoration:
                                const InputDecoration(labelText: 'Zaliha')),
                        const SizedBox(height: 8),
                        Row(children: [
                          //image uploader
                          Expanded(
                              child: Text(
                                  picked?.name ??
                                      (image.text.isEmpty
                                          ? 'Nema slike'
                                          : 'Trenutna slika je sačuvana'),
                                  overflow: TextOverflow.ellipsis)),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Odaberi sliku'),
                            onPressed: () async {
                              final r = await FilePicker.platform.pickFiles(
                                  type: FileType.image, withData: true);
                              if (r != null) set(() => picked = r.files.first);
                            },
                          ),
                        ]),
                        DropdownButtonFormField<String>(
                            value: cat,
                            items: [
                              for (final x in categories)
                                DropdownMenuItem(value: x, child: Text(x))
                            ],
                            onChanged: (v) => cat = v!),
                        SwitchListTile(
                            title: const Text('Vidljiv u shopu'),
                            value: active,
                            onChanged: (v) => set(() => active = v)),
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Odustani')),
                    FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              set(() => saving = true);
                              try {
                                var url = image.text;
                                if (picked?.bytes != null) {
                                  final ext = (picked!.extension ?? 'jpeg')
                                      .toLowerCase()
                                      .replaceAll('jpg', 'jpeg');
                                  final ref = FirebaseStorage.instance.ref(
                                      'products/${DateTime.now().millisecondsSinceEpoch}_${picked!.name}');
                                  await ref.putData(
                                      picked!.bytes!,
                                      SettableMetadata(
                                          contentType: 'image/$ext'));
                                  url = await ref.getDownloadURL();
                                }
                                final data = {
                                  'name': name.text,
                                  'desc': desc.text,
                                  'category': cat,
                                  'image': url,
                                  'active': active,
                                  'price': double.tryParse(
                                          price.text.replaceAll(',', '.')) ??
                                      0,
                                  'stock': int.tryParse(stock.text) ?? 0,
                                };
                                p == null
                                    ? await db.collection('products').add(data)
                                    : await db
                                        .collection('products')
                                        .doc(p.id)
                                        .update(data);
                                if (c.mounted) Navigator.pop(c);
                              } catch (e) {
                                set(() => saving = false);
                                if (c.mounted)
                                  ScaffoldMessenger.of(c).showSnackBar(
                                      SnackBar(content: Text('Greška: $e')));
                              }
                            },
                      child: Text(saving ? 'Spremam...' : 'Sačuvaj'),
                    ),
                  ],
                )));
  }
}
