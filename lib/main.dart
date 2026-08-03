import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://cpsmdfbsrnrxqbpvknei.supabase.co',
      publishableKey: 'sb_publishable_idAKvOfdCIDY_Yh9tkopSA_zURlLeui',
    );
  } catch (e) {
    debugPrint('Errore durante la connessione a Supabase: $e');
  }

  runApp(const SpesaSmartApp());
}

class SpesaSmartApp extends StatelessWidget {
  const SpesaSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spesa Smart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SchermataPrincipale(),
    );
  }
}

class SchermataPrincipale extends StatefulWidget {
  const SchermataPrincipale({super.key});

  @override
  State<SchermataPrincipale> createState() => _SchermataPrincipaleState();
}

class _SchermataPrincipaleState extends State<SchermataPrincipale> {
  int _indiceSelezionato = 0;
  
  // Controller per TAB 1: Inserimento Prezzo
  final TextEditingController _ricercaNomeController = TextEditingController();
  final TextEditingController _ricercaBarcodeController = TextEditingController();
  List<dynamic> _prodottiTrovati = [];
  bool _inCaricamento = false;

  // Controller per TAB 2: Classifica
  final TextEditingController _classificaNomeController = TextEditingController();
  final TextEditingController _classificaBarcodeController = TextEditingController();
  List<dynamic> _prodottiClassificaTrovati = [];
  bool _inCaricamentoRicercaClassifica = false;

  String? _barcodeSelezionatoPerClassifica;
  String? _nomeProdottoSelezionatoPerClassifica;
  String? _quantitaProdottoSelezionataPerClassifica;
  List<Map<String, dynamic>> _rilevazioniClassificaCloud = [];
  bool _inCaricamentoClassifica = false;

  // Lista ufficiale dei supermercati
  final Map<String, String> _supermercatiAssetLoghi = {
    'Bennet': 'assets/loghi/bennet.png',
    'Borello': 'assets/loghi/borello.png',
    'Carrefour': 'assets/loghi/carrefour.png',
    'Conad': 'assets/loghi/conad.png',
    'Coop': 'assets/loghi/coop.png',
    'Esselunga': 'assets/loghi/esselunga.png',
    'Eurospin': 'assets/loghi/eurospin.png',
    'Il Gigante': 'assets/loghi/ilgigante.png',
    'In\'s': 'assets/loghi/ins.png',
    'Lidl': 'assets/loghi/lidl.png',
    'MD': 'assets/loghi/md.png',
    'Pam': 'assets/loghi/pam.png',
    'Penny': 'assets/loghi/penny.png',
  };

