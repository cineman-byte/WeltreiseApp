import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const WeltReisenApp());

enum Kategorie { land, stadt, sehenswuerdigkeit, flughafen }

extension KategorieX on Kategorie {
  String get label => ['Land', 'Stadt', 'Sehenswürdigkeit', 'Flughafen'][index];
  IconData get icon => [Icons.public, Icons.location_city, Icons.attractions, Icons.flight][index];
}

class Ort {
  String name;
  Kategorie kategorie;
  LatLng position;
  bool besucht;
  bool geplant;

  Ort({required this.name, required this.kategorie, required this.position,
      this.besucht = false, this.geplant = false});

  Map<String, dynamic> toJson() => {
    'name': name, 'kategorie': kategorie.index,
    'lat': position.latitude, 'lng': position.longitude,
    'besucht': besucht, 'geplant': geplant,
  };

  factory Ort.fromJson(Map<String, dynamic> j) => Ort(
    name: j['name'], kategorie: Kategorie.values[j['kategorie']],
    position: LatLng(j['lat'], j['lng']),
    besucht: j['besucht'], geplant: j['geplant'],
  );
}

// Vorinstallierte Highlights: [Name, Kategorie(0=Land,1=Stadt,2=Sehenswürdigkeit,3=Flughafen), Breite, Länge]
const List<List<dynamic>> highlights = [
  // Länder
  ['Deutschland', 0, 51.16, 10.45], ['Frankreich', 0, 46.6, 2.2],
  ['Italien', 0, 42.8, 12.5], ['Spanien', 0, 40.2, -3.7],
  ['Österreich', 0, 47.5, 14.5], ['Schweiz', 0, 46.8, 8.2],
  ['Niederlande', 0, 52.1, 5.3], ['Belgien', 0, 50.5, 4.5],
  ['Portugal', 0, 39.4, -8.2], ['Griechenland', 0, 39.1, 21.8],
  ['Türkei', 0, 39.0, 35.2], ['USA', 0, 39.8, -98.6],
  ['Kanada', 0, 56.1, -106.3], ['Brasilien', 0, -14.2, -51.9],
  ['Argentinien', 0, -38.4, -63.6], ['Australien', 0, -25.3, 133.8],
  ['Japan', 0, 36.2, 138.3], ['China', 0, 35.9, 104.2],
  ['Indien', 0, 20.6, 79.0], ['Thailand', 0, 15.9, 100.99],
  ['Südafrika', 0, -30.6, 22.9], ['Ägypten', 0, 26.8, 30.8],
  ['Marokko', 0, 31.8, -7.1], ['Norwegen', 0, 60.5, 8.5],
  ['Schweden', 0, 60.1, 18.6], ['Dänemark', 0, 56.3, 9.5],
  ['Polen', 0, 51.9, 19.1], ['Kroatien', 0, 45.1, 15.2],
  // Städte
  ['Berlin', 1, 52.52, 13.405], ['München', 1, 48.14, 11.58],
  ['Hamburg', 1, 53.55, 9.99], ['Köln', 1, 50.94, 6.96],
  ['Frankfurt am Main', 1, 50.11, 8.68], ['Wien', 1, 48.21, 16.37],
  ['Zürich', 1, 47.38, 8.54], ['Paris', 1, 48.86, 2.35],
  ['London', 1, 51.51, -0.13], ['Rom', 1, 41.9, 12.5],
  ['Venedig', 1, 45.44, 12.34], ['Florenz', 1, 43.77, 11.26],
  ['Barcelona', 1, 41.39, 2.17], ['Madrid', 1, 40.42, -3.7],
  ['Amsterdam', 1, 52.37, 4.9], ['Brüssel', 1, 50.85, 4.35],
  ['Lissabon', 1, 38.72, -9.14], ['Athen', 1, 37.98, 23.73],
  ['Istanbul', 1, 41.01, 28.98], ['New York', 1, 40.71, -74.01],
  ['Los Angeles', 1, 34.05, -118.24], ['San Francisco', 1, 37.77, -122.42],
  ['Las Vegas', 1, 36.17, -115.14], ['Toronto', 1, 43.65, -79.38],
  ['Rio de Janeiro', 1, -22.91, -43.17], ['Buenos Aires', 1, -34.6, -58.38],
  ['Sydney', 1, -33.87, 151.21], ['Melbourne', 1, -37.81, 144.96],
  ['Tokio', 1, 35.68, 139.69], ['Kyoto', 1, 35.01, 135.77],
  ['Peking', 1, 39.9, 116.41], ['Shanghai', 1, 31.23, 121.47],
  ['Mumbai', 1, 19.08, 72.88], ['Delhi', 1, 28.61, 77.21],
  ['Bangkok', 1, 13.76, 100.5], ['Dubai', 1, 25.2, 55.27],
  ['Kapstadt', 1, -33.92, 18.42], ['Kairo', 1, 30.04, 31.24],
  ['Marrakesch', 1, 31.63, -7.99], ['Stockholm', 1, 59.33, 18.06],
  ['Oslo', 1, 59.91, 10.75], ['Kopenhagen', 1, 55.68, 12.57],
  ['Prag', 1, 50.08, 14.44], ['Warschau', 1, 52.23, 21.01],
  ['Budapest', 1, 47.5, 19.04], ['Singapur', 1, 1.35, 103.82],
  ['Hongkong', 1, 22.32, 114.17], ['Seoul', 1, 37.57, 126.98],
  // Sehenswürdigkeiten
  ['Eiffelturm, Paris', 2, 48.8584, 2.2945], ['Louvre, Paris', 2, 48.8606, 2.3376],
  ['Kölner Dom', 2, 50.9413, 6.9583], ['Brandenburger Tor, Berlin', 2, 52.5163, 13.3777],
  ['Schloss Neuschwanstein', 2, 47.5576, 10.7498], ['Holztor, Hamburg', 2, 53.5413, 9.9841],
  ['Frauenkirche, Dresden', 2, 51.0519, 13.7436], ['Zugspitze', 2, 47.4211, 10.9853],
  ['Schloss Versailles', 2, 48.8049, 2.1204], ['Mont Saint-Michel', 2, 48.6361, -1.5115],
  ['Kolosseum, Rom', 2, 41.8902, 12.4922], ['Vatikan, Petersdom', 2, 41.9022, 12.4539],
  ['Schiefer Turm von Pisa', 2, 43.723, 10.3966], ['Vesuv', 2, 40.8214, 14.426],
  ['Sagrada Família, Barcelona', 2, 41.4036, 2.1744], ['Park Güell, Barcelona', 2, 41.4145, 2.1527],
  ['Alhambra, Granada', 2, 37.1761, -3.5881], ['Akkulink? Nein: Akropolis, Athen', 2, 37.9715, 23.7267],
  ['Metéora-Klöster, Griechenland', 2, 39.7217, 21.6306], ['Freiheitsstatue, New York', 2, 40.6892, -74.0445],
  ['Grand Canyon', 2, 36.107, -112.113], ['Yellowstone NP', 2, 44.428, -110.588],
  ['Niagarafälle', 2, 43.0962, -79.0377], ['Golden Gate Bridge', 2, 37.8199, -122.4783],
  ['Christusstatue, Rio', 2, -22.9519, -43.2105], ['Machu Picchu', 2, -13.1631, -72.545],
  ['Chichén Itzá', 2, 20.6843, -88.5678], ['Große Mauer, China', 2, 40.4319, 116.5704],
  ['Verbotene Stadt, Peking', 2, 39.9163, 116.3972], ['Terrakotta-Armee, Xi\'an', 2, 34.3848, 109.2785],
  ['Fujisan, Japan', 2, 35.3606, 138.7274], ['Fushimi-Inari-Schrein, Kyoto', 2, 34.9671, 135.7727],
  ['Taj Mahal, Indien', 2, 27.1751, 78.0421], ['Ayutthaya, Thailand', 2, 14.3532, 100.5776],
  ['Pyramiden von Gizeh', 2, 29.9792, 31.1342], ['Serengeti, Tansania', 2, -2.3333, 34.8333],
  ['Viktoriafälle', 2, -17.9243, 25.8572], ['Tafelberg, Kapstadt', 2, -33.9628, 18.4098],
  ['Ayers Rock (Uluru)', 2, -25.3444, 131.0369], ['Großes Barriereriff', 2, -18.2871, 147.6992],
  ['Sydney Opera House', 2, -33.8568, 151.2153], ['Petra, Jordanien', 2, 30.3285, 35.4444],
  ['Angkor Wat, Kambodscha', 2, 13.4125, 103.867], ['Sagrada: Park Güell ok',
    2, 41.4145, 2.1527],
  // Flughäfen
  ['Flughafen Frankfurt (FRA)', 3, 50.0379, 8.5622], ['Flughafen München (MUC)', 3, 48.3538, 11.7861],
  ['Flughafen Berlin (BER)', 3, 52.3667, 13.5033], ['Flughafen Hamburg (HAM)', 3, 53.6304, 9.9882],
  ['Flughafen Düsseldorf (DUS)', 3, 51.2895, 6.7668], ['Flughafen Stuttgart (STR)', 3, 48.6899, 9.222],
  ['Flughafen Wien (VIE)', 3, 48.1103, 16.5697], ['Flughafen Zürich (ZRH)', 3, 47.4647, 8.5492],
  ['Flughafen Paris-Charles de Gaulle (CDG)', 3, 49.0097, 2.5479], ['Flughafen London-Heathrow (LHR)', 3, 51.47, -0.4543],
  ['Flughafen Amsterdam-Schiphol (AMS)', 3, 52.3086, 4.7639], ['Flughafen Madrid-Barajas (MAD)', 3, 40.4839, -3.5689],
  ['Flughafen Rom-Fiumicino (FCO)', 3, 41.8003, 12.2389], ['Flughafen Lissabon (LIS)', 3, 38.7742, -9.1342],
  ['Flughafen Athen (ATH)', 3, 37.9364, 23.9445], ['Flughafen Istanbul (IST)', 3, 41.2753, 28.7519],
  ['Flughafen New York-JFK (JFK)', 3, 40.6413, -73.7781], ['Flughafen Los Angeles (LAX)', 3, 33.9416, -118.4085],
  ['Flughafen Dubai (DXB)', 3, 25.2532, 55.3657], ['Flughafen Singapur-Changi (SIN)', 3, 1.3644, 103.9915],
  ['Flughafen Tokio-Haneda (HND)', 3, 35.5494, 139.7798], ['Flughafen Sydney (SYD)', 3, -33.9399, 151.1753],
  ['Flughafen Bangkok (BKK)', 3, 13.69, 100.7501], ['Flughafen Kapstadt (CPT)', 3, -33.9715, 18.6021],
];

