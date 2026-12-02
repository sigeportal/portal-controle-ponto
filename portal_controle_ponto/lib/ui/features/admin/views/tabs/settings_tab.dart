import 'package:flutter/material.dart';
import '../../../../../domain/models/company_settings.dart';
import '../../../../../domain/models/work_schedule.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../view_models/admin_view_model.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key, required this.vm});

  final AdminViewModel vm;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late TextEditingController _companyNameCtrl;
  late int _facialThreshold;
  late Map<String, CompanyDayHours> _weeklyHours;
  late List<Holiday> _holidays;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _syncFromSettings();
  }

  void _syncFromSettings() {
    final s = widget.vm.settings;
    _companyNameCtrl = TextEditingController(text: s?.companyName ?? 'Inttense');
    _facialThreshold = s?.facialThreshold ?? 65;
    _weeklyHours = Map.from(s?.weeklyHours ?? {});
    _holidays = List.from(s?.holidays ?? []);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.vm.saveSettings(
        CompanySettings(
          id: 'company',
          companyName: _companyNameCtrl.text.trim(),
          facialThreshold: _facialThreshold,
          weeklyHours: _weeklyHours,
          holidays: _holidays,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Configurações salvas com sucesso.'),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addHolidayDialog() async {
    final nameCtrl = TextEditingController();
    String dateIso = toIsoDate(DateTime.now());
    bool recurring = true;
    String scope = 'municipal';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Adicionar Feriado'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Feriado',
                    hintText: 'Ex: Aniversário da Cidade',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.parse(dateIso),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setStateDialog(() => dateIso = toIsoDate(picked));
                    }
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('Data: ${formatBrDate(dateIso)}'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: scope,
                  decoration: const InputDecoration(labelText: 'Abrangência'),
                  items: const [
                    DropdownMenuItem(
                        value: 'national', child: Text('Nacional')),
                    DropdownMenuItem(value: 'state', child: Text('Estadual')),
                    DropdownMenuItem(
                        value: 'municipal', child: Text('Municipal')),
                  ],
                  onChanged: (v) {
                    if (v != null) setStateDialog(() => scope = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repete todo ano'),
                  value: recurring,
                  onChanged: (v) => setStateDialog(() => recurring = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                setState(() {
                  _holidays.add(
                    Holiday(
                      id: 'hol-${DateTime.now().millisecondsSinceEpoch}',
                      name: nameCtrl.text.trim(),
                      date: dateIso,
                      recurring: recurring,
                      scope: scope,
                    ),
                  );
                });
                Navigator.of(ctx).pop();
              },
              child: const Text('Adicionar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Configurações da Empresa',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Defina o horário oficial de funcionamento e parâmetros de biometria',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _companyNameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nome da Empresa'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Limiar de Reconhecimento Facial',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '$_facialThreshold%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _facialThreshold.toDouble(),
                    min: 40,
                    max: 95,
                    divisions: 55,
                    label: '$_facialThreshold%',
                    onChanged: (v) =>
                        setState(() => _facialThreshold = v.round()),
                  ),
                  const Text(
                    'Padrão recomendado: 65%. Valores maiores aumentam o rigor da validação facial.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Horário de Funcionamento Semanal',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Define o horário oficial de funcionamento. Trabalho fora desses horários é considerado hora extra (50% dias úteis/sábado, 100% domingos/feriados).',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  ...orderedDayKeys.map((k) {
                    final day = _weeklyHours[k] ??
                        const CompanyDayHours(
                            enabled: false,
                            openTime: '08:00',
                            closeTime: '18:00');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Switch(
                            value: day.enabled,
                            onChanged: (v) => setState(() {
                              _weeklyHours[k] = day.copyWith(enabled: v);
                            }),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(dayLabelsPt[k] ?? k,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          ),
                          if (day.enabled) ...[
                            Expanded(
                              child: TextFormField(
                                initialValue: day.openTime ?? '08:00',
                                decoration: const InputDecoration(
                                    labelText: 'Abertura'),
                                onChanged: (v) => _weeklyHours[k] =
                                    (_weeklyHours[k] ?? day)
                                        .copyWith(openTime: v),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                initialValue: day.closeTime ?? '18:00',
                                decoration: const InputDecoration(
                                    labelText: 'Fechamento'),
                                onChanged: (v) => _weeklyHours[k] =
                                    (_weeklyHours[k] ?? day)
                                        .copyWith(closeTime: v),
                              ),
                            ),
                          ] else
                            const Expanded(
                              child: Text('Fechado',
                                  style: TextStyle(color: AppColors.textMuted)),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Feriados Nacionais e Municipais',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addHolidayDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Adicionar Feriado'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._holidays.map((h) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.celebration_outlined,
                            color: AppColors.emerald),
                        title: Text(h.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${formatBrDate(h.date)} • ${h.scope == 'national' ? 'Nacional' : h.scope == 'state' ? 'Estadual' : 'Municipal'}${h.recurring ? ' • Anual' : ''}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.red),
                          onPressed: () =>
                              setState(() => _holidays.remove(h)),
                        ),
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Salvando...' : 'Salvar Configurações'),
            ),
          ),
        ],
      ),
    );
  }
}