  // --- FUNZIONI TAB 1: INSERIMENTO PREZZO ---
  Future<void> _cercaProdottiTesto(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _inCaricamento = true;
      _prodottiTrovati = [];
    });
    try {
      final url = Uri.parse(
        'https://it.openfoodfacts.org/cgi/search.pl?search_terms=${Uri.encodeComponent(query)}&search_simple=1&action=process&json=1&page_size=20',
      );
      final response = await http.get(url);
      List<dynamic> prodottiOff = [];
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        prodottiOff = data['products'] ?? [];
      }
      setState(() {
        _prodottiTrovati = prodottiOff;
      });
    } catch (e) {
      debugPrint('Errore ricerca testuale: $e');
    } finally {
      setState(() {
        _inCaricamento = false;
      });
    }
  }

  Future<void> _cercaPerCodiceABarre(String barcode) async {
    if (barcode.trim().isEmpty) return;
    setState(() {
      _inCaricamento = true;
      _prodottiTrovati = [];
    });
    try {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          setState(() {
            _prodottiTrovati = [data['product']];
          });
        } else {
          setState(() {
            _prodottiTrovati = [{
              'code': barcode.trim(),
              'product_name': 'Prodotto con barcode: $barcode',
              'quantity': '',
              'image_url': '',
            }];
          });
        }
      }
    } catch (e) {
      debugPrint('Errore ricerca barcode: $e');
    } finally {
      setState(() {
        _inCaricamento = false;
      });
    }
  }

  // --- FUNZIONI TAB 2: CLASSIFICA ---
  Future<void> _cercaClassificaPerTesto(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _inCaricamentoRicercaClassifica = true;
      _prodottiClassificaTrovati = [];
    });
    try {
      final url = Uri.parse(
        'https://it.openfoodfacts.org/cgi/search.pl?search_terms=${Uri.encodeComponent(query)}&search_simple=1&action=process&json=1&page_size=20',
      );
      final response = await http.get(url);
      List<dynamic> prodottiOff = [];
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        prodottiOff = data['products'] ?? [];
      }
      setState(() {
        _prodottiClassificaTrovati = prodottiOff;
      });
    } catch (e) {
      debugPrint('Errore ricerca classifica testuale: $e');
    } finally {
      setState(() {
        _inCaricamentoRicercaClassifica = false;
      });
    }
  }

  Future<void> _cercaClassificaPerBarcode(String barcode) async {
    if (barcode.trim().isEmpty) return;
    setState(() {
      _inCaricamentoRicercaClassifica = true;
      _prodottiClassificaTrovati = [];
    });
    try {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          setState(() {
            _prodottiClassificaTrovati = [data['product']];
          });
        } else {
          setState(() {
            _prodottiClassificaTrovati = [{
              'code': barcode.trim(),
              'product_name': 'Prodotto con barcode: $barcode',
              'quantity': '',
              'image_url': '',
            }];
          });
        }
      }
    } catch (e) {
      debugPrint('Errore ricerca classifica barcode: $e');
    } finally {
      setState(() {
        _inCaricamentoRicercaClassifica = false;
      });
    }
  }

  Future<void> _caricaClassificaDaCloud(String barcode, String nomeProdotto, String quantitaProdotto) async {
    if (barcode.trim().isEmpty) return;

    setState(() {
      _inCaricamentoClassifica = true;
      _rilevazioniClassificaCloud = [];
      _barcodeSelezionatoPerClassifica = barcode.trim();
      _nomeProdottoSelezionatoPerClassifica = nomeProdotto;
      _quantitaProdottoSelezionataPerClassifica = quantitaProdotto;
      _prodottiClassificaTrovati = [];
    });

    try {
      final response = await Supabase.instance.client
          .from('prezzi')
          .select()
          .eq('ean_prodotto', barcode.trim())
          .order('prezzo_totale', ascending: true);

      setState(() {
        _rilevazioniClassificaCloud = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      debugPrint('Errore caricamento classifica da cloud: $e');
    } finally {
      setState(() {
        _inCaricamentoClassifica = false;
      });
    }
  }

  Widget _buildFotoProdotto(String? percorsoImmagine) {
    if (percorsoImmagine == null || percorsoImmagine.trim().isEmpty) {
      return Container(
        width: 55,
        height: 55,
        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.fastfood, color: Colors.grey),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(percorsoImmagine, width: 55, height: 55, fit: BoxFit.cover,
        errorBuilder: (c, e, s) => const Icon(Icons.image_not_supported),
      ),
    );
  }

  Widget _buildLogoSupermercato(String nomeSupermercato) {
    final assetPath = _supermercatiAssetLoghi[nomeSupermercato];
    if (assetPath == null) {
      return CircleAvatar(child: Text(nomeSupermercato.isNotEmpty ? nomeSupermercato[0] : '?'));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.asset(
        assetPath,
        width: 35,
        height: 35,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => CircleAvatar(child: Text(nomeSupermercato[0])),
      ),
    );
  }

  String _calcolaPrezzoAlKgLitro(double prezzoTotale, String quantitaTesto) {
    if (quantitaTesto.isEmpty) return '';
    final qLower = quantitaTesto.toLowerCase().trim();
    try {
      if (qLower.contains('kg')) {
        final valStr = qLower.replaceAll('kg', '').replaceAll(' ', '').replaceAll(',', '.');
        double? kg = double.tryParse(valStr);
        if (kg != null && kg > 0) return ' (€ ${(prezzoTotale / kg).toString2Decimali()} /kg)';
      } else if (qLower.contains('g') && !qLower.contains('mg')) {
        final valStr = qLower.replaceAll('g', '').replaceAll(' ', '').replaceAll(',', '.');
        double? grammi = double.tryParse(valStr);
        if (grammi != null && grammi > 0) return ' (€ ${((prezzoTotale / grammi) * 1000).toString2Decimali()} /kg)';
      } else if (qLower.contains('l') && !qLower.contains('ml')) {
        final valStr = qLower.replaceAll('l', '').replaceAll(' ', '').replaceAll(',', '.');
        double? litri = double.tryParse(valStr);
        if (litri != null && litri > 0) return ' (€ ${(prezzoTotale / litri).toString2Decimali()} /L)';
      } else if (qLower.contains('ml')) {
        final valStr = qLower.replaceAll('ml', '').replaceAll(' ', '').replaceAll(',', '.');
        double? ml = double.tryParse(valStr);
        if (ml != null && ml > 0) return ' (€ ${((prezzoTotale / ml) * 1000).toString2Decimali()} /L)';
      }
    } catch (_) {}
    return '';
  }

  // --- SALVATAGGIO DA RICERCA OFF ---
  Future<void> _salvaPrezzoSuSupabase(Map<String, dynamic> datiProdotto) async {
    final barcodeDaControllare = datiProdotto['barcode'].toString().trim();

    try {
      final esistente = await Supabase.instance.client
          .from('prezzi')
          .select('id, ean_prodotto')
          .eq('ean_prodotto', barcodeDaControllare)
          .maybeSingle();

      if (esistente != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Codice a barre già registrato!'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      await Supabase.instance.client.from('prezzi').insert({
        'ean_prodotto': barcodeDaControllare,
        'prezzo_totale': datiProdotto['prezzoSingolo'],
        'supermercato': datiProdotto['supermercato'],
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prezzo salvato con successo nel database! 🏆')),
        );
      }
    } catch (e) {
      debugPrint('Errore salvataggio su Supabase: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore durante il salvataggio: $e')),
        );
      }
    }
  }

  void _gestisciSelezioneProdotto(Map<String, dynamic> prodottoSelezionato) {
    showDialog(
      context: context,
      builder: (context) {
        return DialogoConfermaInserimentoPrezzo(
          prodottoIniziale: prodottoSelezionato,
          supermercatiDisponibili: _supermercatiAssetLoghi.keys.toList(),
          onSalva: (nuovoElemento) {
            _salvaPrezzoSuSupabase(nuovoElemento);
          },
        );
      },
    );
  }

  void _apriInserimentoManuale() {
    showDialog(
      context: context,
      builder: (context) {
        return DialogoInserimentoManualeStep1(
          supermercatiDisponibili: _supermercatiAssetLoghi.keys.toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spesa Smart 🛒'),
        backgroundColor: Colors.green.shade100,
      ),
      body: IndexedStack(
        index: _indiceSelezionato,
        children: [
          // 🔍 TAB 1: Inserimento Prezzo
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cerca Prodotto per Nome', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _ricercaNomeController,
                                decoration: const InputDecoration(labelText: 'Es. Pasta Barilla...', border: OutlineInputBorder(), isDense: true),
                                onSubmitted: _cercaProdottiTesto,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _cercaProdottiTesto(_ricercaNomeController.text),
                              icon: const Icon(Icons.search, size: 18),
                              label: const Text('Cerca'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cerca per Codice a Barre / EAN / Numero', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _ricercaBarcodeController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Inserisci EAN o numero...', border: OutlineInputBorder(), isDense: true),
                                onSubmitted: _cercaPerCodiceABarre,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _cercaPerCodiceABarre(_ricercaBarcodeController.text),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade50),
                              icon: const Icon(Icons.qr_code, size: 18),
                              label: const Text('Cerca'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: _apriInserimentoManuale,
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Inserimento Manuale Prodotto'),
                  ),
                ),
                const SizedBox(height: 8),

                if (_inCaricamento)
                  const Expanded(child: Center(child: CircularProgressIndicator()))
                else
                  Expanded(
                    child: _prodottiTrovati.isEmpty
                        ? const Center(child: Text('Cerca un prodotto per nome o inserisci il codice a barre.', style: TextStyle(color: Colors.grey)))
                        : ListView.builder(
                            itemCount: _prodottiTrovati.length,
                            itemBuilder: (context, index) {
                              final p = _prodottiTrovati[index];
                              final nome = p['product_name'] ?? p['product_name_it'] ?? 'Prodotto senza nome';
                              final quantita = p['quantity'] ?? '';
                              final fotoUrl = p['image_front_small_url'] ?? p['image_url'] ?? '';

                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                child: ListTile(
                                  leading: _buildFotoProdotto(fotoUrl),
                                  title: Text(nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('Quantità: ${quantita.isEmpty ? "Non specificata" : quantita}'),
                                  trailing: ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade100, foregroundColor: Colors.green.shade900),
                                    onPressed: () => _gestisciSelezioneProdotto(p),
                                    child: const Text('Salva Prezzo'),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),

          // 🏆 TAB 2: Classifica
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🏆 Classifica Prezzi Supermercati', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),

                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cerca Prodotto per Nome', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _classificaNomeController,
                                decoration: const InputDecoration(labelText: 'Es. Pasta Barilla...', border: OutlineInputBorder(), isDense: true),
                                onSubmitted: _cercaClassificaPerTesto,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _cercaClassificaPerTesto(_classificaNomeController.text),
                              icon: const Icon(Icons.search, size: 18),
                              label: const Text('Cerca'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cerca per Codice a Barre / EAN / Numero', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _classificaBarcodeController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Inserisci EAN o numero...', border: OutlineInputBorder(), isDense: true),
                                onSubmitted: _cercaClassificaPerBarcode,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _cercaClassificaPerBarcode(_classificaBarcodeController.text),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade50),
                              icon: const Icon(Icons.qr_code, size: 18),
                              label: const Text('Cerca'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                if (_inCaricamentoRicercaClassifica)
                  const LinearProgressIndicator()
                else if (_prodottiClassificaTrovati.isNotEmpty)
                  Container(
                    height: 160,
                    decoration: BoxDecoration(border: Border.all(color: Colors.green.shade200), borderRadius: BorderRadius.circular(8)),
                    child: ListView.builder(
                      itemCount: _prodottiClassificaTrovati.length,
                      itemBuilder: (context, index) {
                        final p = _prodottiClassificaTrovati[index];
                        final nome = p['product_name'] ?? p['product_name_it'] ?? 'Prodotto senza nome';
                        final barcode = p['code'] ?? '';
                        final quantita = p['quantity'] ?? '';
                        final fotoUrl = p['image_front_small_url'] ?? p['image_url'] ?? '';

                        return ListTile(
                          leading: _buildFotoProdotto(fotoUrl),
                          title: Text(nome, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('EAN: $barcode', style: const TextStyle(fontSize: 12)),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade100, foregroundColor: Colors.green.shade900),
                            onPressed: () => _caricaClassificaDaCloud(barcode, nome, quantita),
                            child: const Text('Analizza'),
                          ),
                        );
                      },
                    ),
                  ),

                const Divider(height: 15),

                if (_nomeProdottoSelezionatoPerClassifica != null)
                  Text('Prodotto: $_nomeProdottoSelezionatoPerClassifica', style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold)),

                const SizedBox(height: 6),

                Expanded(
                  child: _inCaricamentoClassifica
                      ? const Center(child: CircularProgressIndicator())
                      : (_barcodeSelezionatoPerClassifica == null || _barcodeSelezionatoPerClassifica!.isEmpty)
                          ? const Center(
                              child: Text(
                                'Cerca e seleziona un prodotto qui sopra per visualizzare la classifica dei prezzi registrati su Supabase.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : _rilevazioniClassificaCloud.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Nessun prezzo registrato su Supabase per questo prodotto.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey, fontSize: 15),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: _rilevazioniClassificaCloud.length,
                                  itemBuilder: (context, index) {
                                    final item = _rilevazioniClassificaCloud[index];
                                    final supermercato = item['supermercato'] ?? 'Sconosciuto';
                                    final prezzo = item['prezzo_totale']?.toDouble() ?? 0.0;
                                    
                                    final infoKgLitro = _calcolaPrezzoAlKgLitro(prezzo, _quantitaProdottoSelezionataPerClassifica ?? '');

                                    Color colorePosizione;
                                    if (index == 0) {
                                      colorePosizione = const Color(0xFFFFD700); // Oro
                                    } else if (index == 1) {
                                      colorePosizione = const Color(0xFFC0C0C0); // Argento
                                    } else if (index == 2) {
                                      colorePosizione = const Color(0xFFCD7F32); // Bronzo
                                    } else {
                                      colorePosizione = Colors.grey.shade300;
                                    }

                                    return Card(
                                      margin: const EdgeInsets.symmetric(vertical: 4),
                                      child: ListTile(
                                        leading: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircleAvatar(
                                              radius: 14,
                                              backgroundColor: colorePosizione,
                                              child: Text('${index + 1}°', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
                                            ),
                                            const SizedBox(width: 8),
                                            _buildLogoSupermercato(supermercato),
                                          ],
                                        ),
                                        title: Text(supermercato, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                        subtitle: infoKgLitro.isNotEmpty 
                                            ? Text('Costo al kg/litro:$infoKgLitro', style: const TextStyle(color: Colors.grey, fontSize: 11))
                                            : const Text('Quantità non specificata', style:  TextStyle(color: Colors.grey, fontSize: 11)),
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.green.shade200),
                                          ),
                                          child: Text('€ ${prezzo.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 15)),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceSelezionato,
        onTap: (index) {
          setState(() {
            _indiceSelezionato = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: 'Inserisci Prezzo'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: 'Classifica'),
        ],
      ),
    );
  }
}

extension on double {
  String toString2Decimali() => toStringAsFixed(2);
}

// Dialogo Conferma Inserimento Prezzo (da ricerca OFF)
class DialogoConfermaInserimentoPrezzo extends StatefulWidget {
  final Map<String, dynamic> prodottoIniziale;
  final List<String> supermercatiDisponibili;
  final Function(Map<String, dynamic>) onSalva;

  const DialogoConfermaInserimentoPrezzo({
    super.key,
    required this.prodottoIniziale,
    required this.supermercatiDisponibili,
    required this.onSalva,
  });

  @override
  State<DialogoConfermaInserimentoPrezzo> createState() => _DialogoConfermaInserimentoPrezzoState();
}

class _DialogoConfermaInserimentoPrezzoState extends State<DialogoConfermaInserimentoPrezzo> {
  late TextEditingController _nomeController;
  late TextEditingController _barcodeController;
  late TextEditingController _quantitaController;
  late TextEditingController _fotoController;
  late TextEditingController _prezzoController;
  late String _supermercatoSelezionato;
  bool _mostraModifica = false;

  @override
  void initState() {
    super.initState();
    final nome = widget.prodottoIniziale['product_name'] ?? widget.prodottoIniziale['product_name_it'] ?? 'Prodotto';
    final barcode = widget.prodottoIniziale['code'] ?? '';
    final quantita = widget.prodottoIniziale['quantity'] ?? '';
    final fotoUrl = widget.prodottoIniziale['image_front_small_url'] ?? widget.prodottoIniziale['image_url'] ?? '';

    _nomeController = TextEditingController(text: nome);
    _barcodeController = TextEditingController(text: barcode);
    _quantitaController = TextEditingController(text: quantita);
    _fotoController = TextEditingController(text: fotoUrl);
    _prezzoController = TextEditingController();
    _supermercatoSelezionato = widget.supermercatiDisponibili.first;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registra Prezzo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _fotoController,
                    builder: (context, value, child) {
                      final url = value.text.trim();
                      if (url.isNotEmpty) {
                        return Image.network(url, width: 60, height: 60, fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.fastfood, color: Colors.grey)),
                        );
                      }
                      return Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.fastfood, color: Colors.grey));
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nomeController.text,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text('EAN: ${_barcodeController.text}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text('Grammi/Quantità: ${_quantitaController.text.isEmpty ? "Non specificata" : _quantitaController.text}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('C\'è qualcosa che non quadra?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.orange)),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _mostraModifica = !_mostraModifica;
                    });
                  },
                  child: Text(_mostraModifica ? 'Nascondi Modifica' : 'Modifica', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),

            if (_mostraModifica) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _nomeController,
                decoration: const InputDecoration(labelText: 'Nome Prodotto', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _barcodeController,
                decoration: const InputDecoration(labelText: 'Codice a Barre / EAN', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _quantitaController,
                decoration: const InputDecoration(labelText: 'Grammi / Quantità (es. 500g, 1L)', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _fotoController,
                decoration: const InputDecoration(labelText: 'URL Foto Prodotto', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
            ],

            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _supermercatoSelezionato,
              decoration: const InputDecoration(labelText: 'Supermercato', border: OutlineInputBorder()),
              items: widget.supermercatiDisponibili.map((sup) {
                return DropdownMenuItem(value: sup, child: Text(sup));
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _supermercatoSelezionato = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _prezzoController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Prezzo Totale (€)',
                hintText: 'es. 2.00',
                border: OutlineInputBorder(),
                prefixText: '€ ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ElevatedButton(
          onPressed: () {
            String prezzoTesto = _prezzoController.text.trim().replaceAll(',', '.');
            double? prezzoNum = double.tryParse(prezzoTesto);

            if (prezzoNum == null || prezzoNum <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inserisci un prezzo valido!')),
              );
              return;
            }

            if (_nomeController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Il nome del prodotto non può essere vuoto!')),
              );
              return;
            }

            widget.onSalva({
              'barcode': _barcodeController.text.trim(),
              'supermercato': _supermercatoSelezionato,
              'prezzoSingolo': prezzoNum,
            });

            Navigator.pop(context);
          },
          child: const Text('Salva nel Cloud'),
        ),
      ],
    );
  }
}

// --- STEP 1: INSERIMENTO MANUALE - INSERIMENTO CODICE A BARRE CON CONTROLLO ---
class DialogoInserimentoManualeStep1 extends StatefulWidget {
  final List<String> supermercatiDisponibili;

  const DialogoInserimentoManualeStep1({super.key, required this.supermercatiDisponibili});

  @override
  State<DialogoInserimentoManualeStep1> createState() => _DialogoInserimentoManualeStep1State();
}

class _DialogoInserimentoManualeStep1State extends State<DialogoInserimentoManualeStep1> {
  final TextEditingController _barcodeController = TextEditingController();
  bool _inVerifica = false;

  Future<void> _verificaEContiuna() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci un codice a barre valido!')),
      );
      return;
    }

    setState(() {
      _inVerifica = true;
    });

    try {
      // 1. PRIMO CONTROLLO: Il prodotto è già nel TUO database Supabase?
      final rispostaSupabase = await Supabase.instance.client
          .from('prezzi')
          .select('id, ean_prodotto')
          .eq('ean_prodotto', barcode)
          .limit(1);

      if (rispostaSupabase.isNotEmpty) {
        // Se esiste su Supabase, blocca e avvisa l'utente
        if (mounted) {
          Navigator.pop(context); // Chiude il dialogo del barcode
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Questo prodotto è già presente nel database dei prezzi!'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        return; // Interrompe qui, bloccando l'inserimento
      }

      // 2. SECONDO CONTROLLO: Se non è su Supabase, verifichiamo su Open Food Facts (Italia e Mondo)
      String? nomeTrovatoOnline;

      try {
        // Tentativo su Open Food Facts Italia
        final urlIt = Uri.parse('https://it.openfoodfacts.org/api/v0/product/$barcode.json');
        final responseIt = await http.get(urlIt).timeout(const Duration(seconds: 5));

        if (responseIt.statusCode == 200) {
          final dataIt = jsonDecode(responseIt.body);
          if (dataIt['status'] == 1 && dataIt['product'] != null) {
            nomeTrovatoOnline = dataIt['product']['product_name_it'] ?? 
                                dataIt['product']['product_name'] ?? 
                                dataIt['product']['generic_name'];
          }
        }

        // Se non trovato in Italia, proviamo sul database Mondiale
        if (nomeTrovatoOnline == null || nomeTrovatoOnline.isEmpty) {
          final urlWorld = Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json');
          final responseWorld = await http.get(urlWorld).timeout(const Duration(seconds: 5));

          if (responseWorld.statusCode == 200) {
            final dataWorld = jsonDecode(responseWorld.body);
            if (dataWorld['status'] == 1 && dataWorld['product'] != null) {
              nomeTrovatoOnline = dataWorld['product']['product_name_it'] ?? 
                                    dataWorld['product']['product_name'] ?? 
                                    dataWorld['product']['generic_name'];
            }
          }
        }
      } catch (e) {
        debugPrint('Errore di rete durante la chiamata a Open Food Facts: $e');
      }

      // 3. GESTIONE DEL RISULTATO ONLINE
      if (mounted) {
        Navigator.pop(context); // Chiude il dialogo del barcode

        if (nomeTrovatoOnline != null && nomeTrovatoOnline.isNotEmpty) {
          // BLOCCO: Se il prodotto esiste su Open Food Facts, avvisiamo che è già registrato e NON lo facciamo inserire
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚠️ Prodotto già esistente online ("$nomeTrovatoOnline"). Impossibile inserirlo come nuovo.'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          // VIA LIBERA: Se NON esiste né su Supabase né su Open Food Facts, allora apre il modulo per inserirlo manualmente
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Prodotto non trovato. Puoi procedere all\'inserimento manuale.'),
              backgroundColor: Colors.blueGrey,
            ),
          );
          showDialog(
            context: context,
            builder: (context) {
              return DialogoInserimentoManualeStep2(
                barcodeInserito: barcode,
                supermercatiDisponibili: widget.supermercatiDisponibili,
                nomePrecompilato: '',
              );
            },
          );
        }
      }

    } catch (e) {
      debugPrint('Errore generale durante la verifica: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore di connessione: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _inVerifica = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Inserimento Manuale - Codice a Barre'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Inserisci prima il codice a barre del prodotto per verificare che non sia già presente nel database:',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _barcodeController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Codice a Barre / EAN',
              border: OutlineInputBorder(),
              hintText: 'Es. 8001505005828',
            ),
            onSubmitted: (_) => _verificaEContiuna(),
          ),
          if (_inVerifica) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ElevatedButton(
          onPressed: _inVerifica ? null : _verificaEContiuna,
          child: const Text('Avanti'),
        ),
      ],
    );
  }
}

