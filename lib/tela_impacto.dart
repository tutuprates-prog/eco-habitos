import 'package:flutter/material.dart';
import 'habito.dart';

// Segunda tela (aberta com Navigator.push na tela principal).
// Mostra o impacto total, a meta semanal (editável) e o resumo por categoria.
class TelaImpacto extends StatefulWidget {
  final List<Habito> habitos;
  final int metaSemanal;
  final void Function(int novaMeta) aoAlterarMeta;

  const TelaImpacto({
    super.key,
    required this.habitos,
    required this.metaSemanal,
    required this.aoAlterarMeta,
  });

  @override
  State<TelaImpacto> createState() => _TelaImpactoState();
}

class _TelaImpactoState extends State<TelaImpacto> {
  late int _meta;

  @override
  void initState() {
    super.initState();
    _meta = widget.metaSemanal;
  }

  // Aumenta ou diminui a meta (entre 1 e 50) e avisa a tela principal,
  // que é quem salva o valor no aparelho.
  void _mudarMeta(int delta) {
    final nova = (_meta + delta).clamp(1, 50).toInt();
    setState(() => _meta = nova);
    widget.aoAlterarMeta(nova);
  }

  @override
  Widget build(BuildContext context) {
    final habitos = widget.habitos;
    final co2 = totalCo2(habitos);
    final agua = totalAgua(habitos);
    // Um carro emite, em média, cerca de 0,12 kg de CO2 por km rodado
    final kmEvitados = co2 / 0.12;
    final feitos = concluidosNaSemana(habitos);
    final progresso =
        (feitos / _meta).clamp(0.0, 1.0).toDouble(); // _meta nunca é zero
    final tema = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Meu impacto')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // --- Impacto total ---
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Seu impacto até agora', style: tema.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _numeroGrande(context, co2.toStringAsFixed(1), 'kg de CO2\nevitados'),
                      _numeroGrande(context, agua.toStringAsFixed(0), 'litros de água\neconomizados'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Isso equivale a deixar o carro na garagem por cerca de '
                    '${kmEvitados.toStringAsFixed(0)} km.',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Valores estimados, só para dar uma ideia do efeito dos pequenos hábitos.',
                    style: tema.bodySmall,
                  ),
                ],
              ),
            ),
          ),

          // --- Meta semanal ---
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Meta da semana', style: tema.titleMedium),
                  const SizedBox(height: 8),
                  Text('$feitos de $_meta hábitos concluídos'),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progresso, minHeight: 8),
                  if (feitos >= _meta) ...[
                    const SizedBox(height: 8),
                    const Text('Meta batida! Continue assim.'),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Diminuir meta',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => _mudarMeta(-1),
                      ),
                      Text('$_meta por semana', style: tema.titleMedium),
                      IconButton(
                        tooltip: 'Aumentar meta',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => _mudarMeta(1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // --- Resumo por categoria ---
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text('Por categoria', style: tema.titleMedium),
                ),
                for (final categoria in Categoria.values)
                  _linhaCategoria(categoria, habitos),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _numeroGrande(BuildContext context, String numero, String legenda) {
    return Column(
      children: [
        Text(
          numero,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(legenda, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _linhaCategoria(Categoria categoria, List<Habito> habitos) {
    final feitos =
        habitos.where((h) => h.concluido && h.categoria == categoria).length;
    final co2 = feitos * categoria.co2;
    return ListTile(
      leading: Icon(categoria.icone),
      title: Text(categoria.nome),
      trailing: Text('$feitos feito(s) · ${co2.toStringAsFixed(1)} kg'),
    );
  }
}
