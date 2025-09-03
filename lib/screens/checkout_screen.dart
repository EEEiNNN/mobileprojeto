import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/api_service.dart';
import 'package:qr_flutter/qr_flutter.dart'; // Importa o pacote do QR Code

class CheckoutScreen extends StatefulWidget {
  final int userId;
  final double total;

  const CheckoutScreen({Key? key, required this.userId, required this.total}) : super(key: key);

  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  bool _isLoading = false;

  // Futuro para guardar os dados do PIX
  late Future<String> _pixPayloadFuture;

  // Controladores para o endereço
  final _cepController = TextEditingController();
  final _ruaController = TextEditingController();
  final _numeroController = TextEditingController();
  final _complementoController = TextEditingController();
  final _bairroController = TextEditingController();
  final _cidadeController = TextEditingController();
  final _estadoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Inicia a busca pelo payload do PIX assim que a tela é construída
    _pixPayloadFuture = _apiService.getPixPayload(total: widget.total);
  }

  void _buscarCep() async {
    final cep = _cepController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cep.length != 8) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('https://viacep.com.br/ws/$cep/json/'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['erro'] != true) {
          _ruaController.text = data['logradouro'];
          _bairroController.text = data['bairro'];
          _cidadeController.text = data['localidade'];
          _estadoController.text = data['uf'];
        }
      }
    } catch (e) {
      // Tratar erro se necessário
    }
    setState(() => _isLoading = false);
  }

  void _finalizarPedido() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final address = {
          'cep': _cepController.text,
          'rua': _ruaController.text,
          'numero': _numeroController.text,
          'complemento': _complementoController.text,
          'bairro': _bairroController.text,
          'cidade': _cidadeController.text,
          'estado': _estadoController.text,
        };

        // Chamada para a API agora não envia mais os dados de pagamento
        await _apiService.placeOrder(widget.userId, widget.total, address);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pedido realizado! Aguardando pagamento.'), backgroundColor: Colors.green),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);

      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao finalizar pedido: $e'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar Compra')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('1. Endereço de Entrega', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // ... Campos de endereço (sem alterações) ...
              TextFormField(
                controller: _cepController,
                decoration: InputDecoration(labelText: 'CEP', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_pin)),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  if (value.replaceAll(RegExp(r'[^0-9]'), '').length == 8) {
                    _buscarCep();
                  }
                },
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ruaController,
                decoration: InputDecoration(labelText: 'Rua', border: OutlineInputBorder()),
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _numeroController,
                      decoration: InputDecoration(labelText: 'Número', border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _complementoController,
                      decoration: InputDecoration(labelText: 'Complemento', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bairroController,
                decoration: InputDecoration(labelText: 'Bairro', border: OutlineInputBorder()),
                validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _cidadeController,
                      decoration: InputDecoration(labelText: 'Cidade', border: OutlineInputBorder()),
                      validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _estadoController,
                      decoration: InputDecoration(labelText: 'UF', border: OutlineInputBorder()),
                      validator: (value) => value!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const Text('2. Pagamento via PIX', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // --- SEÇÃO DE PAGAMENTO PIX DINÂMICA ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: FutureBuilder<String>(
                  future: _pixPayloadFuture,
                  builder: (context, snapshot) {
                    // Enquanto está carregando o código PIX
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    // Se deu erro ao buscar o código PIX
                    if (snapshot.hasError) {
                      return Center(child: Text('Erro ao gerar PIX: ${snapshot.error}'));
                    }

                    // Se carregou com sucesso
                    if (snapshot.hasData) {
                      final pixPayload = snapshot.data!;
                      return Column(
                        children: [
                          const Text(
                            'Escaneie o QR Code ou use a chave abaixo para pagar',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 20),
                          // --- WIDGET DO QR CODE ---
                          QrImageView(
                            data: pixPayload,
                            version: QrVersions.auto,
                            size: 180.0,
                          ),
                          const SizedBox(height: 20),
                          const Text('Chave PIX (Copia e Cola):', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey[400]!),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    pixPayload,
                                    style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.copy, size: 18),
                                  onPressed: (){
                                    Clipboard.setData(ClipboardData(text: pixPayload));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Chave PIX copiada!')),
                                    );
                                  },
                                )
                              ],
                            ),
                          )
                        ],
                      );
                    }

                    // Caso padrão (não deve acontecer)
                    return const SizedBox.shrink();
                  },
                ),
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _finalizarPedido,
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Confirmar Pedido'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