// --- STEP 2: INSERIMENTO MANUALE - DETTAGLI PRODOTTO E PREZZO ---
class DialogoInserimentoManualeStep2 extends StatefulWidget {
  final String barcodeInserito;
  final List<String> supermercatiDisponibili;
  final String? nomePrecompilato; // <-- AGGIUNGI QUESTA

  const DialogoInserimentoManualeStep2({
    super.key,
    required this.barcodeInserito,
    required this.supermercatiDisponibili,
    this.nomePrecompilato, // <-- AGGIUNGI ANCHE QUESTA
  });

  @override
  State<DialogoInserimentoManualeStep2> createState() => _DialogoInserimentoManualeStep2State();
}

class _DialogoInserimentoManualeStep2State extends State<DialogoInserimentoManualeStep2> {
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _quantitaController = TextEditingController();
  final TextEditingController _fotoController = TextEditingController();
  final TextEditingController _prezzoController = TextEditingController();
  late String _supermercatoSelezionato;

  @override
  void initState() {
    super.initState();
    _supermercatoSelezionato = widget.supermercatiDisponibili.first;
    // Se Open Food Facts ha trovato il nome, lo inserisce nel campo
    _nomeController.text = widget.nomePrecompilato ?? ''; 
  }

  Future<void> _salvaDefinitivo() async {
    String prezzoTesto = _prezzoController.text.trim().replaceAll(',', '.');
    double? prezzoNum = double.tryParse(prezzoTesto);

    if (prezzoNum == null || prezzoNum <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci un prezzo valido!')),
      );
      return;
    }

