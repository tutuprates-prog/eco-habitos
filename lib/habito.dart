import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Categorias de hábito sustentável.
// Cada categoria tem um valor ESTIMADO de CO2 evitado (em kg) e de água
// economizada (em litros) cada vez que o hábito é concluído. Os números são
// aproximações simples, só para o app mostrar uma noção de impacto.
// ---------------------------------------------------------------------------
enum Categoria { transporte, agua, energia, lixo, consumo }

extension CategoriaInfo on Categoria {
  // Nome que aparece na tela
  String get nome => switch (this) {
        Categoria.transporte => 'Transporte',
        Categoria.agua => 'Água',
        Categoria.energia => 'Energia',
        Categoria.lixo => 'Lixo e reciclagem',
        Categoria.consumo => 'Consumo consciente',
      };

  // Quanto de CO2 (kg) cada hábito concluído dessa categoria evita
  double get co2 => switch (this) {
        Categoria.transporte => 2.0,
        Categoria.agua => 0.2,
        Categoria.energia => 0.5,
        Categoria.lixo => 0.3,
        Categoria.consumo => 0.1,
      };

  // Quanto de água (litros) cada hábito concluído dessa categoria economiza
  double get agua => switch (this) {
        Categoria.agua => 45.0,
        _ => 0.0,
      };

  IconData get icone => switch (this) {
        Categoria.transporte => Icons.directions_bus,
        Categoria.agua => Icons.water_drop,
        Categoria.energia => Icons.bolt,
        Categoria.lixo => Icons.recycling,
        Categoria.consumo => Icons.shopping_bag,
      };
}

// ---------------------------------------------------------------------------
// Um hábito da lista (o "item" do app).
// ---------------------------------------------------------------------------
class Habito {
  final String id;
  String titulo;
  Categoria categoria;
  bool concluido;
  DateTime? concluidoEm; // data em que foi marcado como feito (para a meta semanal)

  Habito({
    required this.id,
    required this.titulo,
    required this.categoria,
    this.concluido = false,
    this.concluidoEm,
  });

  // Transforma o hábito em um Map para poder virar texto JSON e ser salvo.
  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'categoria': categoria.name,
        'concluido': concluido,
        'concluidoEm': concluidoEm?.toIso8601String(),
      };

  // Faz o caminho contrário: recebe o Map lido do JSON e recria o hábito.
  factory Habito.fromJson(Map<String, dynamic> json) {
    return Habito(
      id: json['id'] as String,
      titulo: json['titulo'] as String,
      // Se a categoria salva não existir mais, cai em "consumo" para não quebrar
      categoria: Categoria.values.firstWhere(
        (c) => c.name == json['categoria'],
        orElse: () => Categoria.consumo,
      ),
      concluido: json['concluido'] as bool? ?? false,
      concluidoEm: json['concluidoEm'] == null
          ? null
          : DateTime.parse(json['concluidoEm'] as String),
    );
  }
}

// ---------------------------------------------------------------------------
// PERSISTÊNCIA
//
// Usamos o pacote shared_preferences, que guarda pares chave/valor no próprio
// aparelho. Ele não guarda listas de objetos direto, então a gente converte a
// lista inteira em UM texto JSON e salva esse texto numa chave.
//
// SALVAR (toda vez que a lista muda):
//   1. pega cada Habito e transforma em Map com toJson()
//   2. jsonEncode junta tudo num único texto
//   3. prefs.setString grava o texto na chave 'habitos_v1'
//
// CARREGAR (uma vez, quando o app abre):
//   1. prefs.getString lê o texto da chave 'habitos_v1'
//   2. se for null, é a primeira vez que o app abre: lista vazia
//   3. jsonDecode transforma o texto de volta em lista de Maps
//   4. Habito.fromJson recria cada objeto
// ---------------------------------------------------------------------------
class Armazenamento {
  static const String _chaveHabitos = 'habitos_v1';
  static const String _chaveMeta = 'meta_semanal_v1';

  // Passos 1, 2 e 3 do salvar
  static Future<void> salvarHabitos(List<Habito> habitos) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = jsonEncode(habitos.map((h) => h.toJson()).toList());
    await prefs.setString(_chaveHabitos, texto);
  }

  // Passos 1 a 4 do carregar
  static Future<List<Habito>> carregarHabitos() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_chaveHabitos);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List<dynamic>;
    return lista
        .map((item) => Habito.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // A meta semanal é só um número, então vai direto com setInt/getInt.
  static Future<void> salvarMeta(int meta) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chaveMeta, meta);
  }

  static Future<int> carregarMeta() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_chaveMeta) ?? 5; // 5 hábitos por semana é o padrão
  }
}

// ---------------------------------------------------------------------------
// Cálculos do diferencial criativo (impacto e meta semanal)
// ---------------------------------------------------------------------------

// Segunda-feira da semana atual, à meia-noite
DateTime inicioDaSemana() {
  final hoje = DateTime.now();
  final diaZero = DateTime(hoje.year, hoje.month, hoje.day);
  return diaZero.subtract(Duration(days: hoje.weekday - 1));
}

// Quantos hábitos foram concluídos desde a segunda-feira
int concluidosNaSemana(List<Habito> habitos) {
  final inicio = inicioDaSemana();
  return habitos
      .where((h) =>
          h.concluido &&
          h.concluidoEm != null &&
          !h.concluidoEm!.isBefore(inicio))
      .length;
}

// Soma de CO2 evitado em todos os hábitos concluídos
double totalCo2(List<Habito> habitos) => habitos
    .where((h) => h.concluido)
    .fold(0.0, (soma, h) => soma + h.categoria.co2);

// Soma de água economizada em todos os hábitos concluídos
double totalAgua(List<Habito> habitos) => habitos
    .where((h) => h.concluido)
    .fold(0.0, (soma, h) => soma + h.categoria.agua);