class WeltReisenApp extends StatelessWidget {
  const WeltReisenApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WeltReisen',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF00897B), useMaterial3: true),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Ort> orte = [];
  int tabIndex = 0;
  bool lade = true;
  TextEditingController suchCtrl = TextEditingController();
  List<dynamic> suchErgebnisse = [];
  Kategorie suchKategorie = Kategorie.sehenswuerdigkeit;

  @override
  void initState() { super.initState(); laden(); }

  Future<void> laden() async {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString('orte');
    List<Ort> geladen = [];
    if (s != null) {
      geladen = (jsonDecode(s) as List).map((e) => Ort.fromJson(e)).toList();
    } else {
      geladen = highlights.map((h) => Ort(
        name: h[0] as String, kategorie: Kategorie.values[h[1] as int],
        position: LatLng(h[2] as double, h[3] as double))).toList();
    }
    setState(() { orte = geladen; lade = false; });
    speichern();
  }

  Future<void> speichern() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('orte', jsonEncode(orte.map((o) => o.toJson()).toList()));
  }

  Future<void> ortSuchen() async {
    final q = suchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => suchErgebnisse = []);
    final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=$q&format=json&limit=5');
    try {
      final r = await http.get(url, headers: {'User-Agent': 'WeltReisenApp/1.0'});
      if (r.statusCode == 200) {
        setState(() => suchErgebnisse = jsonDecode(r.body) as List);
      }
    } catch (_) {}
    if (!mounted) return;
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Ort hinzufügen'),
      content: SizedBox(
        width: 300,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: suchCtrl, decoration: const InputDecoration(
            labelText: 'Name des Ortes / der Sehenswürdigkeit')),
          const SizedBox(height: 12),
          DropdownButton<Kategorie>(
            value: suchKategorie,
            items: Kategorie.values.map((k) => DropdownMenuItem(
              value: k, child: Row(children: [
                Icon(k.icon, size: 18), const SizedBox(width: 8), Text(k.label)]))).toList(),
            onChanged: (k) => setState(() => suchKategorie = k!),
          ),
          const SizedBox(height: 12),
          ...suchErgebnisse.map((e) => ListTile(
            dense: true,
            title: Text(e['display_name'], maxLines: 2, style: const TextStyle(fontSize: 13)),
            onTap: () {
              setState(() {
                orte.add(Ort(
                  name: suchCtrl.text.trim().isEmpty ? e['display_name'].split(',')[0] : suchCtrl.text.trim(),
                  kategorie: suchKategorie,
                  position: LatLng(double.parse(e['lat']), double.parse(e['lon'])),
                  besucht: true));
              });
              speichern();
              Navigator.pop(context);
            })),
          if (suchErgebnisse.isEmpty) const Text('Tippe auf ein Suchergebnis unten, um es hinzuzufügen. Erst suchen, dann erscheinen Treffer hier.'),
        ]),
      ),
      actions: [
        TextButton(onPressed: () async {
          final q2 = suchCtrl.text.trim();
          if (q2.isEmpty) return;
          final r = await http.get(
            Uri.parse('https://nominatim.openstreetmap.org/search?q=$q2&format=json&limit=5'),
            headers: {'User-Agent': 'WeltReisenApp/1.0'});
          if (r.statusCode == 200) setState(() => suchErgebnisse = jsonDecode(r.body) as List);
        }, child: const Text('Suchen')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Schließen')),
      ],
    ));
  }

  void toggleStatus(Ort o) {
    setState(() {
      if (o.besucht) { o.besucht = false; o.geplant = true; }
      else if (o.geplant) { o.geplant = false; }
      else { o.besucht = true; }
    });
    speichern();
  }

  @override
  Widget build(BuildContext context) {
    final widgets = [karteTab(), statistikTab(), listeTab()];
    return Scaffold(
      appBar: AppBar(title: const Text('🌍 WeltReisen')),
      body: lade
        ? const Center(child: CircularProgressIndicator())
        : widgets[tabIndex],
      floatingActionButton: tabIndex == 0 ? FloatingActionButton.extended(
        onPressed: ortSuchen,
        icon: const Icon(Icons.add_location_alt), label: const Text('Ort hinzufügen')) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (i) => setState(() => tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map), label: 'Karte'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Statistik'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Liste'),
        ],
      ),
    );
  }

  Widget karteTab() {
    final besuchtMarker = orte.where((o) => o.besucht).map((o) => Marker(
      point: o.position, width: 40, height: 40,
      child: GestureDetector(onTap: () => toggleStatus(o),
        child: const Icon(Icons.place, color: Colors.green, size: 36)))).toList();
    final geplantMarker = orte.where((o) => o.geplant).map((o) => Marker(
      point: o.position, width: 40, height: 40,
      child: GestureDetector(onTap: () => toggleStatus(o),
        child: const Icon(Icons.flag, color: Colors.orange, size: 32)))).toList();
    return Column(children: [
      Expanded(child: FlutterMap(
        options: const MapOptions(initialCenter: LatLng(20, 10), initialZoom: 2.0),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.weltreisen.app'),
          MarkerLayer(markers: [...besuchtMarker, ...geplantMarker]),
        ],
      )),
      Container(padding: const EdgeInsets.all(8), color: Colors.white,
        child: const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Icon(Icons.place, color: Colors.green, size: 18), Text('besucht'),
          Icon(Icons.flag, color: Colors.orange, size: 16), Text('geplant'),
          Text('· Marker antippen wechselt Status'),
        ])),
    ]);
  }

  Widget statistikTab() {
    int anz(Kategorie k, bool besucht) => orte.where((o) => o.kategorie == k && (besucht ? o.besucht : o.geplant)).length;
    final gesamt = orte.length;
    final besuchtAnz = orte.where((o) => o.besucht).length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        const Text('Deine Reisesammlung', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('$besuchtAnz von $gesamt Orten besucht'),
        LinearProgressIndicator(value: gesamt == 0 ? 0 : besuchtAnz / gesamt),
        const SizedBox(height: 4),
        Text('${(gesamt == 0 ? 0 : besuchtAnz * 100 / gesamt).toStringAsFixed(0)} %'),
      ]))),
      ...Kategorie.values.map((k) => Card(child: ListTile(
        leading: Icon(k.icon, color: const Color(0xFF00897B)),
        title: Text(k.label),
        subtitle: LinearProgressIndicator(value: orte.where((o) => o.kategorie == k).isEmpty ? 0 : anz(k, true) / orte.where((o) => o.kategorie == k).length),
        trailing: Text('${anz(k, true)} ✓ / ${anz(k, false)} ⏳'),
      ))),
    ]);
  }

  Widget listeTab() {
    Kategorie? filter;
    return StatefulBuilder(builder: (context, setSt) {
      final gefiltert = filter == null ? orte : orte.where((o) => o.kategorie == filter).toList();
      return Column(children: [
        SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8),
          child: Row(children: [
            ChoiceChip(label: const Text('Alle'), selected: filter == null, onSelected: (_) => setSt(() => filter = null)),
            ...Kategorie.values.map((k) => Padding(padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(label: Text(k.label), selected: filter == k,
                onSelected: (_) => setSt(() => filter = k)))),
          ])),
        Expanded(child: ListView.builder(
          itemCount: gefiltert.length,
          itemBuilder: (_, i) {
            final o = gefiltert[i];
              return ListTile(
                  leading: Icon(o.kategorie.icon, color: o.besucht ? Colors.green : (o.geplant ? Colors.orange : Colors.grey)),
                  title: Text(o.name),
                  subtitle: Text(o.kategorie.label),
                  onTap: () => setSt(() => toggleStatus(o)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, size: 20),
                    onPressed: () {
                      setState(() => orte.remove(o));
                      speichern();
                    },
                  ),
                );
              },
            )),
          ]);
        });
  }
}