    if (_nomeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci il nome del prodotto!')),
      );
      return;
    }

    try {
      // Inserisce nel database Supabase
      await Supabase.instance.client.from('prezzi').insert({
        'ean_prodotto': widget.barcodeInserito,
        'prezzo_totale': prezzoNum,
        'supermercato': _supermercatoSelezionato,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prodotto e prezzo salvati con successo nel cloud! 🏆')),
        );
        Navigator.pop(context); // Chiude il dialogo
      }
    } catch (e) {
      debugPrint('Errore salvataggio manuale: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore durante il salvataggio: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dettagli Prodotto'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Codice a barre verificato: ${widget.barcodeInserito}', style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            TextField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome Prodotto', border: OutlineInputBorder(), hintText: 'Es. Biscotti artigianali'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _quantitaController,
              decoration: const InputDecoration(labelText: 'Grammi / Quantità (es. 500g, 1L)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _fotoController,
              decoration: const InputDecoration(labelText: 'URL Foto Prodotto (opzionale)', border: OutlineInputBorder(), hintText: 'https://...'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _supermercatoSelezionato,
              decoration: const InputDecoration(labelText: 'Supermercato', border: OutlineInputBorder()),
              items: widget.supermercatiDisponibili.map((sup) {
                return DropdownMenuItem(value: sup, child: Text(sup));
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _supermercatoSelezionato = val);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _prezzoController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Prezzo Totale (€)',
                hintText: 'es. 1.50',
                border: OutlineInputBorder(),
                prefixText: '€ ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ElevatedButton(
          onPressed: _salvaDefinitivo,
          child: const Text('Salva nel Cloud'),
        ),
      ],
    );
  }
}